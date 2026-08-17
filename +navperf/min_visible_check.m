function [check, frac, visibleCount] = min_visible_check(accessTab, mask_window, opts)
%MIN_VISIBLE_CHECK  Windowed minimum-visible-satellite feasibility precheck.
%
%   [check, frac, visibleCount] = navperf.min_visible_check(accessTab, mask, opts)
%   returns per-grid logical feasibility based on the fraction of masked
%   epochs with at least opts.min_sats visible satellites.

arguments
    accessTab (1,1) struct
    mask_window (:,1) {mustBeA(mask_window, 'logical')}
    opts (1,1) struct = struct()
end

if ~isfield(accessTab, 'visible')
    error('TWRNFC:navperf:InvalidInput', 'accessTab.visible is required.');
end
visible = accessTab.visible;
if ndims(visible) ~= 3 %#ok<ISMAT>
    error('TWRNFC:navperf:InvalidInput', ...
        'accessTab.visible must be Ngrid x Nsat x Nt.');
end

if ~isfield(opts, 'min_sats') || isempty(opts.min_sats)
    opts.min_sats = 4;
end
if ~isfield(opts, 'threshold') || isempty(opts.threshold)
    opts.threshold = 0.95;
end
minSats = double(opts.min_sats);
threshold = double(opts.threshold);
if ~isscalar(minSats) || minSats < 1 || minSats ~= floor(minSats)
    error('TWRNFC:navperf:InvalidInput', 'opts.min_sats must be a positive integer scalar.');
end
if ~isscalar(threshold) || threshold < 0 || threshold > 1
    error('TWRNFC:navperf:InvalidInput', 'opts.threshold must be in [0, 1].');
end

Nt = size(visible, 3);
mask = mask_window(:);
if numel(mask) ~= Nt
    error('TWRNFC:navperf:InvalidInput', ...
        'mask_window length (%d) must match Nt=%d.', numel(mask), Nt);
end
if ~any(mask)
    error('TWRNFC:navperf:InvalidInput', 'mask_window must contain at least one true epoch.');
end

visibleCount = squeeze(sum(visible, 2)); % Ngrid x Nt
if isvector(visibleCount)
    visibleCount = reshape(visibleCount, size(visible, 1), Nt);
end
ok = visibleCount(:, mask) >= minSats;
frac = mean(ok, 2);
check = frac >= threshold;

end
