%% S09D_peak_asymmetry_d0.m — Phase D0 早晚增益不对称分析
% 输入：peak_window_summary.csv（C4-C，8 行，cycle_7d）
% 输出：d0_asymmetry_summary.csv, d0_phase_tradeoff.csv
% [LOCAL ONLY — DO NOT PUSH]

repo_root = fileparts(fileparts(mfilename('fullpath')));
cd(repo_root);
run(fullfile(repo_root,'setup_paths.m'));

d_pb = 'data/paper_results/v29_s09c_ccec_20260523T060759Z';
T = readtable(fullfile(d_pb,'peak_window_summary.csv'),'TextType','string');

is_rnfc = contains(upper(string(T.candidate_id)), 'RNFC');
is_wlk  = contains(upper(string(T.candidate_id)), 'WLC') | ...
          contains(upper(string(T.candidate_id)), 'WALKER');
T_r = T(is_rnfc, :);
T_w = T(is_wlk,  :);

phase_label = @(r) sprintf('%s RAAN=%g MA=%g', ...
    char(r.candidate_id(1)), r.raan_offset_deg(1), r.ma_offset_deg(1));

fprintf('\n=======================================================\n');
fprintf('  Phase D0  早晚增益不对称分析（peak_window_summary）\n');
fprintf('=======================================================\n\n');

fprintf('--- RNFC 窗口最优相位 ---\n');
fprintf('%-12s  %-35s  %8s  %8s  %8s\n', 'el°', 'phase', 'all', 'morning', 'evening');

for el_tag = {'el10','el30'}
    tag = el_tag{1};
    if strcmp(tag,'el10')
        f_all = 'gain_all_el10_pct'; f_am = 'gain_morning_el10_pct'; f_pm = 'gain_evening_el10_pct';
        el_str = '10';
    else
        f_all = 'gain_all_el30_pct'; f_am = 'gain_morning_el30_pct'; f_pm = 'gain_evening_el30_pct';
        el_str = '30';
    end

    [~, ia] = max(T_r.(f_all), [], 'omitnan');
    [~, im] = max(T_r.(f_am),  [], 'omitnan');
    [~, ie] = max(T_r.(f_pm),  [], 'omitnan');

    r_all = T_r(ia,:); r_am = T_r(im,:); r_pm = T_r(ie,:);
    fprintf('%-12s  %-35s  %8.2f  %8.2f  %8.2f\n', ...
        [el_str ' all-opt'], phase_label(r_all), r_all.(f_all)(1), r_all.(f_am)(1), r_all.(f_pm)(1));
    fprintf('%-12s  %-35s  %8.2f  %8.2f  %8.2f\n', ...
        [el_str ' am-opt'], phase_label(r_am), r_am.(f_all)(1), r_am.(f_am)(1), r_am.(f_pm)(1));
    fprintf('%-12s  %-35s  %8.2f  %8.2f  %8.2f\n', ...
        [el_str ' pm-opt'], phase_label(r_pm), r_pm.(f_all)(1), r_pm.(f_am)(1), r_pm.(f_pm)(1));
    fprintf('\n');
end

T_r.am_mean = (T_r.gain_morning_el10_pct + T_r.gain_morning_el30_pct) / 2;
T_r.pm_mean = (T_r.gain_evening_el10_pct + T_r.gain_evening_el30_pct) / 2;
T_r.all_mean = (T_r.gain_all_el10_pct + T_r.gain_all_el30_pct) / 2;
T_r.asym_ratio = T_r.pm_mean ./ max(T_r.am_mean, 1e-6);

[~, i_am] = max(T_r.am_mean, [], 'omitnan');
[~, i_all] = max(T_r.all_mean, [], 'omitnan');
r_am_best = T_r(i_am,:);
r_all_best = T_r(i_all,:);

fprintf('--- morning-optimal RNFC ---\n');
fprintf('  相位：%s\n', phase_label(r_am_best));
fprintf('  morning el10/30：%.2f%% / %.2f%%\n', ...
    r_am_best.gain_morning_el10_pct(1), r_am_best.gain_morning_el30_pct(1));
fprintf('  evening el10/30：%.2f%% / %.2f%%\n', ...
    r_am_best.gain_evening_el10_pct(1), r_am_best.gain_evening_el30_pct(1));
fprintf('  all     el10/30：%.2f%% / %.2f%%\n\n', ...
    r_am_best.gain_all_el10_pct(1), r_am_best.gain_all_el30_pct(1));

fprintf('--- all-optimal RNFC ---\n');
fprintf('  相位：%s\n', phase_label(r_all_best));
fprintf('  morning el10/30：%.2f%% / %.2f%%\n', ...
    r_all_best.gain_morning_el10_pct(1), r_all_best.gain_morning_el30_pct(1));
