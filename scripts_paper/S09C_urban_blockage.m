%% S09C_urban_blockage.m — Phase C1 Urban Blockage Full Implementation
%
% 目标：Top-5 RNFC + Top-3 Walker × el=[10,30,40,50]° 对比
% 输出：urban_blockage/ub_ranking_all.csv
%       urban_blockage/ub_comparison.csv
%
% 执行方式（分段，依次运行）：
%   Section 0 → Section 1 → Section 2 → Section 3 → Section 4 → Section 5
%   每段可独立运行（通过 UB_OUT_DIR env var 和 ub_state.mat 传递状态）
%
% 快速 smoke 模式：运行前 setenv('UB_CYCLE','debug_48h')
% 正式运行：       运行前 setenv('UB_CYCLE','cycle_7d')
%
% [LOCAL ONLY — DO NOT PUSH]

%% ════════════════════════════════════════════════════════════════════════
%% Section 0: Setup
%% ════════════════════════════════════════════════════════════════════════

repo_root = fileparts(fileparts(mfilename('fullpath')));
run(fullfile(repo_root,'setup_paths.m'));
addpath(fullfile(repo_root,'scripts_paper'));
setenv('PAPER_S09A2_RUN_ID', 'v29_s09a2_geometry_prescreen_20260520T042513Z');
setenv('PAPER_S09C_PHASE9C0_DIR', 'data/paper_results/v29_s09c0_materialization_20260519T154909Z');
cd(repo_root);

%% 读取 Phase B 基线 ranking
%% Phase B 目录：优先用 env var，其次找最多行数的 v29 目录
d_phaseB_env = strtrim(getenv('PAPER_UB_PHASE_B_DIR'));
if ~isempty(d_phaseB_env) && exist(d_phaseB_env,'dir')
    d_phaseB = d_phaseB_env;
    fprintf('[UB] Phase B 目录（env var）：%s\n', d_phaseB);
else
    d_all_pb = dir('data/paper_results/v29_s09c_ccec_*');
    best_rows = 0; best_dir = '';
    for i_pb = 1:numel(d_all_pb)
        csv_pb = fullfile(d_all_pb(i_pb).folder, d_all_pb(i_pb).name, 'dop_ranking_all.csv');
        if exist(csv_pb,'file')
            T_pb_tmp = readtable(csv_pb,'TextType','string');
            if height(T_pb_tmp) > best_rows
                best_rows = height(T_pb_tmp);
                best_dir  = fullfile(d_all_pb(i_pb).folder, d_all_pb(i_pb).name);
            end
        end
    end
    if isempty(best_dir)
        error('[UB] 未找到有效 Phase B 目录，请 setenv PAPER_UB_PHASE_B_DIR <path>');
    end
    d_phaseB = best_dir;
    fprintf('[UB] Phase B 目录（自动选，%d 行）：%s\n', best_rows, d_phaseB);
end
T_rank = readtable(fullfile(d_phaseB,'dop_ranking_all.csv'),'TextType','string');
fprintf('[UB] Phase B ranking：%d 行\n', height(T_rank));

%% 选 Top-5 RNFC + Top-3 Walker（按 dPDOP_median_pct 降序）
T_rnfc   = T_rank(strcmpi(T_rank.family,'RNFC'),:);
T_walker = T_rank(contains(upper(string(T_rank.family)),'WALKER'),:);
T_rnfc   = sortrows(T_rnfc,   'dPDOP_median_pct','descend');
T_walker = sortrows(T_walker, 'dPDOP_median_pct','descend');
[~,ia] = unique(T_rnfc.candidate_id,'stable');   T_rnfc   = T_rnfc(ia,:);
[~,ia] = unique(T_walker.candidate_id,'stable'); T_walker = T_walker(ia,:);

n_r = min(5, height(T_rnfc));
n_w = min(3, height(T_walker));
T_top = [T_rnfc(1:n_r,:); T_walker(1:n_w,:)];
top_ids = T_top.candidate_id;
ids_str = strjoin(top_ids, ',');

fprintf('[UB] Top-%d RNFC:\n', n_r);
disp(T_rnfc(1:n_r, {'candidate_id','raan_offset_deg','ma_offset_deg','dPDOP_median_pct'}));
fprintf('[UB] Top-%d Walker:\n', n_w);
disp(T_walker(1:n_w, {'candidate_id','raan_offset_deg','ma_offset_deg','dPDOP_median_pct'}));

%% 输出目录 + 状态文件
ub_out_dir = fullfile(d_phaseB,'urban_blockage');
if ~exist(ub_out_dir,'dir'), mkdir(ub_out_dir); end

