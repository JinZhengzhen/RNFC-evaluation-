function [r_ecef, v_ecef] = bds_broadcast_position(eph, t_utc)
%BDS_BROADCAST_POSITION  BDS ICD broadcast ephemeris → ECEF position (vectorized).
%
%   [r_ecef, v_ecef] = bds_broadcast_position(eph, t_utc)
%
%   eph   — single broadcast record (from load_gnss_almanac) with full ICD fields.
%   t_utc — Nt×1 UTC datetime column (or scalar).
%
%   r_ecef — 3×Nt ECEF position [m]. v_ecef — empty (velocity not implemented).
%
%   Reference: BDS-SIS-ICD-B3I §5.2.4.10 (equivalent to IS-GPS-200 §20.3.3.4.3).

arguments
    eph (1,1) struct
    t_utc (:,1) datetime
end

local_validate_eph(eph);
t_utc = local_ensure_utc_column(t_utc);
Nt = numel(t_utc);

mu = 3.986004418e14;
Omega_e = 7.2921150e-5;

sqrtA = eph.sqrtA;
a = sqrtA^2;
e = eph.e;
i0 = eph.i;
M0 = eph.M0;
omega = eph.omega;
Omega0 = eph.Omega0;
OmegaDot = eph.OmegaDot;
toe = eph.toa;
Delta_n = local_field_or_zero(eph, 'Delta_n');
i_dot = local_field_or_zero(eph, 'i_dot');
Cuc = local_field_or_zero(eph, 'Cuc');
Cus = local_field_or_zero(eph, 'Cus');
Crc = local_field_or_zero(eph, 'Crc');
Crs = local_field_or_zero(eph, 'Crs');
Cic = local_field_or_zero(eph, 'Cic');
Cis = local_field_or_zero(eph, 'Cis');

toe_dt = local_toe_datetime(eph);
tk = seconds(t_utc - toe_dt);
tk = local_wrap_week_seconds(tk);
tk = tk(:).'; % 1×Nt row for consistent vectorized ECEF output (3×Nt)

n0 = sqrt(mu / a^3);
n = n0 + Delta_n;

Mk = M0 + n .* tk;

Ek = Mk;
for iter = 1:20
    Ek_new = Mk + e .* sin(Ek);
    if max(abs(Ek_new(:) - Ek(:))) < 1e-15
        Ek = Ek_new;
        break
    end
    Ek = Ek_new;
end

sinEk = sin(Ek);
cosEk = cos(Ek);
den = 1 - e .* cosEk;
sin_vk = sqrt(1 - e^2) .* sinEk ./ den;
cos_vk = (cosEk - e) ./ den;
vk = atan2(sin_vk, cos_vk);

phi_k = vk + omega;
two_phi = 2 * phi_k;
delta_u = Cuc .* cos(two_phi) + Cus .* sin(two_phi);
delta_r = Crc .* cos(two_phi) + Crs .* sin(two_phi);
delta_i = Cic .* cos(two_phi) + Cis .* sin(two_phi);

u_k = phi_k + delta_u;
r_k = a .* (1 - e .* cosEk) + delta_r;
i_k = i0 + i_dot .* tk + delta_i;

x_prime = r_k .* cos(u_k);
y_prime = r_k .* sin(u_k);

orbit_type = local_orbit_type(eph);

if orbit_type == "GEO"
    Omega_k = Omega0 + OmegaDot .* tk - Omega_e .* toe;
    Xgk = x_prime .* cos(Omega_k) - y_prime .* cos(i_k) .* sin(Omega_k);
    Ygk = x_prime .* sin(Omega_k) + y_prime .* cos(i_k) .* cos(Omega_k);
    Zgk = y_prime .* sin(i_k);

    phi_geo = deg2rad(-5);
    c5 = cos(phi_geo);
    s5 = sin(phi_geo);
    Rx = [1, 0, 0; 0, c5, s5; 0, -s5, c5];

    stack3 = Rx * [Xgk; Ygk; Zgk];
    cE = cos(Omega_e .* tk);
    sE = sin(Omega_e .* tk);
    X = cE .* stack3(1, :) + sE .* stack3(2, :);
    Y = -sE .* stack3(1, :) + cE .* stack3(2, :);
    Z = stack3(3, :);
else
  % MEO / IGSO
    Omega_k = Omega0 + (OmegaDot - Omega_e) .* tk - Omega_e .* toe;
    X = x_prime .* cos(Omega_k) - y_prime .* cos(i_k) .* sin(Omega_k);
    Y = x_prime .* sin(Omega_k) + y_prime .* cos(i_k) .* cos(Omega_k);
    Z = y_prime .* sin(i_k);
end

r_ecef = [X; Y; Z];
if any(~isfinite(r_ecef), 'all')
    error('TWRNFC:navperf:BdsBroadcastInvalid', ...
        'Non-finite ECEF from PRN %.0f at requested times.', eph.prn);
end

v_ecef = [];

end

%% --- Helpers ---

function local_validate_eph(eph)

req = {'sqrtA', 'e', 'i', 'M0', 'omega', 'Omega0', 'OmegaDot', 'toa', 'gps_week'};
for k = 1:numel(req)
    if ~isfield(eph, req{k}) || ~isfinite(eph.(req{k}))
        error('TWRNFC:navperf:InvalidInput', 'eph missing or invalid field %s.', req{k});
    end
end
if ~isfield(eph, 'sys') || upper(string(eph.sys)) ~= "BDS"
    error('TWRNFC:navperf:InvalidInput', 'bds_broadcast_position requires BDS ephemeris.');
end
end

function t = local_ensure_utc_column(t_utc)

if isempty(t_utc.TimeZone)
    t_utc.TimeZone = 'UTC';
elseif ~strcmpi(string(t_utc.TimeZone), "UTC")
    error('TWRNFC:navperf:InvalidTime', 't_utc must be UTC.');
end
t = t_utc(:);
end

function toe_dt = local_toe_datetime(eph)

if isfield(eph, 'epoch_utc') && isfinite(eph.epoch_utc)
    toe_dt = eph.epoch_utc;
    if isempty(toe_dt.TimeZone)
        toe_dt.TimeZone = 'UTC';
    end
    return
end
toe_dt = bds_week_seconds_to_utc_local(eph.gps_week, eph.toa);
end

function tk = local_wrap_week_seconds(tk)

halfWeek = 302400;
fullWeek = 604800;
tk = tk - fullWeek * floor((tk + halfWeek) / fullWeek);
end

function ot = local_orbit_type(eph)

if isfield(eph, 'orbit_type') && strlength(string(eph.orbit_type)) > 0
    ot = upper(string(eph.orbit_type));
    if ot == "MEO" || ot == "IGSO" || ot == "GEO"
        return
    end
end
types = navperf.classify_bds_orbits(eph);
ot = upper(string(types));
end

function x = local_field_or_zero(eph, name)

if isfield(eph, name) && isfinite(eph.(name))
    x = eph.(name);
else
    x = 0;
end
end

function t = bds_week_seconds_to_utc_local(week, toa_sec)

bds0 = datetime(2006, 1, 1, 0, 0, 0, 'TimeZone', 'UTC');
t = bds0 + caldays(double(week) * 7) + seconds(double(toa_sec));
end
