%% S09D_p2_leo_vis.m — P2 key-candidate leo_vis rerun (pilot_7x7)
% [LOCAL ONLY — DO NOT PUSH]
repo_root = fileparts(fileparts(mfilename('fullpath')));
cd(repo_root);
run(fullfile(repo_root,'setup_paths.m'));
addpath(fullfile(repo_root,'scripts_paper'));

setenv('PAPER_S09A2_RUN_ID', 'v29_s09a2_geometry_prescreen_20260520T042513Z');
setenv('PAPER_S09C_PHASE9C0_DIR', 'data/paper_results/v29_s09c0_materialization_20260519T154909Z');
setenv('PAPER_S09C_JOB_TABLE', '');
setenv('S09C_GRID_MODE', 'pilot_7x7');
setenv('PAPER_S09C_CYCLE', 'cycle_7d');
setenv('PAPER_S09C_MAX_JOBS', '6');
setenv('PAPER_S09C_CANDIDATE_IDS', ...
    'RNFC_Ns24_Np13_Nd1_idx0001,RNFC_Ns24_Np13_Nd1_idx0004,WLC_Ns24_P2_S12_F1_RGT13_1');

% Phase-aware top-3 (optimal phases)
job_csv = fullfile('data','paper_results','v29_s09c_ccec_20260523T060759Z','phase_d3','d3_top3_jobs.csv');
setenv('PAPER_S09C_JOB_TABLE', job_csv);

meta = struct();
for el_val = [10, 30]
    setenv('PAPER_S09C_EL_MASK', num2str(el_val));
    fprintf('\n[P2] pilot_7x7 cycle_7d el=%g° ...\n', el_val);
    t0 = tic;
    run(fullfile(repo_root,'scripts_paper','S09C_ccec_dop_executor.m'));
    meta.(sprintf('el%d', el_val)) = struct( ...
        'run_id', strtrim(fileread('data/paper_results/last_run.txt')), ...
        'elapsed_s', toc(t0));
    fprintf('[P2] el=%g° done run_id=%s (%.0f s)\n', el_val, ...
        meta.(sprintf('el%d', el_val)).run_id, meta.(sprintf('el%d', el_val)).elapsed_s);
end

run_id_p2_el10 = meta.el10.run_id;
run_id_p2_el30 = meta.el30.run_id;

T10 = readtable(fullfile('data','paper_results',run_id_p2_el10,'dop_ranking_all.csv'),'TextType','string');
T30 = readtable(fullfile('data','paper_results',run_id_p2_el30,'dop_ranking_all.csv'),'TextType','string');

lv_cols = T10.Properties.VariableNames( ...
    cellfun(@(c) contains(c,'leo_vis','IgnoreCase',true), T10.Properties.VariableNames));
fprintf('leo_vis columns: %s\n', strjoin(lv_cols, ', '));
disp(T10(:, [{'candidate_id','raan_offset_deg','ma_offset_deg'}, lv_cols]));
disp(T30(:, [{'candidate_id','raan_offset_deg','ma_offset_deg'}, lv_cols]));

lv45_col = lv_cols{contains(lv_cols, 'above_45')};

get_lv = @(T, cid) double(T.(lv45_col)(strcmp(string(T.candidate_id), cid)));

idx0001_el10 = get_lv(T10, 'RNFC_Ns24_Np13_Nd1_idx0001');
idx0004_el10 = get_lv(T10, 'RNFC_Ns24_Np13_Nd1_idx0004');
walker_el10  = get_lv(T10, 'WLC_Ns24_P2_S12_F1_RGT13_1');
rnfc_el10    = double(T10.(lv45_col)(contains(upper(string(T10.candidate_id)), 'RNFC')));

idx0001_el30 = get_lv(T30, 'RNFC_Ns24_Np13_Nd1_idx0001');
idx0004_el30 = get_lv(T30, 'RNFC_Ns24_Np13_Nd1_idx0004');
walker_el30  = get_lv(T30, 'WLC_Ns24_P2_S12_F1_RGT13_1');
rnfc_el30    = double(T30.(lv45_col)(contains(upper(string(T30.candidate_id)), 'RNFC')));
walk_el10    = double(T10.(lv45_col)(contains(upper(string(T10.candidate_id)), 'WLC')));
walk_el30_v  = double(T30.(lv45_col)(contains(upper(string(T30.candidate_id)), 'WLC')));

fprintf('\n=== leo_vis_above_45 @ el=10° ===\n');
fprintf('  idx0001: %.4f\n', idx0001_el10);
fprintf('  idx0004: %.4f\n', idx0004_el10);
fprintf('  Walker:  %.4f\n', walker_el10);
fprintf('  RNFC family mean: %.4f\n', mean(rnfc_el10));
fprintf('  RNFC/Walker (family mean): %.2f×\n', mean(rnfc_el10)/mean(walk_el10));
fprintf('  idx0001/Walker (single):   %.2f×\n', idx0001_el10/walker_el10);

fprintf('\n=== leo_vis_above_45 @ el=30° ===\n');
fprintf('  idx0001: %.4f\n', idx0001_el30);
fprintf('  idx0004: %.4f\n', idx0004_el30);
fprintf('  Walker:  %.4f\n', walker_el30);
fprintf('  RNFC/Walker (family mean): %.2f×\n', mean(rnfc_el30)/mean(walk_el30_v));
fprintf('  idx0001/Walker (single):   %.2f×\n', idx0001_el30/walker_el30);

leo_vis_summary = table( ...
    ["idx0001"; "idx0004"; "Walker"; "RNFC_mean/Walker_mean"; "idx0001/Walker"], ...
    [idx0001_el10; idx0004_el10; walker_el10; mean(rnfc_el10)/mean(walk_el10); idx0001_el10/walker_el10], ...
    [idx0001_el30; idx0004_el30; walker_el30; mean(rnfc_el30)/mean(walk_el30_v); idx0001_el30/walker_el30], ...
    'VariableNames', {'Candidate','lv45_el10','lv45_el30'});

out_csv = fullfile('data','paper_results',run_id_p2_el30,'p2_leo_vis_summary.csv');
writetable(leo_vis_summary, out_csv);
copyfile(out_csv, fullfile('data','paper_results',run_id_p2_el10,'p2_leo_vis_summary.csv'));
fprintf('\nP2 leo_vis summary → %s\n', out_csv);

assert(idx0001_el10 > 0, 'P2 el10 leo_vis still zero');
assert(idx0001_el30 > 0, 'P2 el30 leo_vis zero');
assert(mean(rnfc_el10) > mean(walk_el10), 'RNFC leo_vis <= Walker @el10');
assert(mean(rnfc_el30) > mean(walk_el30_v), 'RNFC leo_vis <= Walker @el30');
fprintf('[P2] All assertions passed.\n');

save(fullfile('data','paper_results','v29_s09c_ccec_20260523T060759Z','phase_d3','p2_state.mat'), ...
    'run_id_p2_el10','run_id_p2_el30','meta','leo_vis_summary');
