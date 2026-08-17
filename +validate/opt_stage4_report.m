function opt_stage4_report()
%OPT_STAGE4_REPORT  Print stage-4 metrics requested in §2.6 (NSGA-II + Case-1 MRT).
%
%   Requires Global Optimization Toolbox for gamultiobj branch.

setup_paths();

fprintf('--- Fig.4 / Case-1 objective_navperf ---\n');
rnfc_params = struct( ...
    'Ns', 10, 'Np', 11, 'Nd', 6, ...
    'NOmega', 8, 'Fn', 2, 'Fd', 5, 'Fh', 3, ...
    'eta', [1, 2], 'k_shift', 3);
scenario = struct( ...
    'region', 'lat_band:0_50', ...
    't_span_days', 1, ...
    'dt_min', 10, ...
    'I_deg', 80, ...
    'alpha_deg', 60);
[f, ~] = opt.objective_navperf(rnfc_params, scenario);
fprintf('f.windowed_MRT_region = %.6g s (%.4g h); mean_PDOP_window = %.4g; N_s = %g\n', ...
    f.windowed_MRT_region, f.windowed_MRT_region / 3600, f.mean_PDOP_window, f.Ns);

fprintf('\n--- NSGA-II (Ns=20, Np/Nd=89/6, i=80 deg) ---\n');
if isempty(which('gamultiobj'))
    fprintf('gamultiobj not available; skip Pareto count.\n');
    return
end
bounds = struct('Np', 89, 'Nd', 6, 'I_deg', 80, 'alpha_deg', 60, 'N_s', 20);
ds = opt.build_design_space(bounds);
obj3 = @(p) [double(p.Ns), double(p.Fd), double(p.NOmega)];
opts = struct('population_size', 50, 'generations', 20, ...
    'pareto_fraction', 0.35, 'use_parallel', false);
[pf, ~, ~] = opt.nsga2_rnfc(ds, obj3, opts);
fprintf('Pareto front rows (gamultiobj output): %d\n', size(pf, 1));

end
