function grid = make_grid(region, dlat, dlon, mode)
%MAKE_GRID  Build evaluation grid over a geographic region (ARCHITECTURE.md §2.3).
%
%   Spacing follows a latitude–longitude lattice [8] or a Fibonacci sphere lattice [8];
%   area weights use R² cos φ · Δφ · Δλ (latlon) or uniform partitioning of sphere /
%   region area (fibonacci).
%
%   INPUTS
%     region  Struct from coverage.load_region (.type, .lat_range, and/or .polygon in deg).
%     dlat    Latitude spacing (deg), > 0.
%     dlon    Longitude spacing (deg), > 0; ignored for mode 'fibonacci' except in N estimate.
%     mode    'latlon' | 'fibonacci' (case-insensitive).
%
%   OUTPUTS
%     grid  Struct: .lat, .lon (rad), .alt (m), .weights (m²), .name (string).
%
%   See also: coverage.load_region, coverage.compute_access.
%
%   References:
%     [8] González, Math. Geosci., 42(1), 2010 (Fibonacci / quasi-uniform spherical point sets).
%
% See ARCHITECTURE.md §2.3

arguments
    region (1,1) struct
    dlat (1,1) double {mustBePositive}
    dlon (1,1) double {mustBePositive}
    mode (1,1) string
end

R_E = 6378137.0; % m, WGS-84 equatorial radius; Vallado / project orbit convention

if ~isfield(region, 'type') || strlength(strtrim(string(region.type))) == 0
    error('TWRNFC:coverage:InvalidInput', 'region must have non-empty .type.');
end

rtype = lower(strtrim(string(region.type)));
m = lower(strtrim(mode));

if m == "latlon"
    grid = make_grid_latlon(region, rtype, dlat, dlon, R_E);
elseif m == "fibonacci"
    grid = make_grid_fibonacci(region, rtype, dlat, dlon, R_E);
else
    error('TWRNFC:coverage:InvalidInput', ...
        'mode must be ''latlon'' or ''fibonacci'' (got ''%s'').', mode);
end

end

function grid = make_grid_latlon(region, rtype, dlat_deg, dlon_deg, R_E)

dlat_rad = deg2rad(dlat_deg);
dlon_rad = deg2rad(dlon_deg);

switch rtype
    case "global"
        lat_deg = (-90:dlat_deg:90).';
        lon_deg = lon_samples_deg(dlon_deg);
    case "lat_band"
        if ~isfield(region, 'lat_range') || numel(region.lat_range) ~= 2
            error('TWRNFC:coverage:InvalidInput', 'lat_band region requires .lat_range [a b] in degrees.');
        end
        a = double(region.lat_range(1));
        b = double(region.lat_range(2));
        lat_deg = (a:dlat_deg:b).';
        lon_deg = lon_samples_deg(dlon_deg);
    case "polygon"
        if ~isfield(region, 'polygon') || size(region.polygon, 2) ~= 2
            error('TWRNFC:coverage:InvalidInput', 'polygon region requires N×2 .polygon [lon_deg, lat_deg].');
        end
        poly = double(region.polygon);
        lat_deg = (min(poly(:, 2)):dlat_deg:max(poly(:, 2))).';
        lon_deg = (min(poly(:, 1)):dlon_deg:max(poly(:, 1))).';
    otherwise
        error('TWRNFC:coverage:InvalidInput', 'Unknown region.type ''%s''.', rtype);
end

[LON, LAT] = meshgrid(lon_deg, lat_deg);
lon_flat = LON(:);
lat_flat = LAT(:);

if rtype == "polygon"
    poly = double(region.polygon);
    mask = inpolygon(lon_flat, lat_flat, poly(:, 1), poly(:, 2));
else
    mask = true(size(lon_flat));
end

lat_rad = deg2rad(lat_flat(mask));
lon_rad = deg2rad(lon_flat(mask));
N = numel(lat_rad);
w = (R_E.^2) .* cos(lat_rad) .* dlat_rad .* dlon_rad;

grid = pack_grid(region, lat_rad, lon_rad, w, R_E);

if N == 0
    warning('TWRNFC:coverage:EmptyGrid', 'make_grid produced zero points (check region and spacing).');
end

end

function grid = make_grid_fibonacci(region, rtype, dlat_deg, dlon_deg, R_E)

dlat_rad = deg2rad(dlat_deg);
dlon_rad = deg2rad(dlon_deg);
A = region_spherical_area_m2(region, rtype, R_E);
N = max(4, round(A / (R_E^2 * dlat_rad * dlon_rad))); % cell count ~ region_area / cell_solid_angle×R² [8]

gr = (1 + sqrt(5)) / 2;
k = (0:N - 1).';
u = acos(1 - 2 .* k ./ N); % polar angle from +z (colatitude), González-type lattice [8]
lat_rad = (pi / 2) - u;
lon_rad = mod(2 * pi .* k .* gr, 2 * pi);

lon_deg = rad2deg(lon_rad);
lat_deg = rad2deg(lat_rad);

