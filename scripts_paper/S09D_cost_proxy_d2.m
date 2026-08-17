%% S09D_cost_proxy_d2.m — Phase D2 成本-性能代理模型
% 使用 +cost/estimate_lcc + cycle_7d 增益（peak_window_summary）
% [LOCAL ONLY — DO NOT PUSH]

repo_root = fileparts(fileparts(mfilename('fullpath')));
cd(repo_root);
run(fullfile(repo_root,'setup_paths.m'));

d_pb = 'data/paper_results/v29_s09c_ccec_20260523T060759Z';
d2_out = fullfile(d_pb,'phase_d2');
if ~exist(d2_out,'dir'), mkdir(d2_out); end

model = cost.load_model(fullfile(repo_root,'configs','cost_model.yaml'));

alt_km = 500;
life_y = model.operations.mission_lifetime_years.mid;

d_rnfc = struct('design_type',"RNFC",'Ns',24,'Nplane',13,'altitude_km',alt_km,'repeat_days',1);
d_wlk  = struct('design_type',"Walker",'Ns',24,'Nplane',2,'altitude_km',alt_km,'repeat_days',13);

c_rnfc = cost.estimate_lcc(d_rnfc, model);
c_wlk  = cost.estimate_lcc(d_wlk,  model);

cost_ratio = c_rnfc.lcc_usd_2026_mid / c_wlk.lcc_usd_2026_mid;

T_pw = readtable(fullfile(d_pb,'peak_window_summary.csv'),'TextType','string');
g_rnfc30_best = max(T_pw.gain_all_el30_pct(contains(T_pw.candidate_id,'Np13')), [], 'omitnan');
g_wlk30_best  = max(T_pw.gain_all_el30_pct(contains(T_pw.candidate_id,'WLC')), [], 'omitnan');

d_c3a = fullfile(d_pb,'phase_robustness','phase_robustness_summary.csv');
g_rnfc30_all = 0.656961071311184;
g_wlk30_all  = 0.142419930206603;
if exist(d_c3a,'file')
    T_c3a = readtable(d_c3a);
    ir = strcmpi(T_c3a.group,'RNFC_Np13Nd1');
    iw = strcmpi(T_c3a.group,'Walker');
    if any(ir), g_rnfc30_all = T_c3a.gain_el30_mean(find(ir,1)); end
    if any(iw), g_wlk30_all  = T_c3a.gain_el30_mean(find(iw,1)); end
end

eff_rnfc_best = g_rnfc30_best / c_rnfc.lcc_usd_2026_mid;
eff_wlk_best  = g_wlk30_best  / c_wlk.lcc_usd_2026_mid;
eff_ratio_best = eff_rnfc_best / max(eff_wlk_best, 1e-6);

eff_rnfc_all = g_rnfc30_all / c_rnfc.lcc_usd_2026_mid;
eff_wlk_all  = g_wlk30_all  / c_wlk.lcc_usd_2026_mid;
eff_ratio_all = eff_rnfc_all / max(eff_wlk_all, 1e-6);

fprintf('\n=== D2 成本代理模型（cost.estimate_lcc）===\n');
fprintf('RNFC Ns=24 Nplane=13  LCC_mid=%.2f MUSD  cost_index=%.3f MUSD/sat\n', ...
    c_rnfc.lcc_usd_2026_mid, c_rnfc.cost_index);
fprintf('Walker Ns=24 Nplane=2   LCC_mid=%.2f MUSD  cost_index=%.3f MUSD/sat\n', ...
    c_wlk.lcc_usd_2026_mid, c_wlk.cost_index);
fprintf('RNFC/Walker 成本比：%.2f×\n', cost_ratio);
fprintf('el=30° best-phase  RNFC=%.2f%%  Walker=%.2f%%  增益比=%.1f×\n', ...
    g_rnfc30_best, g_wlk30_best, g_rnfc30_best/max(g_wlk30_best,1e-6));
fprintf('el=30° all-phase   RNFC=%.2f%%  Walker=%.2f%%  增益比=%.1f×\n', ...
    g_rnfc30_all, g_wlk30_all, g_rnfc30_all/max(g_wlk30_all,1e-6));
fprintf('效率比@el30 best-phase：%.2f×  all-phase：%.2f×\n', eff_ratio_best, eff_ratio_all);

T_sum = table( ...
    ["best_phase"; "best_phase"; "all_phase"; "all_phase"], ...
    ["best_phase_idx0001"; "best_phase_Walker"; "all_phase_C3A_mean"; "all_phase_C3A_mean"], ...
    ["RNFC_Np13"; "Walker_P2"; "RNFC_Np13"; "Walker_P2"], ...
    ["RNFC"; "Walker"; "RNFC"; "Walker"], ...
    [13; 2; 13; 2], [24; 24; 24; 24], ...
    [c_rnfc.lcc_usd_2026_mid; c_wlk.lcc_usd_2026_mid; c_rnfc.lcc_usd_2026_mid; c_wlk.lcc_usd_2026_mid], ...
    [c_rnfc.cost_index; c_wlk.cost_index; c_rnfc.cost_index; c_wlk.cost_index], ...
    [g_rnfc30_best; g_wlk30_best; g_rnfc30_all; g_wlk30_all], ...
    [eff_rnfc_best; eff_wlk_best; eff_rnfc_all; eff_wlk_all], ...
    [cost_ratio; 1; cost_ratio; 1], ...
    [eff_ratio_best; 1; eff_ratio_all; 1], ...
    'VariableNames', {'scenario','gain_source','design','family','Nplane','Ns', ...
        'lcc_musd_mid','cost_index_musd_per_sat','gain_all_el30_pct', ...
        'efficiency_gain_per_lcc','cost_ratio_vs_walker','efficiency_ratio_vs_walker'});
T_meta = table(string("cost.estimate_lcc"), life_y, cost_ratio, ...
    g_rnfc30_best/max(g_wlk30_best,1e-6), eff_ratio_best, ...
    g_rnfc30_all/max(g_wlk30_all,1e-6), eff_ratio_all, ...
    string("best_phase_idx0001 vs best_phase_Walker"), ...
    string("all_phase_C3A_mean"), ...
    'VariableNames', {'cost_module','mission_lifetime_years','rnfc_walker_cost_ratio', ...
        'gain_ratio_el30_best_phase','efficiency_ratio_el30_best_phase', ...
        'gain_ratio_el30_all_phase','efficiency_ratio_el30_all_phase', ...
        'gain_source_best','gain_source_all'});

writetable(T_sum, fullfile(d2_out,'cost_performance_summary.csv'));
writetable(T_meta, fullfile(d2_out,'cost_model_meta.csv'));
fprintf('\n[D2] 保存：%s\n', fullfile(d2_out,'cost_performance_summary.csv'));
