function dM = J2_mean_motion_correction(a, e, i_inc)
%J2_MEAN_MOTION_CORRECTION  J2 contribution to mean motion correction (mean anomaly rate).
%
%   Detailed description in ARCHITECTURE.md §2.1 (M1). Used with J2 secular models.
%
%   INPUTS
%     a     Semi-major axis (m), scalar or N×1 column.
%     e     Eccentricity (—), scalar or N×1 column.
%     i_inc Inclination (rad), scalar or N×1 column.
%
%   OUTPUTS
%     dM    Mean motion correction term (rad/s) per chosen mean-element theory.
%
%   See also: orbit.J2_node_rate, orbit.propagate_J2_mean.
%
%   References:
%     [1] Vallado, Fundamentals of Astrodynamics and Applications, 4th ed., 2013. §9.6.1, Eq. (9-38).
%     [2] Curtis, Orbital Mechanics for Engineering Students, 3rd ed., 2014. §10.4, Eq. (10.98).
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

n = sqrt(MU_EARTH ./ a.^3); % Vallado §9.6.1, Eq. (9-38)
p = a .* (1 - e.^2); % Vallado §9.6.1, Eq. (9-38)
factor_geom = (R_E ./ p).^2; % Vallado §9.6.1, Eq. (9-38)
factor_ecc = sqrt(1 - e.^2); % Vallado §9.6.1, Eq. (9-38)
factor_inc = 1 - 1.5 .* sin(i_inc).^2; % Vallado §9.6.1, Eq. (9-38)
dM = 1.5 .* n .* J2_COEFF .* factor_geom .* factor_ecc .* factor_inc; % Vallado §9.6.1, Eq. (9-38)

end
