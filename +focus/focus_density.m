function heat = focus_density(grid, weights, events)
%FOCUS_DENSITY  Grid-level mean/sum service weights over selected events.

arguments
    grid (1,1) struct
    weights
    events table = table()
end

W = local_weight_matrix(weights, numel(grid.lat));
mask = true(1, size(W, 2));
if ~isempty(events)
    mask = false(1, size(W, 2));
    for k = 1:height(events)
        mask = mask | events.mask{k}(:).';
    end
end
Wsel = W(:, mask);
Wsel(~isfinite(Wsel)) = NaN;

lon_deg = rad2deg(grid.lon(:));
lat_deg = rad2deg(grid.lat(:));
weight_mean = mean(Wsel, 2, 'omitnan');
weight_sum = sum(Wsel, 2, 'omitnan');
valid_samples = sum(isfinite(Wsel), 2);

heat = table(lon_deg, lat_deg, weight_mean, weight_sum, valid_samples);

end

function W = local_weight_matrix(weights, Ngrid)
W = double(weights);
if ndims(W) == 3
    W = squeeze(W);
end
if isvector(W)
    W = W(:);
end
if size(W, 1) ~= Ngrid
    error('TWRNFC:focus:InvalidInput', 'weights first dimension must match grid size.');
end
end
