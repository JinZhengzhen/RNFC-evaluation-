function [f, details] = objective_navperf(rnfc_params, scenario)
%OBJECTIVE_NAVPERF  Region navigation metrics for RNFC (He 2025 Fig. 9(a) style).
%
%   [f, details] = objective_navperf(rnfc_params, scenario)
%
%   scenario defaults: t_span_days=1, dt_min=4, min_elev_deg=10, I_deg=80, alpha_deg=60
%   scenario.region: string/char for coverage.load_region ('GBA', 'lat_band:0_50', ...)
%   scenario.window_spec -> tempwin.define_window + windowed_MRT (mode 'cut').
%
% See also: opt.exhaustive, coverage.compute_access, navperf.dop_timeseries.

if nargin < 2 || isempty(scenario)
    scenario = struct();
end

req = {'Ns', 'Np', 'Nd', 'NOmega', 'Fn', 'Fd', 'Fh', 'eta', 'k_shift'};
for k = 1:numel(req)
    if ~isfield(rnfc_params, req{k})
        error('TWRNFC:opt:InvalidInput', 'rnfc_params missing .%s.', req{k});
    end
end

if ~isfield(scenario, 'region') || isempty(scenario.region)
    error('TWRNFC:opt:InvalidInput', 'scenario.region is required.');
end

t_span_days = local_get(scenario, 't_span_days', 1);
dt_min = local_get(scenario, 'dt_min', 4);
min_elev_deg = local_get(scenario, 'min_elev_deg', 10);
I_deg = local_get(scenario, 'I_deg', 80);
alpha_deg = local_get(scenario, 'alpha_deg', 60);
epoch_utc = local_get_dt(scenario, 'epoch_utc', datetime(2025, 6, 1, 0, 0, 0, 'TimeZone', 'UTC'));
include_GNSS = logical(local_get(scenario, 'include_GNSS', false));
if include_GNSS
    error('TWRNFC:opt:NotImplemented', 'include_GNSS=true requires GNSS almanac path (future).');
end

i_rad = deg2rad(I_deg);
a = orbit.rgt_semi_major_axis(rnfc_params.Np, rnfc_params.Nd, i_rad);
orbit_common = struct('a', a, 'e', 0.001, 'i', i_rad, 'argp', 0);
c = rnfc.params_to_constellation(rnfc_params, orbit_common);
c.epoch_utc = epoch_utc;

region = coverage.load_region(string(scenario.region));
grid = coverage.make_grid(region, 5, 5, "latlon");

Nt = max(2, floor((t_span_days * 24 * 60) / dt_min) + 1);
t_arr = epoch_utc + minutes((0:Nt - 1).' * dt_min);

accOpts = struct( ...
    'min_elevation_deg', min_elev_deg, ...
    'sensor_half_angle_deg', alpha_deg, ...
    'use_RGT_periodicity', true, ...
    'Np', rnfc_params.Np, ...
    'Nd', rnfc_params.Nd, ...
    'precision', 'single', ...
    'store_sat_ecef', true);

[accessTab, sky] = coverage.compute_access(c, grid, t_arr, accOpts); %#ok<ASGLU>

t_sec = seconds(t_arr - t_arr(1));
weights = grid.weights(:);
if numel(weights) ~= size(accessTab.visible, 1)
    error('TWRNFC:opt:InternalError', 'Grid weights size mismatch.');
end

fom = coverage.fom_revisit(accessTab, t_sec, weights);

win_mask = true(Nt, 1);
if isfield(scenario, 'window_spec') && ~isempty(scenario.window_spec)
    loc = struct('lon', 0);
    if isfield(scenario, 'location') && ~isempty(scenario.location)
        loc = scenario.location;
    end
    win_mask = tempwin.define_window(scenario.window_spec, t_arr, loc);
    mrt_w = tempwin.windowed_MRT(accessTab, win_mask, t_arr, struct('mode', 'cut'));
    windowed_MRT_region = max(mrt_w);
else
    windowed_MRT_region = fom.MRT_region;
end

[Ngrid, ~, Nt2] = size(accessTab.visible);
if Nt2 ~= Nt
    error('TWRNFC:opt:InternalError', 'Time dimension mismatch.');
end
accGNSS = struct( ...
    'visible', false(Ngrid, 0, Nt), ...
    'elevation', nan(Ngrid, 0, Nt, 'single'), ...
    't_arr', t_arr, ...
    'meta', struct('sat_ecef', zeros(3, 0, Nt, 'single')));

dopTab = navperf.dop_timeseries(accessTab, accGNSS, grid, t_arr, struct());
PDOP = double(dopTab.PDOP);
wm = repmat(win_mask(:).', Ngrid, 1);
sel = wm & isfinite(PDOP);
if any(sel(:))
    mean_PDOP_window = mean(PDOP(sel));
else
    mean_PDOP_window = NaN;
end

f = struct( ...
    'windowed_MRT_region', windowed_MRT_region, ...
    'mean_PDOP_window', mean_PDOP_window, ...
    'Ns', double(rnfc_params.Ns));

details = struct( ...
    'accessTab', accessTab, ...
    'fom', fom, ...
    'dopTab', dopTab, ...
    'avail', struct('win_mask', win_mask), ...
    'sky', sky);

end

function v = local_get(s, name, default)
if isfield(s, name) && ~isempty(s.(name))
    v = s.(name);
else
    v = default;
end
end

function v = local_get_dt(s, name, default)
if isfield(s, name) && ~isempty(s.(name))
    v = s.(name);
else
    v = default;
end
end
