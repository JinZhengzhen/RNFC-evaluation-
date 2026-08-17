function [accessTab, sky] = compute_access(constellation, grid, t_arr, opts)
%COMPUTE_ACCESS  Line-of-sight access: elevation mask over (grid × satellites × time) [1].
%
%   Performance-oriented path: single J2-mean propagation batch, one batched kep2cart,
%   pagemtimes ECI→ECEF, then ENU projection without a per-grid loop over satellites/time.
%   Memory (dominant): holding r_rel / r_enu intermediates as 3×Nsat×Ngrid×Nt in double is
%   ~24×Nsat×Ngrid×Nt bytes; prefer opts.precision='single' for large products (e.g.
%   1000×20×1440 → ≈0.8 GB as single vs ≈1.6 GB double).
%
%   INPUTS
%     constellation  Struct §2.2: .sats(1:Nsat).coe, .epoch_utc (datetime UTC).
%     grid           §2.3: .lat, .lon (rad), .alt (m), column vectors Ngrid×1.
%     t_arr          Nt×1 datetime, TimeZone must be 'UTC'.
%     opts           Options (all optional with defaults):
%                      .min_elevation_deg (10), .sensor_half_angle_deg (60),
%                      .use_RGT_periodicity (true), .Np, .Nd (required if periodicity
%                      shortens simulation when span > Tr),
%                      .precision ('single'|'double', default 'single'),
%                      .store_sat_ecef (false): if true, accessTab.meta.sat_ecef is 3×Nsat×Nt
%                      (m, ECEF) aligned with t_arr for navperf.dop_timeseries.
%
%   OUTPUTS
%     accessTab  .visible (Ngrid×Nsat×Nt logical), .elevation (same, NaN if below horizon
%                by min-elev rule: store all elevations but mark invisible—here NaN where
%                not visible for clarity), .t_arr Nt×1, .meta.
%     sky        Optional; currently empty struct (reserved for az/range).
%
%   References:
%     [1] He et al., IEEE TAES 61(5), 2025 (RGT replication §2.3).
%     [2] Vallado, Fundamentals of Astrodynamics and Applications, 4th ed., 2013. §3.4 ENU.
%
% See ARCHITECTURE.md §2.3

arguments
    constellation (1,1) struct
    grid (1,1) struct
    t_arr (:,1) datetime
    opts (1,1) struct
end

sky = struct();
accessTab = struct('visible', [], 'elevation', [], 't_arr', t_arr, 'meta', struct());

mu = 3.986004418e14; % m³/s², WGS84 (orbit.propagate_J2_mean convention)

validate_time_utc(t_arr);
opts = normalize_access_opts(opts);

if ~isfield(constellation, 'sats') || isempty(constellation.sats)
    error('TWRNFC:coverage:InvalidInput', 'constellation.sats must be non-empty.');
end

if ~isfield(constellation, 'epoch_utc') || ~isdatetime(constellation.epoch_utc)
    error('TWRNFC:coverage:InvalidInput', 'constellation.epoch_utc must be datetime.');
end

Nsat = numel(constellation.sats);
Ngrid = numel(grid.lat);
Nt_req = numel(t_arr);

if Ngrid < 1 || Nsat < 1 || Nt_req < 1
    error('TWRNFC:coverage:InvalidInput', 'grid, satellites, and t_arr must be non-empty.');
end

dt_sec = sample_spacing_seconds(t_arr);
Tr = NaN;
if opts.use_RGT_periodicity
    if ~(isfield(opts, 'Np') && isfield(opts, 'Nd'))
        error('TWRNFC:coverage:InvalidInput', ...
            'opts.Np and opts.Nd are required when use_RGT_periodicity is true.');
    end
    Tr = orbit.repeat_period(opts.Np, opts.Nd); % Eq. (2) convention [1]; Tr = Nd*T_sidereal [orbit.repeat_period]
end

