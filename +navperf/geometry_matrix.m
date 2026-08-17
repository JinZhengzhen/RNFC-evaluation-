function H = geometry_matrix(sat_pos_ecef, user_pos_ecef, opts)
%GEOMETRY_MATRIX  Single-epoch geometry matrix for GNSS / LEO combinations (Li et al. [6]).
%
%   Each row is [-êᵀ, clock partitioning]: ê is user-to-satellite unit vector in the
%   frame selected by opts.frame (ECEF or local ENU at user). Clock columns are either
%   one per system (opts.clock_per_system true) or a single common clock (false).
%
%   INPUTS
%     sat_pos_ecef  3×Nsat, satellite positions (m, ECEF).
%     user_pos_ecef 3×1 user position (m, ECEF).
%     opts          Struct with fields:
%                     .system_id (Nsat×1 categorical/string) required when Nsat≥1.
%                     .clock_per_system (1,1) logical, default true.
%                     .frame ('ENU'|'ECEF'), default 'ENU'.
%
%   OUTPUTS
%     H  Nsat × (3 + Nclk), Nclk = Nsys (multi-clock) or 1 (common clock).
%
%   See also: navperf.compute_DOP, orbit.ecef2geodetic, orbit.topocentric.
%
%   References:
%     [6] Li et al., J. Geodesy, 93(5), 2019 (multi-GNSS geometry / design matrix context).
%     [2] Misra & Enge, GNSS, 2nd ed., §4.A (ENU line-of-sight convention).
%
% See ARCHITECTURE.md §2.4

arguments
    sat_pos_ecef (3,:) double
    user_pos_ecef (3,1) double
    opts (1,1) struct
end

opts = normalize_geom_opts(opts);
Nsat = size(sat_pos_ecef, 2);
if Nsat < 1
    error('TWRNFC:navperf:InvalidInput', 'Require at least one satellite (3×Nsat, Nsat≥1).');
end

if ~isfield(opts, 'system_id') || isempty(opts.system_id)
    error('TWRNFC:navperf:InvalidInput', 'opts.system_id (Nsat×1) is required.');
end

sys = string(opts.system_id(:));
if numel(sys) ~= Nsat
    error('TWRNFC:navperf:InvalidInput', 'opts.system_id must have Nsat elements.');
end

los = sat_pos_ecef - user_pos_ecef;
rn = vecnorm(los, 2, 1);
if any(rn < 1) || any(~isfinite(rn))
    error('TWRNFC:navperf:InvalidState', 'LOS range must be finite and ≥1 m.');
end
u_ecef = los ./ rn; % 3×Nsat, unit vectors user → satellite

frame = upper(string(opts.frame));
if frame == "ENU"
    llh = orbit.ecef2geodetic(user_pos_ecef);
    lat = llh(1);
    lon = llh(2);
    R_ecef2enu = build_R_ecef2enu(lat, lon); % Vallado §3.4; same as orbit.topocentric
    u = R_ecef2enu * u_ecef; % columns in ENU
elseif frame == "ECEF"
    u = u_ecef;
else
    error('TWRNFC:navperf:InvalidInput', 'opts.frame must be ''ENU'' or ''ECEF''.');
end

Hgeom = -u.'; % Nsat×3, standard ∂ρ/∂x row convention [6]

if opts.clock_per_system
    [lbls, ~, gid] = unique(sys, 'stable');
    Nsys = numel(lbls);
    Hclk = zeros(Nsat, Nsys);
    % LOOP-JUSTIFIED: Nsys is number of constellations (≪ Nsat), not time/grid sized.
    for c = 1:Nsys
        Hclk(:, c) = double(gid == c);
    end
else
    Hclk = ones(Nsat, 1);
end

H = [Hgeom, Hclk];

end

function opts = normalize_geom_opts(opts)

if ~isfield(opts, 'clock_per_system') || isempty(opts.clock_per_system)
    opts.clock_per_system = true;
end
if ~isfield(opts, 'frame') || strlength(strtrim(string(opts.frame))) == 0
    opts.frame = "ENU";
end

end

function R = build_R_ecef2enu(lat, lon)
%BUILD_R_ECEF2ENU  Vallado §3.4 ECEF→ENU rotation (identical row set to orbit.topocentric).

sl = sin(lon);
cl = cos(lon);
sla = sin(lat);
cla = cos(lat);
R = [-sl, cl, 0; ...
        -sla * cl, -sla * sl, cla; ...
        cla * cl, cla * sl, sla];

end
