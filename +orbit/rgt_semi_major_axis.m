function a = rgt_semi_major_axis(Np, Nd, i_inc, opts)
%RGT_SEMI_MAJOR_AXIS  Semi-major axis for repeating-ground-track (RGT) condition.
%
%   Detailed description in ARCHITECTURE.md §2.1 (M1). Solves the RGT closure
%   equation using J2 secular rates when enabled.
%
%   INPUTS
%     Np     Integer orbit revolutions per repeat period (—).
%     Nd     Integer nodal days per repeat period (—).
%     i_inc  Inclination (rad).
%     opts   Name-value options:
%            eccentricity, include_J2, tol_a_m, max_iter, argp_rad.
%
%   OUTPUTS
%     a      Semi-major axis (m).
%
%   See also: orbit.J2_node_rate, orbit.J2_mean_motion_correction, orbit.J2_argp_rate.
%
%   References:
%     [1] Vallado, Fundamentals of Astrodynamics, 4th ed., 2013. §11.7.
%     [2] He et al., IEEE TAES 61(5), 2025. §IV-A (89/6 @ 80°).
%     [3] Mortari et al., J. Astronaut. Sci., 52(1/2), 2004.
%     [4] IERS Conventions (Earth rotation rate).
%
% See ARCHITECTURE.md §2.1

arguments
    Np (1,1) double {mustBeInteger}
    Nd (1,1) double {mustBeInteger}
    i_inc (1,1) double
    opts.eccentricity (1,1) double = 0
    opts.include_J2 (1,1) logical = true
    opts.tol_a_m (1,1) double {mustBePositive} = 1e-3
    opts.max_iter (1,1) double {mustBeInteger, mustBePositive} = 50
    opts.argp_rad (1,1) double = 0
end

MU_EARTH = 3.986004418e14; % m^3/s^2, WGS84
OMEGA_EARTH = 7.2921150e-5; % rad/s, IERS sidereal Earth rotation rate
R_EARTH = 6378137.0; % m, WGS84 equatorial radius

if Np <= 0 || Nd <= 0
    error('TWRNFC:orbit:InvalidRepeatFactor', 'Np and Nd must be positive integers.');
end

if gcd(Np, Nd) ~= 1
    error('TWRNFC:orbit:InvalidRepeatFactor', 'Np and Nd must be coprime.');
end

if ~isfinite(i_inc) || i_inc < 0 || i_inc > pi
    error('TWRNFC:orbit:InvalidElement', 'Inclination must satisfy 0 <= i <= pi.');
end

if ~isfinite(opts.eccentricity) || opts.eccentricity < 0 || opts.eccentricity >= 1
    error('TWRNFC:orbit:InvalidElement', 'Eccentricity must satisfy 0 <= e < 1.');
end

if ~isfinite(opts.argp_rad)
    error('TWRNFC:orbit:InvalidElement', 'Argument of perigee must be finite.');
end

a_kep = (MU_EARTH * Nd^2 / (Np^2 * OMEGA_EARTH^2))^(1/3);

if ~opts.include_J2
    if a_kep < R_EARTH
        error('TWRNFC:orbit:SubterraneanOrbit', ...
            'Computed semi-major axis is below Earth radius.');
    end
    a = a_kep;
    return;
end

a = a_kep;
converged = false;

% LOOP-JUSTIFIED: Newton-Raphson root-finding is inherently sequential.
for k = 1:opts.max_iter
    f_k = residual_rgt(a, Np, Nd, i_inc, opts.eccentricity, OMEGA_EARTH, MU_EARTH);
    h = max(a * 1e-6, 1e-3);
    f_k_p = residual_rgt(a + h, Np, Nd, i_inc, opts.eccentricity, OMEGA_EARTH, MU_EARTH);
    df_da = (f_k_p - f_k) / h;
    if df_da == 0
        break;
    end
    delta_a = -f_k / df_da;
    a_new = a + delta_a;
    if abs(a_new - a) < opts.tol_a_m
        a = a_new;
        converged = true;
        break;
    end
    a = a_new;
end

if ~converged
    error('TWRNFC:orbit:RGTNoConverge', 'Newton solver did not converge.');
end

if a < R_EARTH
    error('TWRNFC:orbit:SubterraneanOrbit', ...
        'Computed semi-major axis is below Earth radius.');
end

end

function f = residual_rgt(a, Np, Nd, i_inc, e, omega_E, mu)
n = sqrt(mu / a^3);
dO = orbit.J2_node_rate(a, e, i_inc);
dM = orbit.J2_mean_motion_correction(a, e, i_inc);
dW = orbit.J2_argp_rate(a, e, i_inc);
f = Np * (omega_E - dO - dW) - Nd * (n + dM);
end
