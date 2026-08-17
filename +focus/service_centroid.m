function centroid = service_centroid(grid, weights, t_arr)
%SERVICE_CENTROID  Weighted service centroid over a geographic grid.

arguments
    grid (1,1) struct
    weights
    t_arr (:,1) datetime
end

W = local_weight_matrix(weights, numel(grid.lat), numel(t_arr));
lat = double(grid.lat(:));
lon = double(grid.lon(:));
ux = cos(lat) .* cos(lon);
uy = cos(lat) .* sin(lon);
uz = sin(lat);

Nt = numel(t_arr);
centroid_lon_deg = nan(Nt, 1);
centroid_lat_deg = nan(Nt, 1);
weight_sum = nan(Nt, 1);
valid = false(Nt, 1);

for it = 1:Nt
    w = double(W(:, it));
    w(~isfinite(w) | w <= 0) = 0;
    sw = sum(w);
    weight_sum(it) = sw;
    if sw <= 0
        continue
    end
    x = sum(w .* ux) / sw;
    y = sum(w .* uy) / sw;
    z = sum(w .* uz) / sw;
    n = sqrt(x^2 + y^2 + z^2);
    if n <= 0 || ~isfinite(n)
        continue
    end
    x = x / n; y = y / n; z = z / n;
    centroid_lon_deg(it) = local_wrap_lon(rad2deg(atan2(y, x)));
    centroid_lat_deg(it) = rad2deg(asin(max(-1, min(1, z))));
    valid(it) = true;
end

centroid = table(t_arr, centroid_lon_deg, centroid_lat_deg, weight_sum, valid, ...
    'VariableNames', {'t_utc','centroid_lon_deg','centroid_lat_deg','weight_sum','valid'});

end

function W = local_weight_matrix(weights, Ngrid, Nt)
W = double(weights);
if ndims(W) == 3
    W = squeeze(W);
end
if isvector(W)
    if numel(W) == Ngrid
        W = repmat(W(:), 1, Nt);
    elseif numel(W) == Nt
        W = repmat(W(:).', Ngrid, 1);
    end
end
if ~isequal(size(W), [Ngrid, Nt])
    error('TWRNFC:focus:InvalidInput', 'weights must be Ngrid-by-Nt.');
end
end

function lon = local_wrap_lon(lon)
lon = mod(lon + 180, 360) - 180;
end
