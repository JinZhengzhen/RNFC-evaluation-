%% S09C_peak_window.m — Phase C4-C 早晚高峰 cycle_7d 对比
% [LOCAL ONLY — DO NOT PUSH]

repo_root = fileparts(fileparts(mfilename('fullpath')));
cd(repo_root);
run(fullfile(repo_root,'setup_paths.m'));
addpath(fullfile(repo_root,'scripts_paper'));

setenv('PAPER_S09A2_RUN_ID', 'v29_s09a2_geometry_prescreen_20260520T042513Z');
setenv('PAPER_S09C_PHASE9C0_DIR', 'data/paper_results/v29_s09c0_materialization_20260519T154909Z');
setenv('PAPER_S09C_JOB_TABLE', '');
setenv('S09C_GRID_MODE', 'pilot_7x7');
setenv('PAPER_S09C_MAX_JOBS', '8');

d_pb = 'data/paper_results/v29_s09c_ccec_20260523T060759Z';
T_pb = readtable(fullfile(d_pb,'dop_ranking_all.csv'),'TextType','string');

T_r = sortrows(T_pb(strcmpi(T_pb.family,'RNFC'),:), 'dPDOP_median_pct','descend');
T_w = sortrows(T_pb(contains(upper(string(T_pb.family)),'WALKER') | ...
    contains(upper(string(T_pb.family)),'WLC'),:), 'dPDOP_median_pct','descend');

T_top = [T_r(1:min(5,height(T_r)),:); T_w(1:min(3,height(T_w)),:)];
job_csv = fullfile(d_pb,'peak_window_jobs.csv');
T_jobs = T_top(:, {'candidate_id','family','raan_offset_deg','ma_offset_deg'});
writetable(T_jobs, job_csv);

fprintf('Top job 表（%d 行，相位感知）：\n', height(T_jobs));
disp(T_jobs);

setenv('PAPER_S09C_JOB_TABLE',     job_csv);
setenv('PAPER_S09C_CANDIDATE_IDS', '');
setenv('PAPER_S09C_CYCLE', 'cycle_7d');
setenv('PAPER_S09C_EL_MASK', '10');

fprintf('\n[C4-C] el=10° cycle_7d 运行中...\n');
run(fullfile(repo_root,'scripts_paper','S09C_ccec_dop_executor.m'));
last_id_10 = strtrim(fileread('data/paper_results/last_run.txt'));
fprintf('[C4-C] el=10° 完成：%s\n', last_id_10);

setenv('PAPER_S09C_EL_MASK', '30');
fprintf('\n[C4-C] el=30° cycle_7d 运行中...\n');
run(fullfile(repo_root,'scripts_paper','S09C_ccec_dop_executor.m'));
last_id_30 = strtrim(fileread('data/paper_results/last_run.txt'));
fprintf('[C4-C] el=30° 完成：%s\n', last_id_30);

T_10 = readtable(fullfile('data','paper_results',last_id_10,'dop_ranking_all.csv'),'TextType','string');
T_30 = readtable(fullfile('data','paper_results',last_id_30,'dop_ranking_all.csv'),'TextType','string');

cids_common = intersect(string(T_10.candidate_id), string(T_30.candidate_id),'stable');
% 相位感知匹配：candidate_id + RAAN + MA
key10 = strcat(T_10.candidate_id,'|',string(T_10.raan_offset_deg),'|',string(T_10.ma_offset_deg));
key30 = strcat(T_30.candidate_id,'|',string(T_30.raan_offset_deg),'|',string(T_30.ma_offset_deg));
keys_common = intersect(key10, key30, 'stable');

fprintf('\n=== C4-C peak_window 核心结果（cycle_7d, %d job）===\n', numel(keys_common));
fprintf('%-35s  %8s  %8s  %8s  %8s  %8s  %8s\n', ...
    'candidate_id', 'all@10°','am@10°','pm@10°', 'all@30°','am@30°','pm@30°');

