function [result, tableOut] = benchmark_walker(N_s, Np, Nd, I_deg, region, opts)
%BENCHMARK_WALKER  RNFC vs Walker Δ MRT/ART (He 2025 §IV-B / Fig. 9 style).

arguments
    N_s (1, 1) double {mustBeInteger, mustBePositive}
    Np (1, 1) double {mustBeInteger, mustBePositive}
    Nd (1, 1) double {mustBeInteger, mustBePositive}
    I_deg (1, 1) double
    region
    opts (1, 1) struct = struct()
end

if ~isfield(opts, 'alpha_deg')
    opts.alpha_deg = 60;
end
if ~isfield(opts, 't_span_days')
    opts.t_span_days = 1;
end
if ~isfield(opts, 'dt_min')
    opts.dt_min = 4;
end
if ~isfield(opts, 'N_Omega_candidates')
    opts.N_Omega_candidates = 1:Np;
end
if ~isfield(opts, 'grid_dlat')
    opts.grid_dlat = 6;
end
if ~isfield(opts, 'grid_dlon')
    opts.grid_dlon = 6;
end
if ~isfield(opts, 'epoch_utc') || isempty(opts.epoch_utc)
    opts.epoch_utc = datetime(2025, 6, 1, 0, 0, 0, 'TimeZone', 'UTC');
end
if ~isfield(opts, 'walker_P_list')
    opts.walker_P_list = [];
end

regionS = coverage.load_region(string(region));
grid = coverage.make_grid(regionS, opts.grid_dlat, opts.grid_dlon, "latlon");

Nt = max(2, floor((opts.t_span_days * 24 * 60) / opts.dt_min) + 1);
t_arr = opts.epoch_utc + minutes((0:Nt - 1).' * opts.dt_min);

accOpts = struct( ...
    'min_elevation_deg', 10, ...
    'sensor_half_angle_deg', opts.alpha_deg, ...
    'use_RGT_periodicity', true, ...
    'Np', Np, ...
    'Nd', Nd, ...
    'precision', 'single', ...
    'store_sat_ecef', false);

i_rad = deg2rad(I_deg);
a = orbit.rgt_semi_major_axis(Np, Nd, i_rad);
orbit_common = struct('a', a, 'e', 0.001, 'i', i_rad, 'argp', 0);

enumOpts = struct('deduplicate', true, 'Nso_max', 100, 'verbose', false);
C = rnfc.enumerate_all(N_s, [Np, Nd], enumOpts);

rows = struct( ...
    'design', {}, 'NOmega', {}, 'Walker_P', {}, 'Walker_S', {}, 'Walker_F', {}, ...
    'MRT_h', {}, 'ART_h', {}, 'family', {});

best_rnfc_mrt = inf;
best_walk_mrt = inf;
best_rnfc_art = inf;
best_walk_art = inf;

Noc = unique(double(opts.N_Omega_candidates(:).'));
Noc = Noc(Noc >= 1 & Noc <= Np);
for k = 1:numel(Noc)
    no = Noc(k);
    ix = find([C.NOmega] == no, 1, 'first');
    if isempty(ix)
        continue
    end
    p = C(ix);
    c = rnfc.params_to_constellation(p, orbit_common);
    c.epoch_utc = opts.epoch_utc;
    [mrt_s, art_s] = evaluate_coverage_mrt_art(c, grid, t_arr, accOpts);
    mrt_h = mrt_s / 3600;
    art_h = art_s / 3600;
    rows(end + 1) = struct( ...
        'design', sprintf('RNFC_NOmega_%d', no), ...
        'NOmega', double(no), ...
        'Walker_P', nan, ...
        'Walker_S', nan, ...
        'Walker_F', nan, ...
        'MRT_h', mrt_h, ...
        'ART_h', art_h, ...
        'family', "RNFC"); %#ok<AGROW>
    best_rnfc_mrt = min(best_rnfc_mrt, mrt_s);
    best_rnfc_art = min(best_rnfc_art, art_s);
end

if isempty(opts.walker_P_list)
    P_list = divisors(double(N_s));
else
    P_list = double(opts.walker_P_list(:));
end
for ii = 1:numel(P_list)
    P = P_list(ii);
    if P < 1 || mod(N_s, P) ~= 0
        continue
    end
    S = N_s / P;
    for F = 0:(P - 1)
        w = walker_delta_to_constellation(N_s, P, S, F, a, 0.001, i_rad, 0, opts.epoch_utc);
        [mrt_s, art_s] = evaluate_coverage_mrt_art(w, grid, t_arr, accOpts);
        mrt_h = mrt_s / 3600;
        art_h = art_s / 3600;
        rows(end + 1) = struct( ...
            'design', sprintf('Walker_P%d_S%d_F%d', P, S, F), ...
            'NOmega', nan, ...
            'Walker_P', double(P), ...
            'Walker_S', double(S), ...
            'Walker_F', double(F), ...
            'MRT_h', mrt_h, ...
            'ART_h', art_h, ...
            'family', "Walker"); %#ok<AGROW>
        best_walk_mrt = min(best_walk_mrt, mrt_s);
        best_walk_art = min(best_walk_art, art_s);
    end
end

if isempty(rows)
    result = struct( ...
        'best_RNFC_MRT', nan, ...
        'best_Walker_MRT', nan, ...
        'best_RNFC_ART', nan, ...
        'best_Walker_ART', nan, ...
        'superiority_count', 0);
    tableOut = table();
    return
end

tableOut = struct2table(rows, 'AsArray', true);

rnfcRows = tableOut(strcmp(tableOut.family, "RNFC"), :);
walkRows = tableOut(strcmp(tableOut.family, "Walker"), :);

if isempty(walkRows)
    best_w_mrt = inf;
else
    best_w_mrt = min(walkRows.MRT_h, [], 'omitnan');
end

sup_cnt = 0;
if ~isempty(rnfcRows) && isfinite(best_w_mrt)
    sup_cnt = sum(rnfcRows.MRT_h < best_w_mrt, 'omitnan');
end

result = struct( ...
    'best_RNFC_MRT', best_rnfc_mrt / 3600, ...
    'best_Walker_MRT', best_walk_mrt / 3600, ...
    'best_RNFC_ART', best_rnfc_art / 3600, ...
    'best_Walker_ART', best_walk_art / 3600, ...
    'superiority_count', sup_cnt);

end