t_span = seconds(t_arr(end) - t_arr(1));
use_tile = opts.use_RGT_periodicity && isfinite(Tr) && (t_span > Tr);
if use_tile
    Nt_sub = max(1, floor(Tr / dt_sec) + 1);
    t_sub = t_arr(1) + seconds((0:Nt_sub - 1).' * dt_sec);
    idx_expand = mod((0:Nt_req - 1).', Nt_sub) + 1;
else
    t_sub = t_arr;
    Nt_sub = Nt_req;
    idx_expand = (1:Nt_req).';
end

t_sec_sub = seconds(t_sub - constellation.epoch_utc);
if any(~isfinite(t_sec_sub))
    error('TWRNFC:coverage:InvalidTime', 'Propagator times must be finite.');
end

coe0 = pack_coe0(constellation.sats, Nsat);
coe_t = orbit.propagate_J2_mean(coe0, t_sec_sub); % Vallado §9.6.1 J2-mean; defaults include_J2=true

coe_flat = struct( ...
    'a', coe_t.a(:), 'e', coe_t.e(:), 'i', coe_t.i(:), ...
    'RAAN', coe_t.RAAN(:), 'argp', coe_t.argp(:), 'M', coe_t.M(:));
[r_eci_flat, ~] = orbit.kep2cart(coe_flat, mu); % Vallado §2.6; batched 3×(Nsat*Nt_sub)
r_eci = reshape(r_eci_flat, 3, Nsat, Nt_sub); % pages: time

R_all = orbit.eci2ecef_matrix(t_sub); % includes_J2 polar motion off by default; Vallado §3.7
if opts.precision == "single"
    r_eci = single(r_eci);
    R_all = single(R_all);
end
r_ecef = pagemtimes(R_all, r_eci); % 3×Nsat×Nt_sub

lat = grid.lat(:);
lon = grid.lon(:);
alt_o = grid.alt(:);
if opts.precision == "single"
    lat = single(lat);
    lon = single(lon);
    alt_o = single(alt_o);
end

obs_xyz = geodetic_to_ecef_xyz(lat, lon, alt_o); % 3×Ngrid, Vallado §3.4 (same as orbit.topocentric)

% 3×Nsat×1×Nt for broadcasting with obs 3×1×Ngrid×1 → 3×Nsat×Ngrid×Nt
r4 = reshape(r_ecef, 3, Nsat, 1, Nt_sub);
obs4 = reshape(obs_xyz, 3, 1, Ngrid, 1); % 3×1×Ngrid×1
r_rel = r4 - obs4; % 3×Nsat×Ngrid×Nt (implicit expansion)

R_stack = ecef2enu_stack(lat, lon); % 3×3×Ngrid
r_perm = permute(r_rel, [1, 2, 4, 3]); % 3×Nsat×Nt×Ngrid — time after sat for column-major reshape
r_pg = reshape(r_perm, 3, Nsat * Nt_sub, Ngrid); % 3×(Nsat*Nt)×Ngrid
r_enu_pg = pagemtimes(R_stack, r_pg); % 3×(Nsat*Nt)×Ngrid; Vallado §3.4 / Misra ENU [2]
r_enu = reshape(r_enu_pg, 3, Nsat, Nt_sub, Ngrid);

east = reshape(r_enu(1, :, :, :), Nsat, Nt_sub, Ngrid);
north = reshape(r_enu(2, :, :, :), Nsat, Nt_sub, Ngrid);
up = reshape(r_enu(3, :, :, :), Nsat, Nt_sub, Ngrid);

rng = sqrt(east.^2 + north.^2 + up.^2);
tiny = rng < cast(1, 'like', rng);
el = asin(up ./ max(rng, cast(realmin('like', rng), 'like', rng))); % sin el = U/rng, Vallado §3.4
el(tiny) = cast(pi / 2, 'like', el);

el_min = cast(deg2rad(opts.min_elevation_deg), 'like', el);
vis = el > el_min;

el_out = el;
el_out(~vis) = NaN;

% Ngrid × Nsat × Nt
el_perm = permute(el_out, [3, 1, 2]);
vis_perm = permute(vis, [3, 1, 2]);

if use_tile
    el_perm = el_perm(:, :, idx_expand.');
    vis_perm = vis_perm(:, :, idx_expand.');
end

if opts.precision == "single"
    el_perm = single(el_perm);
else
    el_perm = double(el_perm);
end
vis_perm = logical(vis_perm);
Nt_out = numel(t_arr);
accessTab.visible = reshape(vis_perm, Ngrid, Nsat, Nt_out);
accessTab.elevation = reshape(el_perm, Ngrid, Nsat, Nt_out);
accessTab.t_arr = t_arr;
accessTab.meta = struct( ...
    'min_elevation_deg', opts.min_elevation_deg, ...
    'sensor_half_angle_deg', opts.sensor_half_angle_deg, ...
    'use_RGT_periodicity', opts.use_RGT_periodicity, ...
    'Tr_seconds', Tr, ...
    'Nt_sub', Nt_sub, ...
    'use_period_tile', use_tile, ...
    'dt_seconds', dt_sec, ...
    'precision', opts.precision, ...
    'mu_m3_s2', mu);

if opts.store_sat_ecef
    r_sat_out = r_ecef(:, :, idx_expand); % 3×Nsat×Nt_out (tile-aligned)
    if opts.precision == "single"
        r_sat_out = single(r_sat_out);
    end
    accessTab.meta.sat_ecef = r_sat_out;
end

end

function validate_time_utc(t_arr)

if any(ismissing(t_arr))
    error('TWRNFC:coverage:InvalidTime', 't_arr contains NaT.');
end
tz = t_arr.TimeZone;
if ischar(tz)
    ok = strcmpi(strtrim(string(tz)), "UTC");
else
    ok = all(strcmpi(strtrim(string(tz(:))), "UTC"));
end
if ~ok
    error('TWRNFC:coverage:InvalidTime', 'All t_arr entries must use TimeZone ''UTC''.');
end

end

function o = normalize_access_opts(opts)

o = opts;
if ~isfield(o, 'min_elevation_deg')
    o.min_elevation_deg = 10;
end
if ~isfield(o, 'sensor_half_angle_deg')
    o.sensor_half_angle_deg = 60;
end
if ~isfield(o, 'use_RGT_periodicity')
    o.use_RGT_periodicity = true;
end
if ~isfield(o, 'precision')
    o.precision = "single";
end
o.precision = lower(string(o.precision));
if o.precision ~= "single" && o.precision ~= "double"
    error('TWRNFC:coverage:InvalidInput', 'opts.precision must be ''single'' or ''double''.');
end
if ~isfield(o, 'store_sat_ecef')
    o.store_sat_ecef = false;
end
o.store_sat_ecef = logical(o.store_sat_ecef);

end

function dt = sample_spacing_seconds(t_arr)

d = seconds(diff(t_arr));
if isempty(d)
    dt = 0;
    return
end
dt0 = d(1);
if any(abs(d - dt0) > max(1e-6, 1e-9 * abs(seconds(t_arr(end) - t_arr(1)))))
    error('TWRNFC:coverage:InvalidInput', 't_arr must be uniformly spaced UTC datetimes.');
end
dt = dt0;

end

function coe0 = pack_coe0(sats, Nsat)

req = {'a', 'e', 'i', 'RAAN', 'argp', 'M'};
coe0 = struct('a', zeros(Nsat, 1), 'e', zeros(Nsat, 1), 'i', zeros(Nsat, 1), ...
    'RAAN', zeros(Nsat, 1), 'argp', zeros(Nsat, 1), 'M', zeros(Nsat, 1));

% LOOP-JUSTIFIED: constellation.sats is a MATLAB struct array; Nsat is O(10²) not grid-sized.
for k = 1:Nsat
    c = sats(k).coe;
    if ~all(isfield(c, req))
        error('TWRNFC:coverage:InvalidInput', 'sats(%d).coe missing required COE fields.', k);
    end
    coe0.a(k) = c.a;
    coe0.e(k) = c.e;
    coe0.i(k) = c.i;
    coe0.RAAN(k) = c.RAAN;
    coe0.argp(k) = c.argp;
    coe0.M(k) = c.M;
end

end

function xyz = geodetic_to_ecef_xyz(lat, lon, alt)
%GEODETIC_TO_ECEF_XYZ  Observer ECEF position; WGS-84 (orbit.topocentric / Vallado §3.4).

A_WGS84 = 6378137.0; % m
F_WGS84 = 1 / 298.257223563;
E_SQ = F_WGS84 * (2 - F_WGS84);
N_lat = A_WGS84 ./ sqrt(1 - E_SQ .* sin(lat).^2); % Vallado §3.4
x = (N_lat + alt) .* cos(lat) .* cos(lon);
y = (N_lat + alt) .* cos(lat) .* sin(lon);
z = (N_lat .* (1 - E_SQ) + alt) .* sin(lat);
xyz = [x.'; y.'; z.'];

end

function R_stack = ecef2enu_stack(lat, lon)
%ECEF2ENU_STACK  R_stack(:, :, g) maps ECEF delta to ENU at observer g [2].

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
