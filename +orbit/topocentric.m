function [az, el, rng] = topocentric(r_sat_ecef, llh_obs)
%TOPOCENTRIC  Azimuth, elevation, and range in observer-centered ENU frame (ECEF input).
%
%   Computes line-of-sight from a fixed observer geodetic location to N satellites given
%   their ECEF positions. Azimuth is clockwise from north through east (GNSS convention).
%   Shared WGS84 semi-major axis and flattening with orbit.ecef2geodetic (A_WGS84, F_WGS84,
%   derived E_SQ).
%
%   INPUTS
%     r_sat_ecef  Satellite positions in ECEF (m), 3×N (N≥1).
%     llh_obs     Observer latitude (rad), longitude (rad), height above ellipsoid (m), 3×1.
%
%   OUTPUTS
%     az   Azimuth (rad), from north toward east, in [0, 2π), 1×N.
%     el   Elevation (rad), in [-π/2, π/2], 1×N.
%     rng  Slant range (m); degenerate coincidence sets rng=0, az=0, el=π/2 (non-error).
%
%   See also: orbit.ecef2geodetic, orbit.eci2ecef_matrix.
%
%   References:
%     [1] Vallado, Fundamentals of Astrodynamics and Applications, 4th ed., 2013. §3.4, Alg. 27.
%     [2] Misra & Enge, Global Positioning System: Signals, Measurements, and Performance,
%         2nd ed., 2006. §4.A (ENU transformation).
%
% See ARCHITECTURE.md §2.1

arguments
    r_sat_ecef (3, :) double
    llh_obs (3, 1) double
end

if any(~isfinite(r_sat_ecef(:))) || any(~isfinite(llh_obs))
    error('TWRNFC:orbit:InvalidState', 'Inputs must be finite (no NaN/Inf).');
end

lat = llh_obs(1);
lon = llh_obs(2);
alt_obs = llh_obs(3);

if lat < -pi / 2 || lat > pi / 2
    error('TWRNFC:orbit:InvalidElement', 'Latitude must satisfy |lat| ≤ π/2 rad.');
end

if alt_obs < -1000 || alt_obs > 1e7
    error('TWRNFC:orbit:InvalidElement', ...
        'Observer altitude must be in [-1000, 1e7] m per operational envelope.');
end

% WGS84 — shared with orbit.ecef2geodetic.m (ecef2geodetic.m lines 37–40).
A_WGS84 = 6378137.0; % m
F_WGS84 = 1 / 298.257223563;
E_SQ = F_WGS84 * (2 - F_WGS84);

% Observer ECEF from geodetic (prime-vertical radius form; Vallado §3.4 ellipsoid geometry).
N_lat = A_WGS84 / sqrt(1 - E_SQ * sin(lat) ^ 2); % Vallado §3.4
r_obs_ecef = [ ...
        (N_lat + alt_obs) * cos(lat) * cos(lon); ...
        (N_lat + alt_obs) * cos(lat) * sin(lon); ...
        (N_lat * (1 - E_SQ) + alt_obs) * sin(lat)];

r_rel_ecef = r_sat_ecef - r_obs_ecef;

sl = sin(lon);
cl = cos(lon);
sla = sin(lat);
cla = cos(lat);

% Vallado §3.4 / Alg. 27 ECEF→ENU rotation (east, north, up rows).
R_ecef2enu = [-sl, cl, 0; ...
        -sla * cl, -sla * sl, cla; ...
        cla * cl, cla * sl, sla];

r_enu = R_ecef2enu * r_rel_ecef;

east = r_enu(1, :);
north = r_enu(2, :);
up = r_enu(3, :);

rng = sqrt(east.^2 + north.^2 + up.^2);

overlap = rng < 1;

az = zeros(1, size(r_rel_ecef, 2));
el = zeros(1, size(r_rel_ecef, 2));

normal = ~overlap;
el(normal) = asin(up(normal) ./ rng(normal)); % Vallado §3.4 (sin el = U/rng); NOT U/sqrt(E²+N²).
az(normal) = mod(atan2(east(normal), north(normal)), 2 * pi); % atan2(E,N): GNSS cw-from-north (Misra §4.A).

% Degenerate coincidence: zenith convention (non-exception engineering response).
az(overlap) = 0;
el(overlap) = pi / 2;
rng(overlap) = 0;

end
