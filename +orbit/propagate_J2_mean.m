function coe_t = propagate_J2_mean(coe0, t_arr, opts)
%PROPAGATE_J2_MEAN  Propagate mean classical elements under J2 secular rates.
%
%   Detailed description in ARCHITECTURE.md §2.1 (M1). Propagates along column
%   vector t_arr (s); output COE time series aligned with t_arr.
%
%   INPUTS
%     coe0   Initial COE struct: a (m), e, i, RAAN, argp, M (rad).
%     t_arr  UTC time offsets or epochs (s), Nt×1.
%     opts   Options: include_J2, include_drag.
%
%   OUTPUTS
%     coe_t  COE struct with fields N×Nt matrices.
%
%   See also: orbit.J2_node_rate, orbit.J2_mean_motion_correction, orbit.J2_argp_rate.
%
%   References:
%     [1] Vallado, Fundamentals of Astrodynamics and Applications, 4th ed., 2013. §9.6.1.
%     [2] Curtis, Orbital Mechanics for Engineering Students, 3rd ed., 2014. §10.4.
%
% See ARCHITECTURE.md §2.1

arguments
    coe0 (1,1) struct
    t_arr (:,1) double
    opts.include_J2 (1,1) logical = true
    opts.include_drag (1,1) logical = false
end

MU_EARTH = 3.986004418e14; % m^3/s^2, WGS84
R_EARTH = 6378137.0; % m, WGS84 equatorial radius

if opts.include_drag
    error('TWRNFC:orbit:NotImplemented', 'Drag modeling is not implemented.');
end

requiredFields = {'a', 'e', 'i', 'RAAN', 'argp', 'M'};
if ~isscalar(coe0) || ~all(isfield(coe0, requiredFields))
    error('TWRNFC:orbit:InvalidCOE', ...
        'coe0 must be a scalar struct with fields: a, e, i, RAAN, argp, M.');
end

a0 = coe0.a;
e0 = coe0.e;
i0 = coe0.i;
RAAN0 = coe0.RAAN;
argp0 = coe0.argp;
M0 = coe0.M;

if ~(isnumeric(a0) && isreal(a0) && isvector(a0)) || ...
   ~(isnumeric(e0) && isreal(e0) && isvector(e0)) || ...
   ~(isnumeric(i0) && isreal(i0) && isvector(i0)) || ...
   ~(isnumeric(RAAN0) && isreal(RAAN0) && isvector(RAAN0)) || ...
   ~(isnumeric(argp0) && isreal(argp0) && isvector(argp0)) || ...
   ~(isnumeric(M0) && isreal(M0) && isvector(M0))
    error('TWRNFC:orbit:InvalidCOE', 'All COE fields must be real numeric vectors.');
end

a0 = a0(:);
e0 = e0(:);
i0 = i0(:);
RAAN0 = RAAN0(:);
argp0 = argp0(:);
M0 = M0(:);

N = numel(a0);
if N < 1 || numel(e0) ~= N || numel(i0) ~= N || numel(RAAN0) ~= N || ...
        numel(argp0) ~= N || numel(M0) ~= N
    error('TWRNFC:orbit:InvalidCOE', 'All COE fields must have identical lengths.');
end

if any(~isfinite(a0)) || any(~isfinite(e0)) || any(~isfinite(i0)) || ...
        any(~isfinite(RAAN0)) || any(~isfinite(argp0)) || any(~isfinite(M0))
    error('TWRNFC:orbit:InvalidCOE', 'COE fields must be finite (no NaN/Inf).');
end

if any(a0 <= R_EARTH)
    error('TWRNFC:orbit:InvalidElement', 'Semi-major axis must be greater than R_Earth.');
end

if any(e0 < 0) || any(e0 >= 1)
    error('TWRNFC:orbit:InvalidElement', 'Eccentricity must satisfy 0 <= e < 1.');
end

if any(i0 < 0) || any(i0 > pi)
    error('TWRNFC:orbit:InvalidElement', 'Inclination must satisfy 0 <= i <= pi.');
end

if any(~isfinite(t_arr))
    error('TWRNFC:orbit:InvalidTime', 't_arr must be finite (no NaN/Inf).');
end

Nt = numel(t_arr);
t_row = t_arr(:).';

if opts.include_J2
    dO = orbit.J2_node_rate(a0, e0, i0);
    dW = orbit.J2_argp_rate(a0, e0, i0);
    dM_J2 = orbit.J2_mean_motion_correction(a0, e0, i0);
else
    dO = zeros(N, 1);
    dW = zeros(N, 1);
    dM_J2 = zeros(N, 1);
end

n = sqrt(MU_EARTH ./ a0.^3);

coe_t = struct();
coe_t.a = repmat(a0, 1, Nt);
coe_t.e = repmat(e0, 1, Nt);
coe_t.i = repmat(i0, 1, Nt);
coe_t.RAAN = mod(RAAN0 + dO * t_row, 2 * pi);
coe_t.argp = mod(argp0 + dW * t_row, 2 * pi);
coe_t.M = mod(M0 + (n + dM_J2) * t_row, 2 * pi);

end