job_csv = fullfile(ub_out_dir,'ub_top_jobs.csv');
writetable(T_top(:, {'candidate_id','family','raan_offset_deg','ma_offset_deg'}), job_csv);

%% 关键：用 env var 存储 state 文件路径（不受 clearvars 影响）
setenv('UB_OUT_DIR', ub_out_dir);

ub_st = struct();
ub_st.top_ids    = top_ids;
ub_st.top_jobs   = T_top(:, {'candidate_id','family','raan_offset_deg','ma_offset_deg'});
ub_st.ids_str    = ids_str;
ub_st.job_csv    = job_csv;
ub_st.d_phaseB   = d_phaseB;
ub_st.ub_out_dir = ub_out_dir;
ub_st.mask_list  = [10, 30, 40, 50];
ub_st.run_dirs   = {};
ub_st.el_for_run = zeros(1,4);
save(fullfile(ub_out_dir,'ub_state.mat'),'-struct','ub_st');

fprintf('\n[UB] Section 0 完成 → 依次运行 Section 1–4 后运行 Section 5\n');
fprintf('[UB] Smoke:  setenv(''UB_CYCLE'',''debug_48h'') 后再运行\n');
fprintf('[UB] 正式:   setenv(''UB_CYCLE'',''cycle_7d'') 后再运行\n\n');

%% ════════════════════════════════════════════════════════════════════════
%% Section 1: el_mask = 10° — reuse Phase B baseline (no re-run)
%% ════════════════════════════════════════════════════════════════════════

S = load(fullfile(getenv('UB_OUT_DIR'),'ub_state.mat'));
S.run_dirs{1}   = S.d_phaseB;
S.el_for_run(1) = 10;
save(fullfile(S.ub_out_dir,'ub_state.mat'),'-struct','S');
fprintf('[UB] el=10° 使用 Phase B 基线（跳过重跑）：%s\n\n', S.d_phaseB);

%% ════════════════════════════════════════════════════════════════════════
%% Section 2: el_mask = 30°
%% ════════════════════════════════════════════════════════════════════════

S = load(fullfile(getenv('UB_OUT_DIR'),'ub_state.mat'));
ub_cycle = getenv('UB_CYCLE'); if isempty(ub_cycle), ub_cycle = 'cycle_7d'; end

setenv('PAPER_S09C_EL_MASK',       '30');
setenv('PAPER_S09C_JOB_TABLE',     S.job_csv);
setenv('PAPER_S09C_CANDIDATE_IDS', '');
setenv('PAPER_S09C_CYCLE',         ub_cycle);
setenv('S09C_GRID_MODE',           'pilot_7x7');
setenv('PAPER_S09C_MAX_JOBS',      '16');

fprintf('[UB] ── el=30° 开始 ──\n');
cd(repo_root);
S09C_ccec_dop_executor;

S = load(fullfile(getenv('UB_OUT_DIR'),'ub_state.mat'));
last_id = strtrim(fileread('data/paper_results/last_run.txt'));
S.run_dirs{2}    = fullfile('data','paper_results', last_id);
S.el_for_run(2)  = 30;
save(fullfile(S.ub_out_dir,'ub_state.mat'),'-struct','S');
fprintf('[UB] el=30° 完成：%s\n\n', last_id);

%% ════════════════════════════════════════════════════════════════════════
%% Section 3: el_mask = 40°
%% ════════════════════════════════════════════════════════════════════════

S = load(fullfile(getenv('UB_OUT_DIR'),'ub_state.mat'));
ub_cycle = getenv('UB_CYCLE'); if isempty(ub_cycle), ub_cycle = 'cycle_7d'; end

setenv('PAPER_S09C_EL_MASK',       '40');
setenv('PAPER_S09C_JOB_TABLE',     S.job_csv);
setenv('PAPER_S09C_CANDIDATE_IDS', '');
setenv('PAPER_S09C_CYCLE',          ub_cycle);
setenv('S09C_GRID_MODE',            'pilot_7x7');
setenv('PAPER_S09C_MAX_JOBS',       '16');

fprintf('[UB] ── el=40° 开始 ──\n');
cd(repo_root);
S09C_ccec_dop_executor;

S = load(fullfile(getenv('UB_OUT_DIR'),'ub_state.mat'));
last_id = strtrim(fileread('data/paper_results/last_run.txt'));
S.run_dirs{3}    = fullfile('data','paper_results', last_id);
S.el_for_run(3)  = 40;
save(fullfile(S.ub_out_dir,'ub_state.mat'),'-struct','S');
fprintf('[UB] el=40° 完成：%s\n\n', last_id);

%% ════════════════════════════════════════════════════════════════════════
%% Section 4: el_mask = 50°
%% ════════════════════════════════════════════════════════════════════════

