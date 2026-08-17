function S08b_engineering_scale_sweep()
%S08b_engineering_scale_sweep  Engineering: multi-Ns multi-day scale sweep (framework).
%
%   Result level: engineering — not authorized under Round 07B limited scope.

fprintf('=== S08b: Engineering Scale Sweep ===\n');
fprintf('Status: FRAMEWORK ONLY\n\n');

scale_config = struct();
scale_config.Ns_list = [24, 48, 72, 96, 120];
scale_config.n_walker_per_Ns = 3;
scale_config.n_rnfc_per_Ns = 3;
scale_config.n_days = 7;
scale_config.grid_size = [7, 7];
scale_config.dt_min = 5;
scale_config.el_min_deg = 10;
scale_config.clock_model = 'per_system_clock_bias';

fprintf('RGT altitude table:\n');
fprintf('  Np=14, Nd=1: a ≈ 7237 km (h ≈ 859 km)\n');
fprintf('  Note: all Ns share same RGT if same Np/Nd\n');

fprintf('\nWalker candidates per Ns:\n');
for Ns = scale_config.Ns_list
    P_options = local_divisors_of(Ns);
    P_options = P_options(P_options >= 2 & P_options <= Ns/2);
    fprintf('  Ns=%d: P options = [%s]\n', Ns, num2str(P_options));
    fprintf('    Select top-3 by coverage diversity\n');
end

fprintf('\nRNFC candidates per Ns:\n');
for Ns = scale_config.Ns_list
    fprintf('  Ns=%d: enumerate necklaces → select top-3 by vis>=3\n', Ns);
end

fprintf('\nFairness: assert_fairness called for every (Walker, RNFC) pair\n');
fprintf('Shared: grid, t_arr, el_min, clock_model, data_asset, evaluator\n');
fprintf('Varied: constellation geometry only\n');

fprintf('\nOutputs per (Ns, day):\n');
fprintf('  campaign_summary.json\n');
fprintf('  detailed_temporal.json\n');
fprintf('  detailed_spatial.json\n');
fprintf('  visibility_structure.json\n');
fprintf('  conditional_gain.json\n');
fprintf('  result_manifest.json\n');

fprintf('\n7-day aggregation:\n');
fprintf('  Per (Ns, candidate): mean ± std across 7 days\n');
fprintf('  Confidence interval: 95%% t-interval (df=6)\n');
fprintf('  Pilot consistency: check if pilot day within 2σ\n');

fprintf('\n=== S08b: FRAMEWORK COMPLETE ===\n');
end

function d = local_divisors_of(n)
d = 1:n;
d = d(mod(n, d) == 0);
end
