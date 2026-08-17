function visStat = visible_stats(accessTab)
%VISIBLE_STATS  Per-grid visibility counts and availability fractions from access table [1].
%
%   INPUTS
%     accessTab  AccessTable: .visible Ngrid×Nsat×Nt logical.
%
%   OUTPUTS
%     visStat  Struct with mean/min/max visible satellites, availability ≥1 / ≥4, time series.
%
%   See also: coverage.compute_access, coverage.fom_revisit.
%
%   References:
%     [1] He et al., IEEE TAES 61(5), 2025 (multi-LEO augmentation context).
%
% See ARCHITECTURE.md §2.3

arguments
    accessTab (1,1) struct
end

if ~isfield(accessTab, 'visible') || isempty(accessTab.visible)
    error('TWRNFC:coverage:InvalidInput', 'accessTab.visible is required.');
end

vis = logical(accessTab.visible);
if ndims(vis) ~= 3 %#ok<ISMAT> 
    error('TWRNFC:coverage:InvalidInput', 'accessTab.visible must be a 3-D logical array.');
end

Ngrid = size(vis, 1);
Nt = size(vis, 3);
vz = sum(vis, 2); % Ngrid×1×Nt
vc = reshape(vz, Ngrid, Nt);

visStat = struct();
visStat.timeseries_visible_count = vc;
visStat.mean_visible_per_point = mean(vc, 2);
visStat.min_visible_per_point = min(vc, [], 2);
visStat.max_visible_per_point = max(vc, [], 2);
visStat.availability_k4_per_point = mean(vc >= 4, 2);
visStat.availability_k1_per_point = mean(vc >= 1, 2);

end