S = load(fullfile(getenv('UB_OUT_DIR'),'ub_state.mat'));
ub_cycle = getenv('UB_CYCLE'); if isempty(ub_cycle), ub_cycle = 'cycle_7d'; end

setenv('PAPER_S09C_EL_MASK',       '50');
setenv('PAPER_S09C_JOB_TABLE',     S.job_csv);
setenv('PAPER_S09C_CANDIDATE_IDS', '');
setenv('PAPER_S09C_CYCLE',          ub_cycle);
setenv('S09C_GRID_MODE',            'pilot_7x7');
setenv('PAPER_S09C_MAX_JOBS',       '16');

fprintf('[UB] ── el=50° 开始 ──\n');
cd(repo_root);
S09C_ccec_dop_executor;

S = load(fullfile(getenv('UB_OUT_DIR'),'ub_state.mat'));
last_id = strtrim(fileread('data/paper_results/last_run.txt'));
S.run_dirs{4}    = fullfile('data','paper_results', last_id);
S.el_for_run(4)  = 50;
save(fullfile(S.ub_out_dir,'ub_state.mat'),'-struct','S');
fprintf('[UB] el=50° 完成：%s\n\n', last_id);

%% ════════════════════════════════════════════════════════════════════════
%% Section 5: Aggregate
%% ════════════════════════════════════════════════════════════════════════

S = load(fullfile(getenv('UB_OUT_DIR'),'ub_state.mat'));
fprintf('[UB] 汇总 %d 个档位...\n', numel(S.run_dirs));

%% 合并 dop_ranking_all.csv
ub_rows = {};
for mi_ag = 1:numel(S.run_dirs)
    if mi_ag > numel(S.run_dirs) || isempty(S.run_dirs{mi_ag}), continue; end
    csv_p = fullfile(S.run_dirs{mi_ag},'dop_ranking_all.csv');
    if ~exist(csv_p,'file')
        fprintf('[UB] 警告：%s 不存在，跳过\n', csv_p); continue;
    end
    T_mi = readtable(csv_p,'TextType','string');
    if mi_ag == 1 && isfield(S,'d_phaseB') && isequal(S.run_dirs{mi_ag}, S.d_phaseB)
        T_jobs = S.top_jobs;
        if ~istable(T_jobs), T_jobs = struct2table(S.top_jobs); end
        T_filt = table();
        for kj = 1:height(T_jobs)
            job = T_jobs(kj,:);
            r = local_ub_match_row(T_mi, string(job.candidate_id), ...
                local_ub_num(job.raan_offset_deg), local_ub_num(job.ma_offset_deg));
            if ~isempty(r), T_filt = [T_filt; r]; end %#ok<AGROW>
        end
        T_mi = T_filt;
        fprintf('[UB] el=10° Phase B 基线：筛选 top job %d 行\n', height(T_mi));
    end
    T_mi.el_mask_deg = repmat(S.el_for_run(mi_ag), height(T_mi), 1);
    T_mi.run_id_ub   = repmat(string(S.run_dirs{mi_ag}), height(T_mi), 1);
    ub_rows{end+1}   = T_mi; %#ok<AGROW>
    fprintf('[UB] el=%d°：%d 行\n', S.el_for_run(mi_ag), height(T_mi));
end
if isempty(ub_rows), error('[UB] 无有效输出，检查 Section 1-4'); end
allNames = ub_rows{1}.Properties.VariableNames;
for i_ub = 2:numel(ub_rows)
    allNames = union(allNames, ub_rows{i_ub}.Properties.VariableNames, 'stable');
end
for i_ub = 1:numel(ub_rows)
    T = ub_rows{i_ub};
    for j = 1:numel(allNames)
        if ~any(strcmp(T.Properties.VariableNames, allNames{j}))
            if any(strcmp(allNames{j}, {'candidate_id','family','error','run_id_ub'}))
                T.(allNames{j}) = repmat("", height(T), 1);
            else
                T.(allNames{j}) = NaN(height(T), 1);
            end
        end
    end
    ub_rows{i_ub} = T(:, allNames);
end
T_ub = vertcat(ub_rows{:});
writetable(T_ub, fullfile(S.ub_out_dir,'ub_ranking_all.csv'));
fprintf('[UB] ub_ranking_all.csv：%d 行\n', height(T_ub));

%% 对比表：每个候选在各档位的 gain（相位感知匹配）
el_vals  = sort(unique(T_ub.el_mask_deg));
T_normal = T_ub(T_ub.el_mask_deg == 10, :);
T_cmp    = table();

% C2-B: 可用性指标列名探测
avail_fields_to_check = {'availability_PDOP6','avail_PDOP6','availability_PDOP3', ...
                          'avail_pdop6','peak_avail_PDOP6'};
