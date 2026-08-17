function visGNSS = gnss_visibility(alm, grid, t_arr, opts)
%GNSS_VISIBILITY  Almanac Kepler visibility (Ngrid×Nsat×Nt), AccessTable-compatible [1].
%
%   Propagates √a, e, i, Ω0, Ω̇, ω, M0 from YUMA-style alms without extra J2 mean elements;
%   Ω and M advance with almanac-standard secular / mean motion; r converted ECI→ECEF.
%
%   INPUTS
%     alm   Struct vector from load_gnss_almanac (must include .epoch_utc).
%     grid  .lat, .lon (rad), .alt (m), column vectors.
%     t_arr Nt×1 datetime UTC, uniform spacing (same rule as coverage.compute_access).
%     opts  .min_elevation_deg (10), .precision ('single'|'double'), .store_sat_ecef (true).
%
%   OUTPUT
%     visGNSS  .visible, .elevation, .t_arr, .meta (+ optional .meta.sat_ecef 3×Nsat×Nt).
%
% See also: coverage.compute_access, navperf.dop_timeseries

arguments
    alm (:,1) struct
    grid (1,1) struct
    t_arr (:,1) datetime
    opts (1,1) struct
end

validate_time_utc_gnss(t_arr);

if isempty(alm)
    error('TWRNFC:navperf:InvalidInput', 'alm must be non-empty.');
end
required = {'sqrtA', 'e', 'i', 'Omega0', 'OmegaDot', 'omega', 'M0', 'epoch_utc'};
if ~all(isfield(alm(1), required))
    error('TWRNFC:navperf:InvalidInput', 'alm entries missing epoch / element fields.');
end

opts = normalize_gnss_vis_opts(opts);

if opts.ephemeris_mode == "multiday"
    visGNSS = gnss_visibility_multiday(alm, grid, t_arr, opts);
    return
end

visGNSS = local_gnss_visibility_single(alm, grid, t_arr, opts);
end

function visGNSS = local_gnss_visibility_single(alm, grid, t_arr, opts)

Nsat = numel(alm);
Ngrid = numel(grid.lat);
Nt = numel(t_arr);

if Ngrid < 1 || Nt < 1
    error('TWRNFC:navperf:InvalidInput', 'grid and t_arr must be non-empty.');
end

dt = sample_spacing_seconds_gnss(t_arr);
mu = 3.986004418e14; % WGS84
omegaE = 7.2921151467e-5; % GNSS broadcast Earth rotation rate

lat = grid.lat(:);
lon = grid.lon(:);
alt_o = grid.alt(:);
if opts.precision == "single"
    lat = single(lat);
    lon = single(lon);
    alt_o = single(alt_o);
end

useBdsIcd = all(strcmp(string({alm.sys}), "BDS"));
if useBdsIcd
    r_ecef = zeros(3, Nsat, Nt);
    for s = 1:Nsat
        r_s = navperf.bds_broadcast_position(alm(s), t_arr);
        r_ecef(:, s, :) = reshape(r_s, 3, 1, Nt);
    end
    if opts.precision == "single"
        r_ecef = single(r_ecef);
    end
else
    r_ecef = local_gnss_sat_positions_legacy(alm, t_arr, mu, omegaE);
    if opts.precision == "single"
        r_ecef = single(r_ecef);
    end
end

obs_xyz = geodetic_to_ecef_xyz_nav(lat, lon, alt_o);

r4 = reshape(r_ecef, 3, Nsat, 1, Nt);
obs4 = reshape(obs_xyz, 3, 1, Ngrid, 1);
r_rel = r4 - obs4;

R_stack = ecef2enu_stack_nav(lat, lon);
r_perm = permute(r_rel, [1, 2, 4, 3]);
r_pg = reshape(r_perm, 3, Nsat * Nt, Ngrid);
r_enu_pg = pagemtimes(R_stack, r_pg);
r_enu = reshape(r_enu_pg, 3, Nsat, Nt, Ngrid);

east = reshape(r_enu(1, :, :, :), Nsat, Nt, Ngrid);
north = reshape(r_enu(2, :, :, :), Nsat, Nt, Ngrid);
up = reshape(r_enu(3, :, :, :), Nsat, Nt, Ngrid);

rng = sqrt(east.^2 + north.^2 + up.^2);
tiny = rng < cast(1, 'like', rng);
el = asin(up ./ max(rng, cast(realmin('like', rng), 'like', rng)));
el(tiny) = cast(pi / 2, 'like', el);

el_min = cast(deg2rad(opts.min_elevation_deg), 'like', el);
vis = el > el_min;

