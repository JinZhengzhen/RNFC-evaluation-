function [errorStats, comparison] = compare_with_stk(stk_csv_file, rnfc_params, t_arr, opts)
%COMPARE_WITH_STK  Optional STK CSV cross-check (elevations / positions).
%
%   If stk_csv_file is missing or unreadable, returns errorStats.skipped = true.

arguments
    stk_csv_file
    rnfc_params (1, 1) struct
    t_arr (:, 1) datetime
    opts (1, 1) struct = struct()
end

stk_csv_file = string(stk_csv_file);
errorStats = struct('skipped', false, 'rmse_elev_deg', nan, 'max_abs_elev_deg', nan, 'reason', "");
comparison = struct();

if ~isfile(stk_csv_file)
    errorStats.skipped = true;
    errorStats.reason = "STK CSV not found; skipped.";
    return
end

try
    T = readtable(stk_csv_file);
catch ME
    errorStats.skipped = true;
    errorStats.reason = string(ME.message);
    return
end

cols = T.Properties.VariableNames;
idxEl = find(strcmp(cols, 'Elevation_deg'), 1);
if isempty(idxEl)
    idxEl = find(strcmpi(cols, 'elevation_deg'), 1);
end
if isempty(idxEl)
    idxEl = find(contains(lower(string(cols)), 'elev'), 1);
end
if isempty(idxEl)
    errorStats.skipped = true;
    errorStats.reason = "No Elevation_deg / elevation_deg column; skipped.";
    comparison.preview = T(1:min(3, height(T)), :);
    return
end
el_stk = double(T{:, idxEl});
el_stk = el_stk(:);

if ~isfield(opts, 'grid_point')
    opts.grid_point = struct('lat_deg', 22.5, 'lon_deg', 114.0, 'alt_m', 0);
end
if ~isfield(opts, 'sat_index')
    opts.sat_index = 1;
end

i_deg = 80;
if isfield(opts, 'I_deg')
    i_deg = opts.I_deg;
end
a = orbit.rgt_semi_major_axis(rnfc_params.Np, rnfc_params.Nd, deg2rad(i_deg));
oc = struct('a', a, 'e', 0.001, 'i', deg2rad(i_deg), 'argp', 0);
c = rnfc.params_to_constellation(rnfc_params, oc);
c.epoch_utc = t_arr(1);

lat = deg2rad(opts.grid_point.lat_deg);
lon = deg2rad(opts.grid_point.lon_deg);
alt = opts.grid_point.alt_m;
g = struct('lat', lat, 'lon', lon, 'alt', alt, 'weights', 1, 'name', "stk_check");

accOpts = struct('min_elevation_deg', 10, 'sensor_half_angle_deg', 60, ...
    'use_RGT_periodicity', true, 'Np', rnfc_params.Np, 'Nd', rnfc_params.Nd, ...
    'precision', 'double', 'store_sat_ecef', false);
[acc, ~] = coverage.compute_access(c, g, t_arr, accOpts); %#ok<ASGLU>
k = min(opts.sat_index, size(acc.visible, 2));
el_mod = zeros(numel(t_arr), 1);
for it = 1:numel(t_arr)
    elv = acc.elevation(1, k, it);
    if isfinite(elv)
        el_mod(it) = rad2deg(elv);
    else
        el_mod(it) = nan;
    end
end

n = min(numel(el_stk), numel(el_mod));
if n == 0
    errorStats.skipped = true;
    errorStats.reason = "Empty elevation series.";
    return
end
d = el_stk(1:n) - el_mod(1:n);
d = d(isfinite(d));
if isempty(d)
    errorStats.skipped = true;
    errorStats.reason = "No overlapping finite samples.";
    return
end

errorStats.skipped = false;
errorStats.reason = "";
errorStats.rmse_elev_deg = sqrt(mean(d.^2));
errorStats.max_abs_elev_deg = max(abs(d));
comparison.n_samples = n;
comparison.el_stk_head = el_stk(1:min(5, n));
comparison.el_model_head = el_mod(1:min(5, n));

end
