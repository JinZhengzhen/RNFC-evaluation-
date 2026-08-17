function region = load_region(name)
%LOAD_REGION  Load predefined region boundary (GeoJSON) or lat band for coverage grids.
%
%   INPUTS
%     name  Region key: 'global', 'GBA', 'China_Coastal_Corridor'/'CCEC',
%           or 'lat_band:a_b' with integer degrees
%           -90 ≤ a < b ≤ 90 (He et al. 2025 regional study context; polygon
%           semantics for grid masking per González [8] spherical coverage).
%
%   OUTPUTS
%     region  Struct with .name, .type ('global'|'lat_band'|'polygon'), optional
%             .polygon (N×2 [lon_deg, lat_deg], closed), .lat_range, .meta.
%
%   References:
%     [8] González, Math. Geosci., 42(1), 2010 (spherical regions / area weights).
%
% See ARCHITECTURE.md §2.3

arguments
    name (1,1) string
end

key = lower(strtrim(name));

if key == "global"
    region = struct( ...
        'name', "global", ...
        'type', "global", ...
        'meta', struct('description', "Full sphere latitude extent; no polygon clip." ));
    region.lat_range = [-90, 90];
    return
end

tok = regexp(char(name), '^lat_band:(-?\d+)_(-?\d+)$', 'tokens', 'once');
if ~isempty(tok)
    a = str2double(tok{1});
    b = str2double(tok{2});
    if ~(isfinite(a) && isfinite(b)) || a ~= floor(a) || b ~= floor(b)
        error('TWRNFC:coverage:InvalidRegionFormat', ...
            'lat_band keys require integer degree bounds.');
    end
    if a < -90 || b > 90 || a >= b
        error('TWRNFC:coverage:InvalidRegionFormat', ...
            'lat_band requires -90 ≤ a < b ≤ 90 with integer a, b.');
    end
    region = struct( ...
        'name', name, ...
        'type', "lat_band", ...
        'lat_range', [a, b], ...
        'meta', struct('description', "Latitude band mask (degrees)."));
    return
end

if key == "gba"
    root = fileparts(fileparts(mfilename('fullpath')));
    geoPath = fullfile(root, 'data', 'region_shapes', 'gba.geojson');
    if ~isfile(geoPath)
        error('TWRNFC:coverage:UnknownRegion', 'Missing GeoJSON file: %s', geoPath);
    end
    raw = jsondecode(fileread(geoPath));
    poly = extract_polygon_lonlat(raw);
    region = struct( ...
        'name', "GBA", ...
        'type', "polygon", ...
        'polygon', poly, ...
        'meta', struct( ...
            'geojson', geoPath, ...
            'source', "placeholder centroids; replace with GADM (e.g. gadm.org)."));
    return
end

if key == "china_coastal_corridor" || key == "ccec"
    poly = china_coastal_corridor_polygon();
    region = struct( ...
        'name', "China_Coastal_Corridor", ...
        'type', "polygon", ...
        'polygon', poly, ...
        'meta', struct( ...
            'alias', "CCEC", ...
            'description', "Approximate China east-coast economic corridor polygon for RNFC strip-service studies.", ...
            'anchor_cities', "Dalian; Tianjin; Qingdao; Shanghai; Ningbo; Fuzhou; Xiamen; Shenzhen; Guangzhou; Hong Kong", ...
            'method', "Hand-curated coastal corridor envelope; replace with GIS buffered coastline/city-chain polygon for final cartography.", ...
            'inland_buffer_km', 225, ...
            'offshore_buffer_km', 125));
    return
end

error('TWRNFC:coverage:UnknownRegion', 'Unknown region name: %s', name);

end

function poly = china_coastal_corridor_polygon()
%CHINA_COASTAL_CORRIDOR_POLYGON  Coarse corridor around China's east coast.
%
% The polygon is intentionally an auditable v1 envelope rather than an
% optimized region: it represents a strip around the Bohai Rim, Shandong
% Peninsula, Yangtze River Delta, Taiwan Strait west coast, and Pearl River
% Delta. Coordinates are [lon_deg, lat_deg], closed.

poly = [ ...
    108.5, 20.8; ...
    111.5, 20.7; ...
    115.0, 21.3; ...
    118.5, 22.5; ...
    121.2, 25.0; ...
    123.0, 28.5; ...
    124.8, 32.5; ...
    124.8, 36.8; ...
    122.6, 40.8; ...
    118.0, 40.8; ...
    116.0, 39.0; ...
    118.0, 36.2; ...
    119.6, 33.0; ...
    118.8, 30.0; ...
    117.0, 27.0; ...
    114.0, 24.2; ...
    111.0, 23.0; ...
    108.5, 22.2; ...
    108.5, 20.8];

end

function poly = extract_polygon_lonlat(raw)
%EXTRACT_POLYGON_LONLAT  First exterior ring as N×2 [lon, lat] double, closed.

if ~isstruct(raw) || ~isfield(raw, 'features') || isempty(raw.features)
    error('TWRNFC:coverage:InvalidRegionFormat', 'GeoJSON has no features.');
end

geom = raw.features(1).geometry;
if ~isstruct(geom) || ~isfield(geom, 'coordinates') || isempty(geom.coordinates)
    error('TWRNFC:coverage:InvalidRegionFormat', 'GeoJSON feature has no coordinates.');
end

coord = geom.coordinates;
ring = first_linear_ring(coord);
poly = ring_to_closed_Nx2(ring);

if size(poly, 2) ~= 2
    error('TWRNFC:coverage:InvalidRegionFormat', 'Polygon coordinates must be N×2 lon/lat.');
end
if size(poly, 1) < 4
    error('TWRNFC:coverage:InvalidRegionFormat', 'Polygon must have at least 4 rows (closed triangle minimum).');
end
if any(~isfinite(poly), 'all')
    error('TWRNFC:coverage:InvalidRegionFormat', 'Non-finite vertex in polygon.');
end

end

function ring = first_linear_ring(coord)
%FIRST_LINEAR_RING  Unwrap GeoJSON Polygon / MultiPolygon first ring.

if isnumeric(coord)
    sz = size(coord);
    if numel(sz) == 2 && sz(2) == 2 && sz(1) >= 3
        ring = coord;
        return
    end
    if numel(sz) == 3 && sz(2) >= 3 && sz(3) == 2
        ring = squeeze(coord(1, :, :));
        return
    end
end

if iscell(coord)
    first = coord{1};
    if isnumeric(first) && size(first, 2) == 2
        ring = first;
        return
    end
    if iscell(first)
        ring = first_linear_ring(first);
        return
    end
end

error('TWRNFC:coverage:InvalidRegionFormat', 'Unsupported GeoJSON coordinates layout.');
end

function poly = ring_to_closed_Nx2(ring)
%RING_TO_CLOSED_NX2  Ensure double N×2 and explicit closure (row 1 = row N).

ring = double(ring);
if size(ring, 2) ~= 2
    error('TWRNFC:coverage:InvalidRegionFormat', 'Linear ring must be N×2.');
end

if abs(ring(1, 1) - ring(end, 1)) > 1e-12 || abs(ring(1, 2) - ring(end, 2)) > 1e-12
    ring = [ring; ring(1, :)];
end

poly = ring;

end
