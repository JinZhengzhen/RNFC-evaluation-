function R_eci2ecef = eci2ecef_matrix(t_utc, opts)
%ECI2ECEF_MATRIX  Rotation matrix from ECI (J2000) to ECEF at UTC time(s).
%
%   Detailed description in ARCHITECTURE.md §2.1 (M1). Simplified IAU-76/FK5.
%   Simplifications:
%     - Leap seconds hard-coded to 37 (valid for 2017+)
%     - Nutation truncated to 4 terms (~1 arcsec)
%     - Polar motion off by default
%     - dUT1 default 0
%     - Equation of Equinoxes one-term
%
%   INPUTS
%     t_utc  UTC datetime array (TimeZone='UTC').
%     opts   Options: include_polar_motion, xp_arcsec, yp_arcsec, dUT1_sec.
%
%   OUTPUTS
%     R_eci2ecef  3×3×N rotation matrices.
%
%   See also: orbit.ecef2geodetic, orbit.topocentric.
%
%   References:
%     [1] Vallado, Fundamentals of Astrodynamics and Applications, 4th ed., 2013. §3.7.
%     [2] Lieske et al., A&A 58, 1977.
%     [3] IERS Conventions (1996), Chapter 5.
%
% See ARCHITECTURE.md §2.1

arguments
    t_utc (:,1) {mustBeUTC}
    opts.include_polar_motion (1,1) logical = false
    opts.xp_arcsec (1,1) double {mustBeInRange(opts.xp_arcsec,-1,1)} = 0
    opts.yp_arcsec (1,1) double {mustBeInRange(opts.yp_arcsec,-1,1)} = 0
    opts.dUT1_sec (1,1) double {mustBeInRange(opts.dUT1_sec,-1,1)} = 0
end

ARCSEC2RAD = pi / (180 * 3600);
J2000_JD = 2451545.0;
JC_DAYS = 36525;
LEAP_SEC = 37;
DTT_TAI = 32.184;

if any(ismissing(t_utc))
    error('TWRNFC:orbit:InvalidTime', 't_utc contains NaT.');
end

yrs = year(t_utc);
if any(yrs < 1900 | yrs > 2100)
    warning('TWRNFC:orbit:TimeRange', 't_utc outside 1900-2100 may reduce accuracy.');
end

JD_UTC = juliandate(t_utc);
JD_UT1 = JD_UTC + opts.dUT1_sec / 86400;
JD_TT = JD_UTC + (LEAP_SEC + DTT_TAI) / 86400;
T_UT1 = (JD_UT1 - J2000_JD) / JC_DAYS;
T_TT = (JD_TT - J2000_JD) / JC_DAYS;

% IAU 1976 precession (Vallado Eq. 3-87, Table 3-7)
zeta_arcsec = 2306.2181 .* T_TT + 0.30188 .* T_TT.^2 + 0.017998 .* T_TT.^3;
theta_arcsec = 2004.3109 .* T_TT - 0.42665 .* T_TT.^2 - 0.041833 .* T_TT.^3;
z_arcsec = 2306.2181 .* T_TT + 1.09468 .* T_TT.^2 + 0.018203 .* T_TT.^3;

zeta = zeta_arcsec .* ARCSEC2RAD;
theta = theta_arcsec .* ARCSEC2RAD;
z = z_arcsec .* ARCSEC2RAD;

% IAU 1980 nutation (Vallado Table 3-6, first 4 terms)
eps_mean_arcsec = 84381.448 - 46.8150 .* T_TT - 0.00059 .* T_TT.^2 + 0.001813 .* T_TT.^3;
eps_mean = eps_mean_arcsec .* ARCSEC2RAD;

M_moon = 134.96340251 + (1717915923.2178 .* T_TT + 31.8792 .* T_TT.^2 + ...
    0.051635 .* T_TT.^3 - 0.00024470 .* T_TT.^4) ./ 3600;
M_sun = 357.52910918 + (129596581.0481 .* T_TT - 0.5532 .* T_TT.^2 + ...
    0.000136 .* T_TT.^3 - 0.00001149 .* T_TT.^4) ./ 3600;
u_moon = 93.27209062 + (1739527262.8478 .* T_TT - 12.7512 .* T_TT.^2 - ...
    0.001037 .* T_TT.^3 + 0.00000417 .* T_TT.^4) ./ 3600;