rows_out = cell(0, 9);
for ki = 1:numel(keys_common)
    k = keys_common(ki);
    r10 = T_10(key10 == k, :);
    r30 = T_30(key30 == k, :);
    if isempty(r10) || isempty(r30), continue; end

    cid = r10.candidate_id(1);
    raan = r10.raan_offset_deg(1);
    ma   = r10.ma_offset_deg(1);

    g10_all = r10.dPDOP_median_pct(1);
    g10_am  = NaN; g10_pm = NaN;
    g30_all = r30.dPDOP_median_pct(1);
    g30_am  = NaN; g30_pm = NaN;

    if any(strcmp(T_10.Properties.VariableNames,'morning_dPDOP_gain_pct'))
        g10_am = r10.morning_dPDOP_gain_pct(1);
        g10_pm = r10.evening_dPDOP_gain_pct(1);
    end
    if any(strcmp(T_30.Properties.VariableNames,'morning_dPDOP_gain_pct'))
        g30_am = r30.morning_dPDOP_gain_pct(1);
        g30_pm = r30.evening_dPDOP_gain_pct(1);
    end

    label = sprintf('%s RAAN=%g MA=%g', cid, raan, ma);
    fprintf('%-35s  %8.2f  %8.2f  %8.2f  %8.2f  %8.2f  %8.2f\n', ...
        label, g10_all, g10_am, g10_pm, g30_all, g30_am, g30_pm);
    rows_out(end+1,:) = {cid, raan, ma, g10_all, g10_am, g10_pm, g30_all, g30_am, g30_pm}; %#ok<AGROW>
end

fprintf('\n=== R4 高峰窗口论点验证 ===\n');
T_30_r = T_30(contains(upper(string(T_30.family)),'RNFC'),:);
T_30_w = T_30(contains(upper(string(T_30.family)),'WALKER') | ...
    contains(upper(string(T_30.family)),'WLC'),:);

if any(strcmp(T_30.Properties.VariableNames,'morning_dPDOP_gain_pct'))
    rnfc_am_30 = max(T_30_r.morning_dPDOP_gain_pct,[],'omitnan');
    wlk_am_30  = max(T_30_w.morning_dPDOP_gain_pct,[],'omitnan');
    rnfc_pm_30 = max(T_30_r.evening_dPDOP_gain_pct,[],'omitnan');
    wlk_pm_30  = max(T_30_w.evening_dPDOP_gain_pct,[],'omitnan');

    fprintf('el=30°  Morning  RNFC=%.2f%%  Walker=%.2f%%  gap=%+.2f pp\n', ...
        rnfc_am_30, wlk_am_30, rnfc_am_30-wlk_am_30);
    fprintf('el=30°  Evening  RNFC=%.2f%%  Walker=%.2f%%  gap=%+.2f pp\n', ...
        rnfc_pm_30, wlk_pm_30, rnfc_pm_30-wlk_pm_30);

    if rnfc_am_30 > wlk_am_30 && rnfc_pm_30 > wlk_pm_30
        fprintf('>> R4 ✅ 早晚高峰均显示 RNFC 优势\n');
    elseif rnfc_am_30 > wlk_am_30 || rnfc_pm_30 > wlk_pm_30
        fprintf('>> R4 ⚠️ 单窗口显示优势，需分析另一窗口原因\n');
    else
        fprintf('>> R4 ❌ cycle_7d 结果与预期不一致，检查 BDS baseline\n');
    end
else
    fprintf('>> morning_dPDOP_gain_pct 列缺失，C4-B 未成功写出\n');
end

%% C4-D: leo_vis @ el=10°
fprintf('\n=== C4-D leo_vis ===\n');
if any(strcmp(T_10.Properties.VariableNames,'leo_vis_above_45'))
    T_r10 = T_10(contains(upper(string(T_10.family)),'RNFC'),:);
    T_w10 = T_10(contains(upper(string(T_10.family)),'WALKER') | ...
        contains(upper(string(T_10.family)),'WLC'),:);
    r45_10 = mean(T_r10.leo_vis_above_45,'omitnan');
    w45_10 = mean(T_w10.leo_vis_above_45,'omitnan');
    fprintf('el=10° leo_vis_above_45  RNFC=%.4f  Walker=%.4f  比值=%.2f×\n', ...
        r45_10, w45_10, r45_10/max(w45_10,1e-6));
else
    fprintf('C4-C el=10° 无 leo_vis_above_45 → 文档化为局限性 L6\n');
end

pw_out = fullfile(d_pb,'peak_window_summary.csv');
T_sum = cell2table(rows_out, 'VariableNames', { ...
    'candidate_id','raan_offset_deg','ma_offset_deg', ...
    'gain_all_el10_pct','gain_morning_el10_pct','gain_evening_el10_pct', ...
    'gain_all_el30_pct','gain_morning_el30_pct','gain_evening_el30_pct'});
writetable(T_sum, pw_out);
fprintf('\n[C4-C] 保存：%s\n', pw_out);

pw_st = struct('last_id_10', last_id_10, 'last_id_30', last_id_30, 'd_pb', d_pb);
save(fullfile(d_pb,'peak_window_state.mat'), '-struct', 'pw_st');