avail_fld = '';
for af_i = 1:numel(avail_fields_to_check)
    if any(strcmp(T_ub.Properties.VariableNames, avail_fields_to_check{af_i}))
        avail_fld = avail_fields_to_check{af_i};
        break;
    end
end
if isempty(avail_fld)
    fprintf('[UB] 警告：未找到 avail 列，可用性恢复率指标跳过\n');
end

T_jobs = S.top_jobs;
if ~istable(T_jobs)
    T_jobs = struct2table(S.top_jobs);
end

for ki_cmp = 1:height(T_jobs)
    job   = T_jobs(ki_cmp,:);
    cid   = string(job.candidate_id);
    raan  = local_ub_num(job.raan_offset_deg);
    ma    = local_ub_num(job.ma_offset_deg);
    row_n = local_ub_match_row(T_normal, cid, raan, ma);
    if isempty(row_n)
        fprintf('[UB] 警告：%s RAAN=%g MA=%g 在 el=10° 无数据\n', cid, raan, ma);
        continue;
    end
    tRow = table();
    tRow.candidate_id  = cid;
    tRow.family        = row_n.family(1);
    tRow.raan_offset_deg = raan;
    tRow.ma_offset_deg   = ma;
    tRow.gain_el10_pct = row_n.dPDOP_median_pct(1);
    if ~isempty(avail_fld)
        tRow.avail_PDOP6_el10 = row_n.(avail_fld)(1);
    end
    for mi_el = 1:numel(el_vals)
        el_v = el_vals(mi_el);
        if el_v == 10, continue; end
        T_el = T_ub(T_ub.el_mask_deg == el_v, :);
        row_u = local_ub_match_row(T_el, cid, raan, ma);
        fld   = sprintf('gain_el%02d_pct', el_v);
        if isempty(row_u)
            tRow.(fld) = NaN;
        else
            tRow.(fld) = row_u.dPDOP_median_pct(1);
        end
        if ~isempty(avail_fld)
            afld_name = sprintf('avail_PDOP6_el%02d', el_v);
            if isempty(row_u)
                tRow.(afld_name) = NaN;
            else
                tRow.(afld_name) = row_u.(avail_fld)(1);
            end
        end
    end
    T_cmp = [T_cmp; tRow]; %#ok<AGROW>
end

writetable(T_cmp, fullfile(S.ub_out_dir,'ub_comparison.csv'));
fprintf('[UB] ub_comparison.csv：%d 行\n', height(T_cmp));

%% Summary
fprintf('\n╔═══════════════════════════════════════════════════╗\n');
fprintf('║          Phase C1 Urban Blockage Summary          ║\n');
fprintf('╠═══════════════════════════════════════════════════╣\n');
for fi_s = 1:2
    fam_kw = {'RNFC','WALKER'}; fam_kw = fam_kw{fi_s};
    T_f = T_cmp(contains(upper(string(T_cmp.family)), fam_kw), :);
    if isempty(T_f), continue; end
    fprintf('║ %-6s  el=10°: %.2f%%', fam_kw, max(T_f.gain_el10_pct,[],'omitnan'));
    for el_pr = [30, 40, 50]
        fld_pr = sprintf('gain_el%02d_pct', el_pr);
        if any(strcmp(T_cmp.Properties.VariableNames, fld_pr))
            fprintf('  el=%d°: %.2f%%', el_pr, max(T_f.(fld_pr),[],'omitnan'));
        end
    end
    fprintf('\n');
end
fprintf('╚═══════════════════════════════════════════════════╝\n');
fprintf('\n[UB] Phase C1 完成。论文核心问题：随 el_mask 升高，RNFC-Walker 增益差是否扩大？\n');

%% ── local helpers ───────────────────────────────────────────
function row = local_ub_match_row(T, cid, raan, ma)
row = table();
if isempty(T), return; end
raan_v = local_ub_col(T, 'raan_offset_deg');
ma_col = 'ma_offset_deg';
if ~any(strcmp(T.Properties.VariableNames, ma_col))
    ma_col = 'mean_anomaly_offset_deg';
end
ma_v = local_ub_col(T, ma_col);
mask = strcmp(string(T.candidate_id), cid) ...
    & abs(raan_v - raan) < 1e-6 & abs(ma_v - ma) < 1e-6;
if any(mask)
    row = T(find(mask, 1, 'first'), :);
end
end

function v = local_ub_col(T, name)
raw = T.(name);
if isnumeric(raw)
    v = double(raw);
else
    v = str2double(string(raw));
end
end

function x = local_ub_num(raw)
if isnumeric(raw), x = double(raw); else, x = str2double(string(raw)); end
end
