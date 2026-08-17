function coe = cart2kep(r, v, mu)
%CART2KEP  Convert Cartesian state in ECI to classical orbital elements.
%
%   Detailed description in ARCHITECTURE.md §2.1 (M1). SI units; angles in rad.
%
%   INPUTS
%     r     Position in ECI (m), 3×N.
%     v     Velocity in ECI (m/s), 3×N.
%     mu    Gravitational parameter (m^3/s^2).
%
%   OUTPUTS
%     coe   Struct with fields a (m), e, i, RAAN, argp, M (rad); see §2.1 Data Contract.
%           Empty r/v inputs are rejected with TWRNFC:orbit:InvalidState.
%
%   See also: orbit.kep2cart.
%
%   References:
%     [1] Vallado, Fundamentals of Astrodynamics and Applications, 4th ed., 2013. §2.5, Alg. 9.
%     [2] Curtis, Orbital Mechanics for Engineering Students, 3rd ed., 2013. §4.3.
%
% See ARCHITECTURE.md §2.1

arguments
    r (3,:) double
    v (3,:) double
    mu (1,1) double {mustBePositive}
end

if ~isreal(r) || ~isreal(v)
    error('TWRNFC:orbit:InvalidState', 'r and v must be real-valued.');
end

if size(r, 2) ~= size(v, 2)
    error('TWRNFC:orbit:InvalidState', 'r and v must have the same number of columns.');
end

if isempty(r) || size(r, 2) < 1
    error('TWRNFC:orbit:InvalidState', 'r and v must be non-empty 3xN arrays.');
end

if any(~isfinite(r(:))) || any(~isfinite(v(:)))
    error('TWRNFC:orbit:InvalidState', 'r and v must be finite (no NaN/Inf).');
end

N = size(r, 2);
r_mag = sqrt(sum(r.^2, 1)); % Vallado §2.5, Alg. 9
v_mag = sqrt(sum(v.^2, 1)); % Vallado §2.5, Alg. 9

if any(r_mag < 1e-3)
    error('TWRNFC:orbit:InvalidState', 'Position magnitude must be >= 1e-3 m.');
end

h = cross(r, v, 1); % Vallado §2.5, Alg. 9
h_mag = sqrt(sum(h.^2, 1)); % Vallado §2.5, Alg. 9

K = [0; 0; 1];
n = cross(repmat(K, 1, N), h, 1); % Vallado §2.5, Alg. 9
n_mag = sqrt(sum(n.^2, 1)); % Vallado §2.5, Alg. 9

rv = sum(r .* v, 1); % Vallado §2.5, Alg. 9
e_vec = ((v_mag.^2 - mu ./ r_mag) .* r - rv .* v) ./ mu; % Vallado §2.5, Alg. 9
e = sqrt(sum(e_vec.^2, 1)); % Vallado §2.5, Alg. 9

xi = v_mag.^2 / 2 - mu ./ r_mag; % Vallado §2.5, Alg. 9
if any(xi >= 0)
    error('TWRNFC:orbit:NonEllipticalOrbit', 'Only elliptical orbits are supported.');
end

if any(e >= 1 - 1e-10)
    error('TWRNFC:orbit:NonEllipticalOrbit', 'Only elliptical orbits are supported.');
end

a = -mu ./ (2 * xi); % Vallado §2.5, Alg. 9

cos_i = h(3, :) ./ h_mag; % Vallado §2.5, Alg. 9
cos_i = clamp_unit(cos_i);
i = acos(cos_i); % Vallado §2.5, Alg. 9

is_circ = e < 1e-10;
is_eq = (i < 1e-10) | (abs(i - pi) < 1e-10);
is_circ_eq = is_circ & is_eq;

Omega = zeros(1, N);
argp = zeros(1, N);
nu = zeros(1, N);

mask_raan = ~is_eq;
if any(mask_raan)
    idx = find(mask_raan);
    cos_Omega = n(1, idx) ./ n_mag(idx); % Vallado §2.5, Alg. 9
    cos_Omega = clamp_unit(cos_Omega);
    Omega(idx) = acos(cos_Omega); % Vallado §2.5, Alg. 9
    flip = n(2, idx) < 0;
    Omega(idx(flip)) = 2 * pi - Omega(idx(flip)); % Vallado §2.5, Alg. 9