switch rtype
    case "global"
        mask = true(N, 1);
    case "lat_band"
        if ~isfield(region, 'lat_range') || numel(region.lat_range) ~= 2
            error('TWRNFC:coverage:InvalidInput', 'lat_band region requires .lat_range [a b] in degrees.');
        end
        lo = double(region.lat_range(1));
        hi = double(region.lat_range(2));
        mask = lat_deg >= lo & lat_deg <= hi;
    case "polygon"
        if ~isfield(region, 'polygon') || size(region.polygon, 2) ~= 2
            error('TWRNFC:coverage:InvalidInput', 'polygon region requires N×2 .polygon [lon_deg, lat_deg].');
        end
        poly = region.polygon;
        lon_wrapped = mod(lon_deg, 360);
        mask = inpolygon(lon_wrapped, lat_deg, double(poly(:, 1)), double(poly(:, 2)));
    otherwise
        error('TWRNFC:coverage:InvalidInput', 'Unknown region.type ''%s''.', rtype);
end

lat_rad = lat_rad(mask);
lon_rad = lon_rad(mask);
Nk = numel(lat_rad);
if Nk == 0
    warning('TWRNFC:coverage:EmptyGrid', 'Fibonacci grid: no samples inside region (increase N or check region).');
end

w0 = (4 * pi * R_E^2) / N;
w = w0 * ones(Nk, 1);
s = sum(w, 1);
if s > 0
    w = w .* (A / s); % renorm so sum(weights) = spherical area of region (filtered sampler)
end

grid = pack_grid(region, lat_rad, lon_rad, w, R_E);

end

function grid = pack_grid(region, lat_rad, lon_rad, weights, R_E)

arguments
    region (1,1) struct
    lat_rad (:,1) double
    lon_rad (:,1) double
    weights (:,1) double
    R_E (1,1) double
end

N = numel(lat_rad);
alt = zeros(N, 1);
if isfield(region, 'name')
    gname = string(region.name);
else
    gname = "grid";
end

grid = struct( ...
    'lat', lat_rad, ...
    'lon', lon_rad, ...
    'alt', alt, ...
    'weights', weights, ...
    'name', gname);

end

function lon_deg = lon_samples_deg(dlon_deg)
%LON_SAMPLES_DEG  Unique longitudes on [0, 360), step dlon, excluding duplicate 360.

ratio = 360 / dlon_deg;
if ~isfinite(ratio) || abs(ratio - round(ratio)) > 1e-9
    error('TWRNFC:coverage:InvalidInput', ...
        'dlon must divide 360° evenly for full-longitude sampling (got dlon=%g).', dlon_deg);
end
n = round(ratio);
lon_deg = linspace(0, 360 - 360 / n, n).';

end

function A = region_spherical_area_m2(region, rtype, R_E)

switch rtype
    case "global"
        A = 4 * pi * R_E^2;
    case "lat_band"
        phi1 = deg2rad(double(region.lat_range(1)));
        phi2 = deg2rad(double(region.lat_range(2)));
        A = 2 * pi * R_E^2 * (sin(phi2) - sin(phi1)); % ∫∫ R² cosφ dφ dλ, φ = latitude [8]
    case "polygon"
        poly = double(region.polygon);
        lat1 = deg2rad(poly(:, 2));
        lon1 = deg2rad(poly(:, 1));
        A = spherical_polygon_area_m2(lon1, lat1, R_E);
    otherwise
        error('TWRNFC:coverage:InvalidInput', 'Unknown region.type ''%s''.', rtype);
end

end

function A = spherical_polygon_area_m2(lon_rad, lat_rad, R_E)
%SPHERICAL_POLYGON_AREA_M2  Area via fan of spherical triangles; O(n) vertices.
%
%   LOOP-JUSTIFIED: region boundary has O(1) vertices (≤ data/region_shapes files), not grid-sized.

if numel(lon_rad) < 3
    error('TWRNFC:coverage:InvalidInput', 'Polygon must have at least 3 vertices.');
end

if abs(lon_rad(1) - lon_rad(end)) > 1e-12 || abs(lat_rad(1) - lat_rad(end)) > 1e-12
    lon_rad = [lon_rad; lon_rad(1)];
    lat_rad = [lat_rad; lat_rad(1)];
end

n = numel(lon_rad) - 1;
if n < 3
    error('TWRNFC:coverage:InvalidInput', 'Closed polygon requires ≥ 3 distinct vertices.');
end

V = [cos(lat_rad) .* cos(lon_rad), cos(lat_rad) .* sin(lon_rad), sin(lat_rad)].'; % 3×(n+1)

E = 0;
for i = 2:n - 1
    a = V(:, 1);
    b = V(:, i);
    c = V(:, i + 1);
    E = E + oriented_spherical_triangle_excess(a, b, c); % [8] spherical polygon via triangle fan
end

A = max(0, R_E^2 * abs(E));

end

function E = oriented_spherical_triangle_excess(a, b, c)
%ORIENTED_SPHERICAL_TRIANGLE_EXCESS  Signed spherical excess for unit vectors a,b,c (column 3×1).

% Eq. relating area to 4-part scalar / scalar triple product; see Van Oosterom & Strackee, IEEE CG&A 1983.
T = det([a, b, c]);
E = 2 * atan2(T, 1 + a.' * b + b.' * c + c.' * a);

end
