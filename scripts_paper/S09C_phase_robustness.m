%% S09C_phase_robustness.m — Phase C3-A 相位鲁棒性分析
%
% 目标：验证 RNFC Np13/Nd1 在 el=30° 的增益优势
%       在全相位范围内系统成立（非单相位偶然）
% 执行：Section 0 → Section 1 → Section 2 → Section 3
%       setenv('UB_CYCLE','debug_48h') → smoke
%       setenv('UB_CYCLE','cycle_7d')  → 正式
% [LOCAL ONLY — DO NOT PUSH]

%% ════ Section 0: 诊断 ═════════════════════════════════════════════════

repo_root = fileparts(fileparts(mfilename('fullpath')));
cd(repo_root);
run(fullfile(repo_root,'setup_paths.m'));
addpath(fullfile(repo_root,'scripts_paper'));

setenv('PAPER_S09A2_RUN_ID', 'v29_s09a2_geometry_prescreen_20260520T042513Z');
setenv('PAPER_S09C_PHASE9C0_DIR', 'data/paper_results/v29_s09c0_materialization_20260519T154909Z');

%% 找 Phase B 正式目录（行数最多）
d_all_pb = dir('data/paper_results/v29_s09c_ccec_*');
best_rows_pb = 0;  d_phaseB_pr = '';
for i_pb = 1:numel(d_all_pb)
    csv_p = fullfile(d_all_pb(i_pb).folder, d_all_pb(i_pb).name, 'dop_ranking_all.csv');
    if exist(csv_p,'file')
        T_tmp = readtable(csv_p,'TextType','string');
        if height(T_tmp) > best_rows_pb
            best_rows_pb = height(T_tmp);
            d_phaseB_pr  = fullfile(d_all_pb(i_pb).folder, d_all_pb(i_pb).name);
        end
    end
end
fprintf('[PR] Phase B 目录：%s (%d 行)\n', d_phaseB_pr, best_rows_pb);

T_pb = readtable(fullfile(d_phaseB_pr,'dop_ranking_all.csv'),'TextType','string');

%% 提取 Np13/Nd1 RNFC
mask_np13 = strcmpi(T_pb.family,'RNFC') & ...
            contains(string(T_pb.candidate_id),'Np13') & ...
            contains(string(T_pb.candidate_id),'Nd1');
T_np13 = T_pb(mask_np13,:);

%% 提取 Walker
mask_wlk = contains(upper(string(T_pb.family)),'WLC') | ...
           contains(upper(string(T_pb.family)),'WALKER');
T_wlk = T_pb(mask_wlk,:);

fprintf('[PR] Np13/Nd1 候选数：%d\n', height(T_np13));
fprintf('[PR] Walker   候选数：%d\n', height(T_wlk));

%% el=10° gain 统计
v10r = T_np13.dPDOP_median_pct; v10r = v10r(~isnan(v10r));
v10w = T_wlk.dPDOP_median_pct;  v10w = v10w(~isnan(v10w));

fprintf('\n--- gain@el=10° (Phase B 基线) ---\n');
if numel(v10r) >= 2
    fprintf('RNFC Np13/Nd1  mean=%.2f%%  std=%.2f%%  [%.2f~%.2f%%]  n=%d\n',...
        mean(v10r), std(v10r), min(v10r), max(v10r), numel(v10r));
else
    fprintf('RNFC Np13/Nd1  %.2f%%  (n=%d，相位不足，检查设计矩阵)\n', mean(v10r), numel(v10r));
end
if numel(v10w) >= 2
    fprintf('Walker         mean=%.2f%%  std=%.2f%%  [%.2f~%.2f%%]  n=%d\n',...
        mean(v10w), std(v10w), min(v10w), max(v10w), numel(v10w));
else
    fprintf('Walker         %.2f%%  (n=%d)\n', mean(v10w), numel(v10w));
end