end
Omega(is_eq) = 0; % Degenerate: equatorial orbit

mask_argp = ~is_circ & ~is_eq;
if any(mask_argp)
    idx = find(mask_argp);
    cos_argp = sum(n(:, idx) .* e_vec(:, idx), 1) ./ (n_mag(idx) .* e(idx)); % Vallado §2.5, Alg. 9
    cos_argp = clamp_unit(cos_argp);
    argp(idx) = acos(cos_argp); % Vallado §2.5, Alg. 9
    flip = e_vec(3, idx) < 0;
    argp(idx(flip)) = 2 * pi - argp(idx(flip)); % Vallado §2.5, Alg. 9
end

mask_eq_ell = is_eq & ~is_circ;
if any(mask_eq_ell)
    idx = find(mask_eq_ell);
    cos_varpi = e_vec(1, idx) ./ e(idx); % Vallado §2.5, Alg. 9
    cos_varpi = clamp_unit(cos_varpi);
    varpi = acos(cos_varpi); % Vallado §2.5, Alg. 9
    flip = e_vec(2, idx) < 0;
    varpi(flip) = 2 * pi - varpi(flip); % Vallado §2.5, Alg. 9
    argp(idx) = varpi;
end

argp(is_circ) = 0; % Degenerate: circular orbit

mask_nu = ~is_circ;
if any(mask_nu)
    idx = find(mask_nu);
    cos_nu = sum(e_vec(:, idx) .* r(:, idx), 1) ./ (e(idx) .* r_mag(idx)); % Vallado §2.5, Alg. 9
    cos_nu = clamp_unit(cos_nu);
    nu(idx) = acos(cos_nu); % Vallado §2.5, Alg. 9
    flip = rv(idx) < 0;
    nu(idx(flip)) = 2 * pi - nu(idx(flip)); % Vallado §2.5, Alg. 9
end

mask_circ_ne = is_circ & ~is_eq;
if any(mask_circ_ne)
    idx = find(mask_circ_ne);
    cos_u = sum(n(:, idx) .* r(:, idx), 1) ./ (n_mag(idx) .* r_mag(idx)); % Vallado §2.5, Alg. 9
    cos_u = clamp_unit(cos_u);
    u = acos(cos_u); % Vallado §2.5, Alg. 9
    flip = r(3, idx) < 0;
    u(flip) = 2 * pi - u(flip); % Vallado §2.5, Alg. 9
    nu(idx) = u;
end

if any(is_circ_eq)
    idx = find(is_circ_eq);
    cos_lambda = r(1, idx) ./ r_mag(idx); % Vallado §2.5, Alg. 9
    cos_lambda = clamp_unit(cos_lambda);
    lambda = acos(cos_lambda); % Vallado §2.5, Alg. 9
    flip = r(2, idx) < 0;
    lambda(flip) = 2 * pi - lambda(flip); % Vallado §2.5, Alg. 9
    nu(idx) = lambda;
end

denom = 1 + e .* cos(nu); % Vallado §2.5, Alg. 9
sin_E = sqrt(1 - e.^2) .* sin(nu) ./ denom; % Vallado §2.5, Alg. 9
cos_E = (e + cos(nu)) ./ denom; % Vallado §2.5, Alg. 9
E = atan2(sin_E, cos_E); % Vallado §2.5, Alg. 9
M = E - e .* sin(E); % Vallado §2.5, Alg. 9

Omega = mod(Omega, 2 * pi);
argp = mod(argp, 2 * pi);
M = mod(M, 2 * pi);

coe = struct();
coe.a = a(:);
coe.e = e(:);
coe.i = i(:);
coe.RAAN = Omega(:);
coe.argp = argp(:);
coe.M = M(:);

end

function mustBePositive(x)
if ~(isreal(x) && isfinite(x) && x > 0)
    error('TWRNFC:orbit:InvalidMu', 'mu must be a positive finite scalar.');
end
end

function y = clamp_unit(x)
y = max(-1, min(1, x));
end
