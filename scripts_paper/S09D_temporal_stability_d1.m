%% S09D_temporal_stability_d1.m — Phase D1 target_14d 时间稳定性
% Top-3 候选 × target_14d × el=10°/30° vs cycle_7d 基线
% [LOCAL ONLY — DO NOT PUSH]

repo_root = fileparts(fileparts(mfilename('fullpath')));
cd(repo_root);
run(fullfile(repo_root,'setup_paths.m'));
addpath(fullfile(repo_root,'scripts_paper'));

setenv('PAPER_S09A2_RUN_ID', 'v29_s09a2_geometry_prescreen_20260520T042513Z');
setenv('PAPER_S09C_PHASE9C0_DIR', 'data/paper_results/v29_s09c0_materialization_20260519T154909Z');
setenv('S09C_GRID_MODE', 'pilot_7x7');
setenv('PAPER_S09C_MAX_JOBS', '4');
setenv('PAPER_S09C_CANDIDATE_IDS', '');

d_pb = 'data/paper_results/v29_s09c_ccec_20260523T060759Z';
d1_out = fullfile(d_pb,'phase_d1');
if ~exist(d1_out,'dir'), mkdir(d1_out); end

%% Top-3：all-opt RNFC / morning-opt RNFC / Walker
T_d1_jobs = table( ...
    ["RNFC_Ns24_Np13_Nd1_idx0001"; "RNFC_Ns24_Np13_Nd1_idx0004"; "WLC_Ns24_P2_S12_F1_RGT13_1"], ...
    ["RNFC"; "RNFC"; "WALKER-LOWCOST"], ...
    [90; 270; 0], [90; 180; 0], ...
    'VariableNames', {'candidate_id','family','raan_offset_deg','ma_offset_deg'});
T_d1_jobs.metric_role = ["all_opt"; "morning_opt"; "walker_ref"];
T_d1_jobs.c7d_all_el10 = [4.87772451417807; 3.70723491610401; 2.66676804673051];
T_d1_jobs.c7d_all_el30 = [4.13466418127743; 1.12216618190534; 0.215712318941068];
T_d1_jobs.c7d_am_el30  = [0; 0.784949750879455; 0.50754719658924];
T_d1_jobs.c7d_pm_el30  = [6.70554951192526; 0.98342470154609; 0];

job_csv = fullfile(d1_out,'d1_top3_jobs.csv');
writetable(T_d1_jobs(:,{'candidate_id','family','raan_offset_deg','ma_offset_deg'}), job_csv);

setenv('PAPER_S09C_JOB_TABLE', job_csv);
setenv('PAPER_S09C_CYCLE', 'target_14d');

for el_val = [10, 30]
    setenv('PAPER_S09C_EL_MASK', num2str(el_val));
    fprintf('\n[D1] el=%g° target_14d 运行中...\n', el_val);
    run(fullfile(repo_root,'scripts_paper','S09C_ccec_dop_executor.m'));
    if el_val == 10
        last_id_10 = strtrim(fileread('data/paper_results/last_run.txt'));
    else
        last_id_30 = strtrim(fileread('data/paper_results/last_run.txt'));
    end
end

T10 = readtable(fullfile('data','paper_results',last_id_10,'dop_ranking_all.csv'),'TextType','string');
T30 = readtable(fullfile('data','paper_results',last_id_30,'dop_ranking_all.csv'),'TextType','string');

rows = cell(height(T_d1_jobs), 1);
fprintf('\n=== D1 时间稳定性 target_14d vs cycle_7d ===\n');
for k = 1:height(T_d1_jobs)
    cid = T_d1_jobs.candidate_id(k);
    raan = T_d1_jobs.raan_offset_deg(k);
    ma   = T_d1_jobs.ma_offset_deg(k);
    mask = strcmp(string(T30.candidate_id), string(cid)) & ...
        local_num_eq(T30.raan_offset_deg, raan) & local_num_eq(T30.ma_offset_deg, ma);
    mask10 = strcmp(string(T10.candidate_id), string(cid)) & ...
        local_num_eq(T10.raan_offset_deg, raan) & local_num_eq(T10.ma_offset_deg, ma);
    g30_all = local_pick_val(T30.dPDOP_median_pct, mask);
    g10_all = local_pick_val(T10.dPDOP_median_pct, mask10);
    g30_am  = local_pick_val(T30.morning_dPDOP_gain_pct, mask);
    g30_pm  = local_pick_val(T30.evening_dPDOP_gain_pct, mask);

    c7d_all30 = T_d1_jobs.c7d_all_el30(k);
    c7d_all10 = T_d1_jobs.c7d_all_el10(k);
    d_all30 = g30_all - c7d_all30;
    d_all10 = g10_all - c7d_all10;
    stable30 = abs(d_all30) < 1.0;
    stable10 = abs(d_all10) < 1.0;

    fprintf('%s RAAN=%g MA=%g [%s]\n', cid, raan, ma, T_d1_jobs.metric_role(k));
    fprintf('  all@el30: c7d=%.2f%%  14d=%.2f%%  Δ=%+.2f pp  %s\n', ...
        c7d_all30, g30_all, d_all30, local_stable_str(stable30));
    fprintf('  all@el10: c7d=%.2f%%  14d=%.2f%%  Δ=%+.2f pp  %s\n', ...
        c7d_all10, g10_all, d_all10, local_stable_str(stable10));

    rows{k} = table( ...
        cid, raan, ma, string(T_d1_jobs.metric_role(k)), ...
        c7d_all10, g10_all, d_all10, stable10, ...
        c7d_all30, g30_all, d_all30, stable30, ...
        T_d1_jobs.c7d_am_el30(k), g30_am, g30_pm, ...
        'VariableNames', { ...
        'candidate_id','raan_offset_deg','ma_offset_deg','metric_role', ...
        'c7d_all_el10_pct','d14_all_el10_pct','delta_all_el10_pp','stable_el10', ...
        'c7d_all_el30_pct','d14_all_el30_pct','delta_all_el30_pp','stable_el30', ...
        'c7d_am_el30_pct','d14_am_el30_pct','d14_pm_el30_pct'});
end

T_sum = vertcat(rows{:});
writetable(T_sum, fullfile(d1_out,'temporal_stability_summary.csv'));
save(fullfile(d1_out,'d1_state.mat'), 'last_id_10', 'last_id_30');
fprintf('\n[D1] 保存：%s\n', fullfile(d1_out,'temporal_stability_summary.csv'));

function s = local_stable_str(ok)
if ok, s = 'stable'; else, s = 'DRIFT'; end
end

function v = local_pick_val(col, mask)
ix = find(mask, 1, 'first');
if isempty(ix), v = NaN; return; end
v = col(ix);
if iscell(v), v = v{1}; end
v = double(v);
end

function tf = local_num_eq(col, ref)
if isnumeric(col)
    tf = col == ref;
else
    tf = str2double(string(col)) == ref;
end
end
