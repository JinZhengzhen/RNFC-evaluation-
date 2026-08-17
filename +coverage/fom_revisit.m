function fom = fom_revisit(accessTab, t_arr, weights)
%FOM_REVISIT  Revisit gaps (MRT/ART) from merged multi-sat visibility vs. time [1].
%
%   For each grid point, forms the any-satellite visibility timeline, extracts
%   contiguous invisible intervals in time, and reports max / mean gap length.
%
%   INPUTS
%     accessTab  AccessTable: .visible Ngrid×Nsat×Nt logical, .t_arr Nt×1 datetime (preferred).
%     t_arr      Nt×1 double — seconds since first epoch, must equal
%                seconds(accessTab.t_arr - accessTab.t_arr(1)) when .t_arr is datetime.
%     weights    Ngrid×1 nonnegative weights for regional ART (area weights in m² from grid).
%
%   OUTPUTS
%     fom  Struct: .MRT_per_point, .ART_per_point, .MRT_region, .ART_region,
%                 .max_gap_per_point (same as .MRT_per_point).
%
%   See also: coverage.compute_access, coverage.visible_stats.
%
%   References:
%     [1] He et al., IEEE TAES 61(5), 2025 (revisit / gap statistics in RNFC context).
%
% See ARCHITECTURE.md §2.3

arguments
    accessTab (1,1) struct
    t_arr (:,1) double
    weights (:,1) double
end

if ~isfield(accessTab, 'visible') || isempty(accessTab.visible)
    error('TWRNFC:coverage:InvalidInput', 'accessTab.visible is required.');
end

vis = accessTab.visible;
sz = size(vis);
if numel(sz) ~= 3
    error('TWRNFC:coverage:InvalidInput', 'accessTab.visible must be Ngrid×Nsat×Nt.');
end

Ngrid = sz(1);
Nt = sz(3);

if numel(t_arr) ~= Nt
    error('TWRNFC:coverage:InvalidInput', 't_arr must be Nt×1 matching accessTab.visible size.');
end

if numel(weights) ~= Ngrid
    error('TWRNFC:coverage:InvalidInput', 'weights must be Ngrid×1.');
end

if ~all(isfinite(weights)) || any(weights < 0)
    error('TWRNFC:coverage:InvalidInput', 'weights must be finite and nonnegative.');
end

wsum = sum(weights);
if wsum <= 0
    error('TWRNFC:coverage:InvalidInput', 'sum(weights) must be positive.');
end

if isfield(accessTab, 't_arr') && ~isempty(accessTab.t_arr) && isdatetime(accessTab.t_arr)
    tref = accessTab.t_arr(:);
    if numel(tref) ~= Nt
        error('TWRNFC:coverage:InvalidInput', 'accessTab.t_arr length mismatch.');
    end
    expected = seconds(tref - tref(1));
    if max(abs(expected(:) - t_arr(:))) > max(1e-6, 1e-9 * max(abs(expected(:))))
        error('TWRNFC:coverage:InvalidInput', ...
            't_arr must match seconds(accessTab.t_arr - accessTab.t_arr(1)).');
    end
end

t_sec = t_arr(:);
if any(diff(t_sec) < -1e-9)
    error('TWRNFC:coverage:InvalidInput', 't_arr (cumulative seconds) must be non-decreasing.');
end

MRT = zeros(Ngrid, 1);
ART = zeros(Ngrid, 1);

% LOOP-JUSTIFIED: gap structure is per independent boolean series (grid index); not Nt/Nsat sized.
for g = 1:Ngrid
    vis_g = squeeze(any(vis(g, :, :), 2)); % Nsat×Nt collapse → 1×Nt or Nt×1
    vis_g = logical(vis_g(:));
    [MRT(g), ART(g)] = point_revisit_gaps(vis_g, t_sec);
end

fom = struct();
fom.MRT_per_point = MRT;
fom.ART_per_point = ART;
fom.MRT_region = max(MRT);
fom.ART_region = sum(ART .* weights, 1) / wsum;
fom.max_gap_per_point = MRT;

end

function [mrt, art] = point_revisit_gaps(vis, t_sec)
%POINT_REVISIT_GAPS  Max/mean length (s) of contiguous invisible intervals.

Nt = numel(vis);
if Nt ~= numel(t_sec)
    error('TWRNFC:coverage:InvalidInput', 'vis and t_sec length mismatch.');
end

if Nt == 1
    mrt = 0;
    art = 0;
    return
end

if all(vis)
    mrt = 0;
    art = 0;
    return
end

if ~any(vis)
    mrt = t_sec(end) - t_sec(1);
    art = mrt;
    return
end

d0 = diff([false; vis(:)]);
d1 = diff([vis(:); false]);
st = find(d0 == 1);
en = find(d1 == -1);

if isempty(st) || isempty(en) || numel(st) ~= numel(en)
    error('TWRNFC:coverage:InvalidInput', 'Visibility timeline parse failed (check logical series).');
end

gaps = zeros(0, 1);

if st(1) > 1
    gaps(end + 1, 1) = t_sec(st(1)) - t_sec(1); %#ok<AGROW>
end

for kk = 1:numel(en) - 1
    gaps(end + 1, 1) = t_sec(st(kk + 1)) - t_sec(en(kk)); %#ok<AGROW>
end

if en(end) < Nt
    gaps(end + 1, 1) = t_sec(Nt) - t_sec(en(end)); %#ok<AGROW>
end

mrt = max(gaps);
art = mean(gaps);

end
