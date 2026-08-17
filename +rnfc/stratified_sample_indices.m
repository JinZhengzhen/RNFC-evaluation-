function [selectedIdx, plan] = stratified_sample_indices(configs, opts)
%STRATIFIED_SAMPLE_INDICES  Deterministic RNFC candidate sampling by Fd layer.
%
%   [idx, plan] = rnfc.stratified_sample_indices(configs, opts) selects
%   candidate indices for quick feasibility scans. Default mode is
%   'stratified': group by Fd, take at least opts.min_per_Fd per layer
%   using NOmega/Np quantiles, then add deterministic round-robin extras
%   until opts.max_configs is reached. If the per-layer minimum exceeds
%   max_configs, the minimum wins.

arguments
    configs (:,1) struct
    opts (1,1) struct = struct()
end

opts = local_defaults(opts);
mode = lower(string(opts.mode));
n = numel(configs);

if n == 0
    selectedIdx = zeros(0, 1);
    plan = local_empty_plan();
    return
end

if mode == "all"
    selectedIdx = (1:n).';
    plan = local_make_plan_rows(configs, selectedIdx, mode, "all");
    return
end

if mode ~= "stratified"
    error('TWRNFC:rnfc:InvalidInput', ...
        'opts.mode must be ''stratified'' or ''all''.');
end

maxConfigs = double(opts.max_configs);
if ~isfinite(maxConfigs)
    selectedIdx = (1:n).';
    plan = local_make_plan_rows(configs, selectedIdx, mode, "all_unbounded");
    return
end

minPerFd = double(opts.min_per_Fd);
if minPerFd < 1 || minPerFd ~= floor(minPerFd)
    error('TWRNFC:rnfc:InvalidInput', 'opts.min_per_Fd must be a positive integer.');
end
maxConfigs = max(1, floor(maxConfigs));

Fd = double([configs.Fd]).';
layers = unique(Fd, 'stable');
layerInfo = struct('Fd', {}, 'allIdx', {}, 'sortedIdx', {}, 'selected', {});

selected = zeros(0, 1);
for k = 1:numel(layers)
    layerFd = layers(k);
    allIdx = find(Fd == layerFd);
    sortedIdx = local_sort_layer(configs, allIdx);
    nLayer = numel(sortedIdx);
    nBase = min(minPerFd, nLayer);
    basePos = local_quantile_positions(nLayer, nBase);
    baseIdx = sortedIdx(basePos);
    layerInfo(k).Fd = layerFd; %#ok<AGROW>
    layerInfo(k).allIdx = allIdx; %#ok<AGROW>
    layerInfo(k).sortedIdx = sortedIdx; %#ok<AGROW>
    layerInfo(k).selected = baseIdx(:); %#ok<AGROW>
    selected = [selected; baseIdx(:)]; %#ok<AGROW>
end

selected = unique(selected, 'stable');

% If the per-Fd minimum already exceeds the target, keep it. Otherwise add
% deterministic extras by layer size so broad layers get some representation.
if numel(selected) < maxConfigs
    remainingBudget = maxConfigs - numel(selected);
    while remainingBudget > 0
        addedThisRound = false;
        [~, order] = sort(arrayfun(@(x) numel(x.sortedIdx), layerInfo), 'descend');
        for kk = 1:numel(order)
            k = order(kk);
            candidates = setdiff(layerInfo(k).sortedIdx(:), selected, 'stable');
            if isempty(candidates)
                continue
            end
            pick = candidates(local_middle_index(numel(candidates)));
            selected = [selected; pick]; %#ok<AGROW>
            remainingBudget = remainingBudget - 1;
            addedThisRound = true;
            if remainingBudget <= 0
                break
            end
        end
        if ~addedThisRound
            break
        end
    end
end

selectedIdx = unique(selected, 'stable');
plan = local_make_plan_rows(configs, selectedIdx, mode, "fd_quantile");

end

function opts = local_defaults(opts)
if ~isfield(opts, 'mode') || isempty(opts.mode)
    opts.mode = "stratified";
end
if ~isfield(opts, 'max_configs') || isempty(opts.max_configs)
    opts.max_configs = inf;
end
if ~isfield(opts, 'min_per_Fd') || isempty(opts.min_per_Fd)
    opts.min_per_Fd = 5;
end
if ~isfield(opts, 'seed') || isempty(opts.seed)
    opts.seed = 20260504; %#ok<NASGU> Reserved for future tie-breaking.
end
end

function sortedIdx = local_sort_layer(configs, idx)
ratio = arrayfun(@(j) double(configs(j).NOmega) / double(configs(j).Np), idx(:));
[~, ord] = sortrows([ratio(:), idx(:)], [1, 2]);
sortedIdx = idx(ord);
end

function pos = local_quantile_positions(n, k)
if k <= 0
    pos = zeros(0, 1);
elseif k == 1
    pos = ceil(n / 2);
else
    pos = unique(round(linspace(1, n, k)).');
    while numel(pos) < k
        extra = setdiff((1:n).', pos, 'stable');
        if isempty(extra)
            break
        end
        pos = sort([pos; extra(local_middle_index(numel(extra)))]);
    end
end
end

function i = local_middle_index(n)
i = max(1, ceil(n / 2));
end

function plan = local_make_plan_rows(configs, selectedIdx, mode, reason)
if isempty(selectedIdx)
    plan = local_empty_plan();
    return
end
FdAll = double([configs.Fd]).';
rows = repmat(local_blank_plan_row(), numel(selectedIdx), 1);
for k = 1:numel(selectedIdx)
    idx = selectedIdx(k);
    p = configs(idx);
    layerTotal = nnz(FdAll == double(p.Fd));
    layerSampled = nnz(FdAll(selectedIdx) == double(p.Fd));
    rows(k).Ns = double(p.Ns);
    rows(k).sample_mode = string(mode);
    rows(k).Fd = double(p.Fd);
    rows(k).n_layer_total = double(layerTotal);
    rows(k).n_layer_sampled = double(layerSampled);
    rows(k).selected_config_idx = double(idx);
    rows(k).NOmega = double(p.NOmega);
    rows(k).NOmega_ratio = double(p.NOmega) / double(p.Np);
    rows(k).selection_reason = string(reason);
end
plan = rows;
end

function plan = local_empty_plan()
plan = local_blank_plan_row();
plan = plan([]);
end

function plan = local_blank_plan_row()
plan = struct( ...
    'Ns', NaN, ...
    'sample_mode', "", ...
    'Fd', NaN, ...
    'n_layer_total', NaN, ...
    'n_layer_sampled', NaN, ...
    'selected_config_idx', NaN, ...
    'NOmega', NaN, ...
    'NOmega_ratio', NaN, ...
    'selection_reason', "");
end