fprintf('  evening el10/30：%.2f%% / %.2f%%\n', ...
    r_all_best.gain_evening_el10_pct(1), r_all_best.gain_evening_el30_pct(1));
fprintf('  all     el10/30：%.2f%% / %.2f%%\n\n', ...
    r_all_best.gain_all_el10_pct(1), r_all_best.gain_all_el30_pct(1));

trade_am_loss_all10 = r_all_best.gain_all_el10_pct(1) - r_am_best.gain_all_el10_pct(1);
trade_am_loss_all30 = r_all_best.gain_all_el30_pct(1) - r_am_best.gain_all_el30_pct(1);
trade_am_gain_m10   = r_am_best.gain_morning_el10_pct(1) - r_all_best.gain_morning_el10_pct(1);
trade_am_gain_m30   = r_am_best.gain_morning_el30_pct(1) - r_all_best.gain_morning_el30_pct(1);

fprintf('--- 相位-窗口权衡（morning-opt vs all-opt）---\n');
fprintf('  all@el10 损失：%.2f pp\n', trade_am_loss_all10);
fprintf('  all@el30 损失：%.2f pp\n', trade_am_loss_all30);
fprintf('  morning@el10 增益：+%.2f pp\n', trade_am_gain_m10);
fprintf('  morning@el30 增益：+%.2f pp\n', trade_am_gain_m30);

fprintf('\n--- RNFC evening/morning 不对称比 ---\n');
for ri = 1:height(T_r)
    r = T_r(ri,:);
    ratio10 = r.gain_evening_el10_pct(1) / max(r.gain_morning_el10_pct(1), 1e-6);
    ratio30 = r.gain_evening_el30_pct(1) / max(r.gain_morning_el30_pct(1), 1e-6);
    spread10 = r.gain_evening_el10_pct(1) - r.gain_morning_el10_pct(1);
    spread30 = r.gain_evening_el30_pct(1) - r.gain_morning_el30_pct(1);
    fprintf('%-35s  pm/am@10=%.0f× spread=%+.2f pp  pm/am@30=%.0f× spread=%+.2f pp\n', ...
        phase_label(r), ratio10, spread10, ratio30, spread30);
end

w_am30 = max(T_w.gain_morning_el30_pct, [], 'omitnan');
w_pm30 = max(T_w.gain_evening_el30_pct, [], 'omitnan');
fprintf('\n--- vs Walker @ el=30° ---\n');
fprintf('  RNFC morning-opt am@30：%.2f%%  Walker：%.2f%%  gap=%+.2f pp\n', ...
    r_am_best.gain_morning_el30_pct(1), w_am30, r_am_best.gain_morning_el30_pct(1)-w_am30);
fprintf('  RNFC all-opt       pm@30：%.2f%%  Walker：%.2f%%  gap=%+.2f pp\n', ...
    r_all_best.gain_evening_el30_pct(1), w_pm30, r_all_best.gain_evening_el30_pct(1)-w_pm30);

d0_out = fullfile(d_pb,'phase_d0');
if ~exist(d0_out,'dir'), mkdir(d0_out); end

T_sum = table( ...
    string({'morning_opt';'all_opt';'morning_opt_vs_all_tradeoff'}), ...
    [phase_label(r_am_best); phase_label(r_all_best); "morning-opt minus all-opt"], ...
    [r_am_best.gain_morning_el10_pct(1); r_all_best.gain_morning_el10_pct(1); trade_am_gain_m10], ...
    [r_am_best.gain_evening_el10_pct(1); r_all_best.gain_evening_el10_pct(1); NaN], ...
    [r_am_best.gain_all_el10_pct(1); r_all_best.gain_all_el10_pct(1); -trade_am_loss_all10], ...
    [r_am_best.gain_morning_el30_pct(1); r_all_best.gain_morning_el30_pct(1); trade_am_gain_m30], ...
    [r_am_best.gain_evening_el30_pct(1); r_all_best.gain_evening_el30_pct(1); NaN], ...
    [r_am_best.gain_all_el30_pct(1); r_all_best.gain_all_el30_pct(1); -trade_am_loss_all30], ...
    'VariableNames', {'role','phase','morning_el10','evening_el10','all_el10', ...
        'morning_el30','evening_el30','all_el30'});

writetable(T_sum, fullfile(d0_out,'d0_asymmetry_summary.csv'));

T_trade = T_r(:, {'candidate_id','raan_offset_deg','ma_offset_deg', ...
    'gain_all_el10_pct','gain_morning_el10_pct','gain_evening_el10_pct', ...
    'gain_all_el30_pct','gain_morning_el30_pct','gain_evening_el30_pct'});
T_trade.am_mean = T_r.am_mean;
T_trade.asym_ratio = T_r.asym_ratio;
writetable(T_trade, fullfile(d0_out,'d0_phase_tradeoff.csv'));

fprintf('\n[D0] 完成 → %s\n', d0_out);
