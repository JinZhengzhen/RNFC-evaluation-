function dArgp = J2_argp_rate(a, e, i_inc)
%J2_ARGP_RATE  J2-induced secular drift rate of argument of perigee.
%
%   Detailed description in ARCHITECTURE.md §2.1 (M1). Mean element rate dω/dt from
%   J2 only; implementation pending.
%
%   INPUTS
%     a     Semi-major axis (m), scalar or N×1 column.
%     e     Eccentricity (—), scalar or N×1 column.
%     i_inc Inclination (rad), scalar or N×1 column.
%
%   OUTPUTS
%     dArgp  Argument of perigee rate (rad/s), same length as inputs.
%
%   Formula (to be implemented; notation: n = mean motion, p = semi-latus rectum,
%   R_E = Earth equatorial radius, J2 coefficient):
%
%       dω/dt = (3/4)·n·J2·(R_E/p)^2·(5·cos²(i) − 1)
%
%   Physical notes:
%     - Critical inclinations satisfying 5 cos²(i) − 1 = 0 (~63.4349° / 116.5651°,
%       i.e. cos²(i) = 1/5) yield dω/dt = 0; Molniya / Tundra transfers exploit this.
%
%   See also: orbit.J2_node_rate, orbit.J2_mean_motion_correction.
%
%   References:
%     [1] Vallado, Fundamentals of Astrodynamics and Applications, 4th ed., 2013. §9.6.1, Eq. (9-39).
%     [2] Curtis, Orbital Mechanics for Engineering Students, 3rd ed., 2014. §10.4, Eq. (10.96).
%     [3] ARCHITECTURE.md §2.1
%
% See ARCHITECTURE.md §2.1

arguments
    a (:,1) double
    e (:,1) double
    i_inc (:,1) double
end

MU_EARTH = 3.986004418e14; % m^3/s^2, WGS84
R_E = 6378137.0; % m, WGS84 equatorial radius
J2_COEFF = 1.082626683e-3; % WGS84

if any(~isfinite(a)) || any(~isfinite(e)) || any(~isfinite(i_inc))
    error('TWRNFC:orbit:InvalidElement', 'Inputs must be finite (no NaN/Inf).');
end

lenA = numel(a);
lenE = numel(e);
lenI = numel(i_inc);
if ~(lenA == 1 && lenE == 1 && lenI == 1) && ~(lenA == lenE && lenA == lenI)
    error('TWRNFC:orbit:InvalidElement', 'Inputs must be scalars or same-length column vectors.');
end

if any(a <= R_E)
    error('TWRNFC:orbit:InvalidElement', 'Semi-major axis must be greater than R_Earth.');
end

if any(e < 0) || any(e >= 1)
    error('TWRNFC:orbit:InvalidElement', 'Eccentricity must satisfy 0 <= e < 1.');
end

if any(i_inc < 0) || any(i_inc > pi)
    error('TWRNFC:orbit:InvalidElement', 'Inclination must satisfy 0 <= i <= pi.');
end

n = sqrt(MU_EARTH ./ a.^3); % Vallado §9.6.1, Eq. (9-39)
p = a .* (1 - e.^2); % Vallado §9.6.1, Eq. (9-39)
factor_geom = (R_E ./ p).^2; % Vallado §9.6.1, Eq. (9-39)
factor_inc = 5 .* cos(i_inc).^2 - 1; % Vallado §9.6.1, Eq. (9-39)
dArgp = 0.75 .* n .* J2_COEFF .* factor_geom .* factor_inc; % Vallado §9.6.1, Eq. (9-39)

end