el_out = el;
el_out(~vis) = NaN;

el_perm = permute(el_out, [3, 1, 2]); % Ngrid×Nsat×Nt
vis_perm = permute(vis, [3, 1, 2]);

if opts.precision == "single"
    el_perm = single(el_perm);
else
    el_perm = double(el_perm);
end
vis_perm = logical(vis_perm);

visGNSS = struct();
visGNSS.visible = vis_perm;
visGNSS.elevation = el_perm;
visGNSS.t_arr = t_arr;
visGNSS.meta = struct( ...
    'min_elevation_deg', opts.min_elevation_deg, ...
    'precision', opts.precision, ...
    'dt_seconds', dt, ...
    'mu_m3_s2', mu, ...
    'omega_earth_rad_s', omegaE, ...
    'store_sat_ecef', opts.store_sat_ecef);

if opts.store_sat_ecef
    r_out = r_ecef;
    if opts.precision == "single"
        r_out = single(r_out);
    else
        r_out = double(r_out);
    end
    visGNSS.meta.sat_ecef = r_out;
end

end

function validate_time_utc_gnss(t_arr)

if any(ismissing(t_arr))
    error('TWRNFC:navperf:InvalidTime', 't_arr contains NaT.');
end
tz = t_arr.TimeZone;
if ischar(tz)
    ok = strcmpi(strtrim(string(tz)), "UTC");
else
    ok = all(strcmpi(strtrim(string(tz(:))), "UTC"));
end
if ~ok
    error('TWRNFC:navperf:InvalidTime', 'All t_arr entries must use TimeZone ''UTC''.');
end

end

function o = normalize_gnss_vis_opts(opts)

o = opts;
if ~isfield(o, 'min_elevation_deg')
    o.min_elevation_deg = 10;
end
if ~isfield(o, 'precision')
    o.precision = "single";
end
o.precision = lower(string(o.precision));
if o.precision ~= "single" && o.precision ~= "double"
    error('TWRNFC:navperf:InvalidInput', 'opts.precision must be ''single'' or ''double''.');
end
if ~isfield(o, 'store_sat_ecef')
    o.store_sat_ecef = true;
end
o.store_sat_ecef = logical(o.store_sat_ecef);
if ~isfield(o, 'ephemeris_mode')
    o.ephemeris_mode = "single";
end
o.ephemeris_mode = lower(string(o.ephemeris_mode));
if o.ephemeris_mode ~= "single" && o.ephemeris_mode ~= "multiday"
    error('TWRNFC:navperf:InvalidInput', ...
        'opts.ephemeris_mode must be ''single'' or ''multiday''.');
end
if ~isfield(o, 'max_toe_age_hours')
    o.max_toe_age_hours = 2.0;
end
if ~isfinite(o.max_toe_age_hours) || o.max_toe_age_hours <= 0
    error('TWRNFC:navperf:InvalidInput', 'opts.max_toe_age_hours must be positive.');
end

end

function visGNSS = gnss_visibility_multiday(almRaw, grid, t_arr, opts)

if ~isfield(almRaw(1), 'toe_utc')
    error('TWRNFC:navperf:InvalidInput', 'multiday mode requires almRaw.toe_utc.');
end

[eph_index, validity_mask, prn_list, ~] = navperf.select_ephemeris_by_toe( ...
    almRaw, t_arr, opts.max_toe_age_hours);

Nprn = numel(prn_list);
Nt = numel(t_arr);
Ngrid = numel(grid.lat);

if Nprn < 1 || Nt < 1 || Ngrid < 1
    error('TWRNFC:navperf:InvalidInput', 'grid and t_arr must be non-empty for multiday mode.');
end

vis_perm = false(Ngrid, Nprn, Nt);
if opts.precision == "single"
    el_perm = nan(Ngrid, Nprn, Nt, 'single');
    r_store = zeros(3, Nprn, Nt, 'single');
else
    el_perm = nan(Ngrid, Nprn, Nt);
    r_store = zeros(3, Nprn, Nt);
end

optsSingle = opts;
optsSingle.ephemeris_mode = "single";

for k = 1:Nt
    mask_k = validity_mask(:, k);
    if ~any(mask_k)
        continue
    end
    idx_k = eph_index(mask_k, k);
    alm_k = almRaw(idx_k);
    vis_k = local_gnss_visibility_single(alm_k, grid, t_arr(k), optsSingle);
    cols = find(mask_k);
    vis_perm(:, cols, k) = vis_k.visible(:, :, 1);
    el_perm(:, cols, k) = vis_k.elevation(:, :, 1);
    if opts.store_sat_ecef && isfield(vis_k.meta, 'sat_ecef')
        r_store(:, cols, k) = vis_k.meta.sat_ecef(:, :, 1);
    end
