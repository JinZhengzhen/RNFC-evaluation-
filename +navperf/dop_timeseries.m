% EVALUATOR_VERSION = 'navperf_dop_v1_lsq_20250517';  % frozen manifest token; see navperf.dop_evaluator_version
function dopTab = dop_timeseries(accessLEO, accessGNSS, grid, t_arr, opts)
%DOP_TIMESERIES  Joint LEO + GNSS DOP time series (Ngrid×Nt) via geometry_matrix / compute_DOP.
%
%   Consumes AccessTable-compatible structs with .visible (Ngrid×Nsat×Nt), .t_arr, and
%   .meta.sat_ecef (3×Nsat×Nt, m ECEF). Outermost loop is PARFOR over grid when
%   Ngrid*Nt≥250000 (starts parpool('threads') if no pool); inner loop over time.
%   Ill-conditioned H warnings are suppressed for this hot path and restored afterward.

arguments
    accessLEO (1,1) struct
    accessGNSS (1,1) struct
    grid (1,1) struct
    t_arr (:,1) datetime
    opts (1,1) struct
end

assert_access_like_local(accessLEO, 'accessLEO');
assert_access_like_local(accessGNSS, 'accessGNSS');
assert_sat_ecef_local(accessLEO, 'accessLEO');
assert_sat_ecef_local(accessGNSS, 'accessGNSS');

validate_time_dop(t_arr);
if ~isequal(accessLEO.t_arr, t_arr) || ~isequal(accessGNSS.t_arr, t_arr)
    error('TWRNFC:navperf:InvalidInput', 'access*.t_arr must match t_arr.');
end

[Ngrid, NsatL, Nt] = size(accessLEO.visible);
if size(accessGNSS.visible, 1) ~= Ngrid || size(accessGNSS.visible, 3) ~= Nt
    error('TWRNFC:navperf:InvalidInput', 'LEO/GNSS visibility tensor shapes mismatch.');
end
NsatG = size(accessGNSS.visible, 2);

lat = grid.lat(:);
lon = grid.lon(:);
alt_o = grid.alt(:);
if numel(lat) ~= Ngrid
    error('TWRNFC:navperf:InvalidInput', 'grid size must match accessLEO Ngrid.');
end

obs_xyz = geodetic_to_ecef_xyz_dop(double(lat), double(lon), double(alt_o));

gopts = normalize_dop_geom_opts(opts, NsatL, NsatG);

GDOP = nan(Ngrid, Nt);
PDOP = nan(Ngrid, Nt);
HDOP = nan(Ngrid, Nt);
VDOP = nan(Ngrid, Nt);
TDOP = nan(Ngrid, Nt);
Nsat_vis = zeros(Ngrid, Nt, 'uint32');

satL = double(accessLEO.meta.sat_ecef);
satG = double(accessGNSS.meta.sat_ecef);
if size(satL, 2) ~= NsatL || size(satL, 3) ~= Nt
    error('TWRNFC:navperf:InvalidInput', 'accessLEO.meta.sat_ecef must be 3×Nsat_LEO×Nt.');
end
if size(satG, 2) ~= NsatG || size(satG, 3) ~= Nt
    error('TWRNFC:navperf:InvalidInput', 'accessGNSS.meta.sat_ecef must be 3×Nsat_GNSS×Nt.');
end

bigJob = (Ngrid * Nt) >= 250000;
useParallel = bigJob;
if isfield(opts, 'use_parallel') && ~isempty(opts.use_parallel)
    useParallel = logical(opts.use_parallel);
end
if useParallel && isempty(gcp('nocreate'))
    try %#ok<TRYNC>
        parpool('threads');
    catch
    end
end

wDop = warning('query', 'TWRNFC:navperf:IllConditioned');
wSing = warning('query', 'MATLAB:nearlySingularMatrix');
warning('off', 'TWRNFC:navperf:IllConditioned');
warning('off', 'MATLAB:nearlySingularMatrix');
try

    % LOOP-JUSTIFIED: per-grid geometry / visibility partitioning (see prompt §3B).
    if useParallel
        parfor g = 1:Ngrid
            [gD, gP, gH, gV, gT, gN] = local_eval_grid_dop(g, Nt, obs_xyz, ...
                accessLEO, accessGNSS, satL, satG, gopts);
            GDOP(g, :) = gD;
            PDOP(g, :) = gP;
            HDOP(g, :) = gH;
            VDOP(g, :) = gV;
            TDOP(g, :) = gT;
            Nsat_vis(g, :) = gN;
        end
    else
        for g = 1:Ngrid
            [gD, gP, gH, gV, gT, gN] = local_eval_grid_dop(g, Nt, obs_xyz, ...
                accessLEO, accessGNSS, satL, satG, gopts);
            GDOP(g, :) = gD;
            PDOP(g, :) = gP;
            HDOP(g, :) = gH;
            VDOP(g, :) = gV;
            TDOP(g, :) = gT;
            Nsat_vis(g, :) = gN;
        end
    end

