function [r, v] = kep2cart(coe, mu)
%KEP2CART  Convert classical orbital elements to Cartesian state in ECI.
%
%   Detailed description in ARCHITECTURE.md §2.1 (M1). Converts COE to
%   position and velocity in the default ECI (J2000) frame; SI units.
%
%   INPUTS
%     coe   Classical orbital elements struct: a (m), e, i, RAAN, argp, M (rad).
%     mu    Gravitational parameter (m^3/s^2).
%
%   OUTPUTS
%     r     Position in ECI (m), 3×N.
%     v     Velocity in ECI (m/s), 3×N.
%
%   See also: orbit.cart2kep.
%
%   References:
%     [1] Vallado, Fundamentals of Astrodynamics and Applications, 4th ed., 2013. §2.6, Alg. 10.
%     [2] Curtis, Orbital Mechanics for Engineering Students, 3rd ed., 2013. §4.4.
%
% See ARCHITECTURE.md §2.1

arguments
    coe (1,1) struct
    mu (1,1) double {mustBePositive}
end

requiredFields = {'a', 'e', 'i', 'RAAN', 'argp', 'M'};
if ~isscalar(coe) || ~all(isfield(coe, requiredFields))
    error('TWRNFC:orbit:InvalidCOE', ...
        'coe must be a scalar struct with fields: a, e, i, RAAN, argp, M.');
end

a = coe.a;
e = coe.e;
i_inc = coe.i;
RAAN = coe.RAAN;
argp = coe.argp;
M = coe.M;

if ~(isnumeric(a) && isreal(a) && isvector(a)) || ...
   ~(isnumeric(e) && isreal(e) && isvector(e)) || ...
   ~(isnumeric(i_inc) && isreal(i_inc) && isvector(i_inc)) || ...
   ~(isnumeric(RAAN) && isreal(RAAN) && isvector(RAAN)) || ...
   ~(isnumeric(argp) && isreal(argp) && isvector(argp)) || ...
   ~(isnumeric(M) && isreal(M) && isvector(M))
    error('TWRNFC:orbit:InvalidCOE', 'All COE fields must be real numeric vectors.');
end

a = a(:);
e = e(:);
i_inc = i_inc(:);
RAAN = RAAN(:);
argp = argp(:);
M = M(:);

N = numel(a);
if N < 1 || numel(e) ~= N || numel(i_inc) ~= N || numel(RAAN) ~= N || ...
        numel(argp) ~= N || numel(M) ~= N
    error('TWRNFC:orbit:InvalidCOE', 'All COE fields must have identical lengths.');
end

if any(~isfinite(a)) || any(~isfinite(e)) || any(~isfinite(i_inc)) || ...
        any(~isfinite(RAAN)) || any(~isfinite(argp)) || any(~isfinite(M))
    error('TWRNFC:orbit:InvalidCOE', 'COE fields must be finite (no NaN/Inf).');
end

if any(a <= 0)
    error('TWRNFC:orbit:InvalidCOE', 'Semi-major axis must be positive.');
end

if any(e < 0) || any(e >= 1)
    error('TWRNFC:orbit:InvalidCOE', 'Eccentricity must satisfy 0 <= e < 1.');
end

if any(i_inc < 0) || any(i_inc > pi)
    error('TWRNFC:orbit:InvalidCOE', 'Inclination must satisfy 0 <= i <= pi.');
end

tol = 1e-12;
maxIter = 50;

E = M + e .* sin(M); % Vallado §2.6, Alg. 10 (initial guess)
converged = false;

% LOOP-JUSTIFIED: Newton iterations (fixed count), not over satellites.
for k = 1:maxIter
    f = E - e .* sin(E) - M; % Vallado §2.6, Alg. 10 (Kepler equation)
    if max(abs(f)) < tol
        converged = true;
        break;
    end
    fprime = 1 - e .* cos(E); % Vallado §2.6, Alg. 10 (derivative)
    E = E - f ./ fprime; % Vallado §2.6, Alg. 10 (Newton update)
end

if ~converged
    error('TWRNFC:orbit:KeplerNoConverge', ...
        'Kepler solver did not converge within %d iterations.', maxIter);
end

denom = 1 - e .* cos(E);
sin_nu = sqrt(1 - e.^2) .* sin(E) ./ denom; % Vallado §2.6, Alg. 10
cos_nu = (cos(E) - e) ./ denom; % Vallado §2.6, Alg. 10
nu = atan2(sin_nu, cos_nu); % Vallado §2.6, Alg. 10

p = a .* (1 - e.^2); % Vallado §2.6, Alg. 10
r_mag = p ./ (1 + e .* cos(nu)); % Vallado §2.6, Alg. 10
r_pqw_x = r_mag .* cos(nu); % Vallado §2.6, Alg. 10
r_pqw_y = r_mag .* sin(nu); % Vallado §2.6, Alg. 10
v_scale = sqrt(mu ./ p); % Vallado §2.6, Alg. 10
v_pqw_x = -sin(nu) .* v_scale; % Vallado §2.6, Alg. 10
v_pqw_y = (e + cos(nu)) .* v_scale; % Vallado §2.6, Alg. 10

cosO = cos(RAAN);
sinO = sin(RAAN);
cosi = cos(i_inc);
sini = sin(i_inc);
cosw = cos(argp);
sinw = sin(argp);

Q11 = cosO .* cosw - sinO .* sinw .* cosi; % Vallado §2.6, Alg. 10
Q12 = -cosO .* sinw - sinO .* cosw .* cosi; % Vallado §2.6, Alg. 10
Q21 = sinO .* cosw + cosO .* sinw .* cosi; % Vallado §2.6, Alg. 10
Q22 = -sinO .* sinw + cosO .* cosw .* cosi; % Vallado §2.6, Alg. 10
Q31 = sinw .* sini; % Vallado §2.6, Alg. 10
Q32 = cosw .* sini; % Vallado §2.6, Alg. 10

r_x = Q11 .* r_pqw_x + Q12 .* r_pqw_y; % Vallado §2.6, Alg. 10
r_y = Q21 .* r_pqw_x + Q22 .* r_pqw_y; % Vallado §2.6, Alg. 10
r_z = Q31 .* r_pqw_x + Q32 .* r_pqw_y; % Vallado §2.6, Alg. 10
v_x = Q11 .* v_pqw_x + Q12 .* v_pqw_y; % Vallado §2.6, Alg. 10
v_y = Q21 .* v_pqw_x + Q22 .* v_pqw_y; % Vallado §2.6, Alg. 10
v_z = Q31 .* v_pqw_x + Q32 .* v_pqw_y; % Vallado §2.6, Alg. 10

r = [r_x.'; r_y.'; r_z.'];
v = [v_x.'; v_y.'; v_z.'];

end

function mustBePositive(x)
if ~(isreal(x) && isfinite(x) && x > 0)
    error('TWRNFC:orbit:InvalidMu', 'mu must be a positive finite scalar.');
end
end