D_sun = 297.85019547 + (1602961601.2090 .* T_TT - 6.3706 .* T_TT.^2 + ...
    0.006593 .* T_TT.^3 - 0.00003169 .* T_TT.^4) ./ 3600;
Omega_moon = 125.04455501 + (-6962890.5431 .* T_TT + 7.4722 .* T_TT.^2 + ...
    0.007702 .* T_TT.^3 - 0.00005939 .* T_TT.^4) ./ 3600;

M_moon = mod(M_moon, 360) .* pi / 180;
M_sun = mod(M_sun, 360) .* pi / 180;
u_moon = mod(u_moon, 360) .* pi / 180;
D_sun = mod(D_sun, 360) .* pi / 180;
Omega_moon = mod(Omega_moon, 360) .* pi / 180;

% Nutation series coefficients (Vallado Table 3-6, first 4 terms)
k = [0 0 0 0 1;
     0 0 2 -2 2;
     0 0 2 0 2;
     0 0 0 0 2];
Ai_psi = [-171996; -13187; -2274; 2062];
Bi_psi = [-174.2; -1.6; -0.2; 0.2];
Ci_eps = [92025; 5736; 977; -895];
Di_eps = [8.9; -3.1; -0.5; 0.5];

angles = [M_moon.'; M_sun.'; u_moon.'; D_sun.'; Omega_moon.'];
a_arg = k * angles;

T_row = T_TT.';
dpsi = sum((Ai_psi + Bi_psi .* T_row) .* sin(a_arg), 1);
deps = sum((Ci_eps + Di_eps .* T_row) .* cos(a_arg), 1);
dpsi = dpsi .* 0.0001 .* ARCSEC2RAD;
deps = deps .* 0.0001 .* ARCSEC2RAD;

eps_true = eps_mean + deps.';

% GMST 1982 + GAST (Vallado Eq. 3-45)
GMST_sec = 67310.54841 + (876600 * 3600 + 8640184.812866) .* T_UT1 + ...
    0.093104 .* T_UT1.^2 - 6.2e-6 .* T_UT1.^3;
GMST_rad = mod(GMST_sec .* pi / 43200, 2 * pi);
EE = dpsi.' .* cos(eps_mean);
GAST = mod(GMST_rad + EE, 2 * pi);

if opts.include_polar_motion
    xp = opts.xp_arcsec * ARCSEC2RAD;
    yp = opts.yp_arcsec * ARCSEC2RAD;
    W = rot1(yp) * rot2(xp);
else
    W = eye(3);
end

N = numel(t_utc);
R_eci2ecef = zeros(3, 3, N);

% LOOP-JUSTIFIED: 3x3 matrix products are clearer than pagemtimes for this pipeline.
for k_idx = 1:N
    P = rot3(-z(k_idx)) * rot2(theta(k_idx)) * rot3(-zeta(k_idx));
    Nmat = rot1(-eps_true(k_idx)) * rot3(-dpsi(k_idx)) * rot1(eps_mean(k_idx));
    R3 = rot3(GAST(k_idx));
    R_eci2ecef(:, :, k_idx) = W * R3 * Nmat * P;
end

end

function mustBeUTC(x)
if ~isa(x, 'datetime')
    error('TWRNFC:orbit:InvalidTime', 't_utc must be datetime in UTC.');
end
if any(ismissing(x)) || isempty(x.TimeZone) || ~strcmp(x.TimeZone, 'UTC')
    error('TWRNFC:orbit:InvalidTime', 't_utc must be UTC datetime with TimeZone set.');
end
end

function R = rot1(theta)
c = cos(theta);
s = sin(theta);
R = [1 0 0; 0 c s; 0 -s c];
end

function R = rot2(theta)
c = cos(theta);
s = sin(theta);
R = [c 0 -s; 0 1 0; s 0 c];
end

function R = rot3(theta)
c = cos(theta);
s = sin(theta);
R = [c s 0; -s c 0; 0 0 1];
end

function mustBeInRange(x, lower, upper)
if any(~isfinite(x)) || any(x < lower) || any(x > upper)
    error('TWRNFC:orbit:InvalidTime', 'EOP inputs must be within physical ranges.');
end
end