finally
    warning(wDop.state, 'TWRNFC:navperf:IllConditioned');
    warning(wSing.state, 'MATLAB:nearlySingularMatrix');
end

dopTab = struct();
dopTab.GDOP = GDOP;
dopTab.PDOP = PDOP;
dopTab.HDOP = HDOP;
dopTab.VDOP = VDOP;
dopTab.TDOP = TDOP;
dopTab.Nsat_visible = double(Nsat_vis);
dopTab.t_arr = t_arr;
dopTab.meta = struct('clock_per_system', gopts.clock_per_system, 'frame', string(gopts.frame));

end

function [gD, gP, gH, gV, gT, gN] = local_eval_grid_dop(g, Nt, obs_xyz, ...
    accessLEO, accessGNSS, satL, satG, gopts)

user = obs_xyz(:, g);
gD = nan(1, Nt);
gP = nan(1, Nt);
gH = nan(1, Nt);
gV = nan(1, Nt);
gT = nan(1, Nt);
gN = zeros(1, Nt, 'uint32');
for ti = 1:Nt
    mL = accessLEO.visible(g, :, ti);
    mG = accessGNSS.visible(g, :, ti);
    nL = nnz(mL);
    nG = nnz(mG);
    gN(ti) = nL + nG;
    if nL + nG < 1
        continue
    end
    sL = satL(:, mL, ti);
    sG = satG(:, mG, ti);
    sat = [sL, sG];
    sys = [gopts.system_id_LEO(mL); gopts.system_id_GNSS(mG)];
    go = struct( ...
        'system_id', sys, ...
        'clock_per_system', gopts.clock_per_system, ...
        'frame', gopts.frame);
    H = navperf.geometry_matrix(sat, user, go);
    d = navperf.compute_DOP(H);
    gD(ti) = d.GDOP;
    gP(ti) = d.PDOP;
    gH(ti) = d.HDOP;
    gV(ti) = d.VDOP;
    gT(ti) = d.TDOP;
end

end

function assert_access_like_local(acc, name)

req = {'visible', 'elevation', 't_arr', 'meta'};
for k = 1:numel(req)
    if ~isfield(acc, req{k})
        error('TWRNFC:navperf:InvalidInput', '%s missing field .%s.', name, req{k});
    end
end
if ~islogical(acc.visible)
    error('TWRNFC:navperf:InvalidInput', '%s.visible must be logical.', name);
end

end

function assert_sat_ecef_local(acc, name)

if ~isfield(acc.meta, 'sat_ecef')
    error('TWRNFC:navperf:InvalidInput', '%s.meta.sat_ecef is required.', name);
end
s = acc.meta.sat_ecef;
if ~isnumeric(s) || size(s, 1) ~= 3 %#ok<ISMAT>
    error('TWRNFC:navperf:InvalidInput', '%s.meta.sat_ecef must be 3×Nsat×Nt.', name);
end
% Nt=1: MATLAB may squeeze 3×Nsat×1 to 3×Nsat (ndims=2); size(s,3) is still 1.
if ndims(s) == 2 %#ok<ISMAT>
    return
end
if ndims(s) ~= 3 %#ok<ISMAT>
    error('TWRNFC:navperf:InvalidInput', '%s.meta.sat_ecef must be 3×Nsat×Nt.', name);
end

end

function validate_time_dop(t_arr)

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

function o = normalize_dop_geom_opts(opts, NsatL, NsatG)

o.clock_per_system = true;
o.frame = "ENU";
if isfield(opts, 'clock_per_system')
    o.clock_per_system = logical(opts.clock_per_system);
end
if isfield(opts, 'frame')
    o.frame = string(opts.frame);
end

if isfield(opts, 'system_id_LEO') && ~isempty(opts.system_id_LEO)
    o.system_id_LEO = string(opts.system_id_LEO(:));
else
    o.system_id_LEO = repmat("LEO", NsatL, 1);
end
if numel(o.system_id_LEO) ~= NsatL
    error('TWRNFC:navperf:InvalidInput', 'opts.system_id_LEO must have Nsat_LEO elements.');
end

if isfield(opts, 'system_id_GNSS') && ~isempty(opts.system_id_GNSS)
    o.system_id_GNSS = string(opts.system_id_GNSS(:));
else
    o.system_id_GNSS = repmat("GPS", NsatG, 1);
end
if numel(o.system_id_GNSS) ~= NsatG
    error('TWRNFC:navperf:InvalidInput', 'opts.system_id_GNSS must have Nsat_GNSS elements.');
end

end

function xyz = geodetic_to_ecef_xyz_dop(lat, lon, alt)

A_WGS84 = 6378137.0;
F_WGS84 = 1 / 298.257223563;
E_SQ = F_WGS84 * (2 - F_WGS84);
N_lat = A_WGS84 ./ sqrt(1 - E_SQ .* sin(lat).^2);
x = (N_lat + alt) .* cos(lat) .* cos(lon);
y = (N_lat + alt) .* cos(lat) .* sin(lon);
z = (N_lat .* (1 - E_SQ) + alt) .* sin(lat);
xyz = [x.'; y.'; z.'];

end