end

dt = sample_spacing_seconds_gnss(t_arr);
visGNSS = struct();
visGNSS.visible = vis_perm;
visGNSS.elevation = el_perm;
visGNSS.t_arr = t_arr;
visGNSS.meta = struct( ...
    'min_elevation_deg', opts.min_elevation_deg, ...
    'precision', opts.precision, ...
    'dt_seconds', dt, ...
    'ephemeris_mode', 'multiday', ...
    'max_toe_age_hours', opts.max_toe_age_hours, ...
    'prn_list', prn_list, ...
    'store_sat_ecef', opts.store_sat_ecef);

if opts.store_sat_ecef
    visGNSS.meta.sat_ecef = r_store;
end

end

function r_ecef = local_gnss_sat_positions_legacy(alm, t_arr, mu, omegaE)

Nsat = numel(alm);
Nt = numel(t_arr);
sqrtA = [alm.sqrtA].';
a = sqrtA.^2;
e = [alm.e].';
i_inc = [alm.i].';
Omega0 = [alm.Omega0].';
OmegaDot = [alm.OmegaDot].';
omega = [alm.omega].';
M0 = [alm.M0].';
epoch_list = [alm.epoch_utc];

n_mean = sqrt(mu ./ max(a.^3, realmin('like', a)));
t_mat = repmat(t_arr, 1, Nsat);
ep_mat = repmat(reshape(epoch_list, 1, Nsat), Nt, 1);
dt_sn = seconds(t_mat - ep_mat);
dt_sn = dt_sn.';

M_mat = M0 + n_mean .* dt_sn;
Omega_mat = Omega0 + (OmegaDot - omegaE) .* dt_sn - omegaE .* [alm.toa].';

NtRep = repmat(a(:), 1, Nt);
a_f = NtRep(:);
e_f = repmat(e(:), 1, Nt);
e_f = e_f(:);
i_f = repmat(i_inc(:), 1, Nt);
i_f = i_f(:);
argp_f = repmat(omega(:), 1, Nt);
argp_f = argp_f(:);
RAAN_f = Omega_mat(:);
M_f = M_mat(:);

coe_flat = struct('a', a_f, 'e', e_f, 'i', i_f, 'RAAN', RAAN_f, 'argp', argp_f, 'M', M_f);
[r_ecef_flat, ~] = orbit.kep2cart(coe_flat, mu);
r_ecef = reshape(r_ecef_flat, 3, Nsat, Nt);

end

function dt = sample_spacing_seconds_gnss(t_arr)

d = seconds(diff(t_arr));
if isempty(d)
    dt = 0;
    return
end
dt0 = d(1);
if any(abs(d - dt0) > max(1e-6, 1e-9 * abs(seconds(t_arr(end) - t_arr(1)))))
    error('TWRNFC:navperf:InvalidInput', 't_arr must be uniformly spaced UTC datetimes.');
end
dt = dt0;

end

function xyz = geodetic_to_ecef_xyz_nav(lat, lon, alt)
%GEODETIC_TO_ECEF_XYZ_NAV  WGS-84 observer ECEF (Vallado §3.4).

A_WGS84 = 6378137.0;
F_WGS84 = 1 / 298.257223563;
E_SQ = F_WGS84 * (2 - F_WGS84);
N_lat = A_WGS84 ./ sqrt(1 - E_SQ .* sin(lat).^2);
x = (N_lat + alt) .* cos(lat) .* cos(lon);
y = (N_lat + alt) .* cos(lat) .* sin(lon);
z = (N_lat .* (1 - E_SQ) + alt) .* sin(lat);
xyz = [x.'; y.'; z.'];

end

function R_stack = ecef2enu_stack_nav(lat, lon)

sl = sin(lon);
cl = cos(lon);
sla = sin(lat);
cla = cos(lat);
N = numel(lat);
R_stack = zeros(3, 3, N, 'like', lat);
R_stack(1, 1, :) = -sl;
R_stack(1, 2, :) = cl;
R_stack(1, 3, :) = 0;
R_stack(2, 1, :) = -sla .* cl;
R_stack(2, 2, :) = -sla .* sl;
R_stack(2, 3, :) = cla;
R_stack(3, 1, :) = cla .* cl;
R_stack(3, 2, :) = cla .* sl;
R_stack(3, 3, :) = sla;

end
