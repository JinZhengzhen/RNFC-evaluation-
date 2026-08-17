function art_w = windowed_ART(accessTab, mask, t_arr, weights)
%WINDOWED_ART  ART_w(p) = ∑ τ(t)·weight / ∑ weight on demand window [1].
%
%   τ(t_k) = t_k − t_ref where t_ref is last access time at or before t_k;
%            if none, t_ref = t_arr(1).

arguments
    accessTab (1,1) struct
    mask (:,1) {mustBeA(mask, 'logical')}
    t_arr (:,1) datetime
    weights = []
end

if ~isfield(accessTab, 'visible')
    error('TWRNFC:tempwin:InvalidInput', 'accessTab.visible required.');
end
vis = accessTab.visible;
sz = size(vis);
Ngrid = sz(1);
Nt = sz(3);

if numel(mask) ~= Nt || numel(t_arr) ~= Nt
    error('TWRNFC:tempwin:InvalidInput', 'mask and t_arr must be Nt×1.');
end

if isempty(weights)
    w_t = ones(Nt, 1);
else
    w_t = double(weights(:));
    if numel(w_t) == 1
        w_t = repmat(w_t, Nt, 1);
    elseif numel(w_t) ~= Nt
        error('TWRNFC:tempwin:InvalidInput', 'weights must be Nt×1 or scalar.');
    end
end

t_sec = seconds(t_arr - t_arr(1));
mask_c = mask(:);
den = sum(w_t .* double(mask_c));

if den <= 0
    error('TWRNFC:tempwin:InvalidInput', 'sum(mask .* weights) must be positive.');
end

art_w = zeros(Ngrid, 1);

for g = 1:Ngrid
    vis_line = squeeze(any(vis(g, :, :), 2));
    vis_line = logical(vis_line(:));
    last_t = t_sec(1);
    tau = zeros(Nt, 1);
    for k = 1:Nt
        if vis_line(k)
            last_t = t_sec(k);
        end
        tau(k) = t_sec(k) - last_t;
    end
    art_w(g) = sum(tau .* w_t .* double(mask_c)) / den;
end

end