%% RAAN/MA 覆盖（仅在列存在时输出）
if any(strcmp(T_pb.Properties.VariableNames,'raan_offset_deg'))
    raan_u = unique(T_np13.raan_offset_deg);
    ma_u   = unique(T_np13.ma_offset_deg);
    fprintf('\nNp13/Nd1 RAAN 覆盖：%d 个值 → %s°\n', numel(raan_u), mat2str(raan_u'));
    fprintf('Np13/Nd1 MA   覆盖：%d 个值 → %s°\n', numel(ma_u),   mat2str(ma_u'));
end

%% ⚠️ 若 Np13/Nd1 只有 1 个相位（仅 idx0001），汇报并停止
if height(T_np13) < 3
    fprintf('\n[PR] ⚠️  Np13/Nd1 相位数 < 3，相位鲁棒性分析意义有限\n');
    fprintf('[PR] 建议：在 S09B_design_matrix_builder.m 中扩充 Np13/Nd1 RAAN/MA 网格后重跑\n');
    fprintf('[PR] 当前仅汇报 Section 0 诊断结果，跳过 Section 1-3\n');
    return
end

%% 状态保存
pr_out = fullfile(d_phaseB_pr,'phase_robustness');
if ~exist(pr_out,'dir'), mkdir(pr_out); end
setenv('PR_OUT_DIR', pr_out);

pr_st = struct();
pr_st.np13_ids   = unique(string(T_np13.candidate_id),'stable');
pr_st.wlk_ids    = unique(string(T_wlk.candidate_id), 'stable');
pr_st.d_phaseB   = d_phaseB_pr;
pr_st.pr_out_dir = pr_out;
pr_st.n_np13_jobs = height(T_np13);
pr_st.n_wlk_jobs  = height(T_wlk);
save(fullfile(pr_out,'pr_state.mat'),'-struct','pr_st');

local_pr_write_job_table(T_np13, fullfile(pr_out,'pr_np13_jobs.csv'));
local_pr_write_job_table(T_wlk,  fullfile(pr_out,'pr_wlk_jobs.csv'));

fprintf('\n[PR] Section 0 完成  (%d Np13/Nd1 job + %d Walker job)\n', ...
    height(T_np13), height(T_wlk));
fprintf('[PR] 预计 Section 1 耗时 ≈ %.0f min (cycle_7d, 单线程)\n', ...
    height(T_np13) * 0.5);

%% ════ Section 1: el=30° — Np13/Nd1 全相位 ════════════════════════════

pr_st    = load(fullfile(getenv('PR_OUT_DIR'),'pr_state.mat'));
ub_cycle = getenv('UB_CYCLE'); if isempty(ub_cycle), ub_cycle = 'cycle_7d'; end

fprintf('[PR] el=30° Np13/Nd1 全相位 (%d job, %s)...\n', ...
    pr_st.n_np13_jobs, ub_cycle);

setenv('PAPER_S09C_EL_MASK',       '30');
setenv('PAPER_S09C_JOB_TABLE',     fullfile(pr_st.pr_out_dir,'pr_np13_jobs.csv'));
setenv('PAPER_S09C_CANDIDATE_IDS', '');
setenv('PAPER_S09C_CYCLE',         ub_cycle);
setenv('S09C_GRID_MODE',           'pilot_7x7');
setenv('PAPER_S09C_MAX_JOBS',      '48');

cd(repo_root);
cd(repo_root);
run(fullfile(repo_root,'scripts_paper','S09C_ccec_dop_executor.m'));

pr_st = load(fullfile(getenv('PR_OUT_DIR'),'pr_state.mat'));
last_id = strtrim(fileread('data/paper_results/last_run.txt'));
pr_st.run_np13_el30 = fullfile('data','paper_results', last_id);
save(fullfile(pr_st.pr_out_dir,'pr_state.mat'),'-struct','pr_st');
fprintf('[PR] Section 1 完成：%s\n\n', last_id);

%% ════ Section 2: el=30° — Walker 全相位 ══════════════════════════════

pr_st    = load(fullfile(getenv('PR_OUT_DIR'),'pr_state.mat'));
ub_cycle = getenv('UB_CYCLE'); if isempty(ub_cycle), ub_cycle = 'cycle_7d'; end

fprintf('[PR] el=30° Walker 全相位 (%d job, %s)...\n', ...
    pr_st.n_wlk_jobs, ub_cycle);

setenv('PAPER_S09C_EL_MASK',       '30');
setenv('PAPER_S09C_JOB_TABLE',     fullfile(pr_st.pr_out_dir,'pr_wlk_jobs.csv'));
setenv('PAPER_S09C_CANDIDATE_IDS', '');
setenv('PAPER_S09C_CYCLE',         ub_cycle);
setenv('S09C_GRID_MODE',           'pilot_7x7');
setenv('PAPER_S09C_MAX_JOBS',      '120');

cd(repo_root);
cd(repo_root);
run(fullfile(repo_root,'scripts_paper','S09C_ccec_dop_executor.m'));

pr_st = load(fullfile(getenv('PR_OUT_DIR'),'pr_state.mat'));
last_id = strtrim(fileread('data/paper_results/last_run.txt'));
pr_st.run_wlk_el30 = fullfile('data','paper_results', last_id);
save(fullfile(pr_st.pr_out_dir,'pr_state.mat'),'-struct','pr_st');
fprintf('[PR] Section 2 完成：%s\n\n', last_id);

%% ════ Section 3: 分析结论 ════════════════════════════════════════════

pr_st = load(fullfile(getenv('PR_OUT_DIR'),'pr_state.mat'));

T_np13_30 = readtable(fullfile(pr_st.run_np13_el30,'dop_ranking_all.csv'),'TextType','string');
T_wlk_30  = readtable(fullfile(pr_st.run_wlk_el30, 'dop_ranking_all.csv'),'TextType','string');

v30r = T_np13_30.dPDOP_median_pct; v30r = v30r(~isnan(v30r));
v30w = T_wlk_30.dPDOP_median_pct;  v30w = v30w(~isnan(v30w));

T_pb_re = readtable(fullfile(pr_st.d_phaseB,'dop_ranking_all.csv'),'TextType','string');
mr = strcmpi(T_pb_re.family,'RNFC') & contains(string(T_pb_re.candidate_id),'Np13') ...
     & contains(string(T_pb_re.candidate_id),'Nd1');
mw = contains(upper(string(T_pb_re.family)),'WLC') | ...
     contains(upper(string(T_pb_re.family)),'WALKER');
v10r = T_pb_re.dPDOP_median_pct(mr); v10r = v10r(~isnan(v10r));
v10w = T_pb_re.dPDOP_median_pct(mw); v10w = v10w(~isnan(v10w));

deg_r = 0; deg_w = 0;
if mean(v10r) > 0, deg_r = (mean(v10r)-mean(v30r))/mean(v10r)*100; end
if mean(v10w) > 0, deg_w = (mean(v10w)-mean(v30w))/mean(v10w)*100; end

fprintf('\n=================================================\n');
fprintf('        Phase C3-A  相位鲁棒性结论\n');
fprintf('=================================================\n');
fprintf('               n   gain@el=10°        gain@el=30°        退化\n');
if numel(v10r)>=2 && numel(v30r)>=2
    fprintf('RNFC Np13/Nd1 %3d  %.2f±%.2f%%        %.2f±%.2f%%        %.1f%%\n',...
        numel(v10r), mean(v10r), std(v10r), mean(v30r), std(v30r), deg_r);
else
    fprintf('RNFC Np13/Nd1 %3d  %.2f%%              %.2f%%              %.1f%%\n',...
        numel(v10r), mean(v10r), mean(v30r), deg_r);
end
if numel(v10w)>=2 && numel(v30w)>=2
    fprintf('Walker        %3d  %.2f±%.2f%%        %.2f±%.2f%%        %.1f%%\n',...
        numel(v10w), mean(v10w), std(v10w), mean(v30w), std(v30w), deg_w);
else
    fprintf('Walker        %3d  %.2f%%              %.2f%%              %.1f%%\n',...
        numel(v10w), mean(v10w), mean(v30w), deg_w);
end
if deg_r > 0
    fprintf('鲁棒性比值：%.1f×（Walker退化 / RNFC退化）\n', deg_w/deg_r);
end
fprintf('=================================================\n');

%% Wilcoxon 分布显著性检验
try
    p_val = ranksum(v30r, v30w);
    if p_val < 0.01
        sig_str = '*** p<0.01';
    elseif p_val < 0.05
        sig_str = '**  p<0.05';
    else
        sig_str = 'n.s.';
    end
    fprintf('el=30° 分布 Wilcoxon RNFC vs Walker：p=%.4f  %s\n', p_val, sig_str);
catch
    fprintf('（ranksum 需 Statistics Toolbox，以中位数替代）\n');
    fprintf('el=30° 中位数：RNFC %.2f%%  Walker %.2f%%\n',...
        median(v30r), median(v30w));
end

%% 论文结论判断
fprintf('\n论文核心结论（全相位统计）：\n');
if mean(v30r) > mean(v30w) * 3
    fprintf('  >> ✅ 支持：RNFC@el=30° 均值为 Walker 的 %.1f×，系统性优势\n',...
        mean(v30r)/max(mean(v30w),0.01));
elseif mean(v30r) > mean(v30w)
    fprintf('  >> ✅ 支持：RNFC@el=30° 均值高于 Walker，优势幅度待细化\n');
else
    fprintf('  >> ⚠️  RNFC 均值未高于 Walker，检查相位样本分布\n');
end

%% 保存 CSV
T_sum = table(...
    string({'RNFC_Np13Nd1';'Walker'}), ...
    [numel(v10r); numel(v10w)], ...
    [mean(v10r); mean(v10w)], ...
    [mean(v30r); mean(v30w)], ...
    [deg_r; deg_w], ...
    'VariableNames', {'group','n_phases','gain_el10_mean','gain_el30_mean','degradation_pct'});
writetable(T_sum, fullfile(pr_st.pr_out_dir,'phase_robustness_summary.csv'));
fprintf('[PR] 保存：%s\n', fullfile(pr_st.pr_out_dir,'phase_robustness_summary.csv'));

%% ── local helpers ────────────────────────────────────────────────────
function local_pr_write_job_table(T_rank, out_csv)
cols = {'candidate_id','family','raan_offset_deg','ma_offset_deg'};
T_out = T_rank(:, cols);
writetable(T_out, out_csv);
end
