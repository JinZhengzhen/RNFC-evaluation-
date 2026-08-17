function llh = ecef2geodetic(r_ecef)
%ECEF2GEODETIC  Geodetic latitude, longitude, height from ECEF position.
%
%   Detailed description in ARCHITECTURE.md §2.1 (M1). SI units; angles in rad.
%
%   INPUTS
%     r_ecef  Position in ECEF (m), 3×N.
%
%   OUTPUTS
%     llh     Geodetic coordinates: latitude (rad), longitude (rad), height (m), 3×N.
%
%   See also: orbit.topocentric.
%
%   References:
%     [1] Bowring, Survey Review, 28(218), 1985.
%     [2] Vallado, Fundamentals of Astrodynamics and Applications, 4th ed., 2013. §3.4.
%
% See ARCHITECTURE.md §2.1

arguments
    r_ecef (3,:) double
end

if any(~isfinite(r_ecef(:)))
    error('TWRNFC:orbit:InvalidState', 'r_ecef must be finite (no NaN/Inf).');
end

r_norm = sqrt(sum(r_ecef.^2, 1));
if any(r_norm < 1)
    error('TWRNFC:orbit:InvalidState', 'ECEF position too close to origin.');
end
if any(r_norm > 1e9)
    error('TWRNFC:orbit:InvalidState', 'ECEF position exceeds valid range.');
end

% WGS84 constants
A_WGS84 = 6378137.0; % m
F_WGS84 = 1 / 298.257223563;
B_WGS84 = A_WGS84 * (1 - F_WGS84);
E_SQ = F_WGS84 * (2 - F_WGS84);
EP_SQ = E_SQ / (1 - E_SQ);

x = r_ecef(1, :);
y = r_ecef(2, :);
z = r_ecef(3, :);

p = sqrt(x.^2 + y.^2);
lon = atan2(y, x);

lat = zeros(1, numel(p));
alt = zeros(1, numel(p));

mask_pole = p < 1e-3;
mask_reg = ~mask_pole;

if any(mask_reg)
    theta = atan2(z(mask_reg) * A_WGS84, p(mask_reg) * B_WGS84);
    lat(mask_reg) = atan2( ...
        z(mask_reg) + EP_SQ * B_WGS84 * sin(theta).^3, ...
        p(mask_reg) - E_SQ * A_WGS84 * cos(theta).^3);

    N_lat = A_WGS84 ./ sqrt(1 - E_SQ .* sin(lat(mask_reg)).^2);
    cos_lat = cos(lat(mask_reg));
    mask_high = abs(cos_lat) < 1e-10;
    alt(mask_reg) = p(mask_reg) ./ cos_lat - N_lat;
    if any(mask_high)
        idx = find(mask_reg);
        idx_high = idx(mask_high);
        alt(idx_high) = z(idx_high) ./ sin(lat(idx_high)) - N_lat(mask_high) .* (1 - E_SQ);
    end
end

if any(mask_pole)
    lon(mask_pole) = 0;
    lat(mask_pole) = sign(z(mask_pole)) * pi / 2;
    alt(mask_pole) = abs(z(mask_pole)) - B_WGS84;
end

llh = [lat; lon; alt];

end
