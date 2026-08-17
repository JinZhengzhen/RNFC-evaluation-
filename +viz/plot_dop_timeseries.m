function plot_dop_timeseries(dopTab, grid_point_idx, t_arr, opts)
%PLOT_DOP_TIMESERIES  Single-grid-point DOP time series (GDOP/PDOP/HDOP/VDOP/TDOP).
%
%   opts: .show_types cell (e.g. {'PDOP','GDOP'}), .threshold_line (scalar, optional),
%         .theme ('paper'|'screen')

arguments
    dopTab (1, 1) struct
    grid_point_idx (1, 1) {mustBeInteger, mustBePositive}
    t_arr (:, 1) datetime
    opts (1, 1) struct = struct()
end

if ~isfield(opts, 'show_types') || isempty(opts.show_types)
    opts.show_types = {'GDOP', 'PDOP', 'HDOP', 'VDOP', 'TDOP'};
end
if ~isfield(opts, 'theme')
    opts.theme = 'paper';
end

if ~isfield(dopTab, 't_arr')
    error('TWRNFC:viz:InvalidInput', 'dopTab missing .t_arr.');
end
if ~isequal(dopTab.t_arr(:), t_arr(:))
    error('TWRNFC:viz:InvalidInput', 't_arr must match dopTab.t_arr.');
end

types = opts.show_types(:).';
fig = figure('Color', 'w');
ax = axes(fig);
hold(ax, 'on');
cmap = lines(max(7, numel(types)));
leg = {};
for k = 1:numel(types)
    name = char(types{k});
    if ~isfield(dopTab, name)
        continue
    end
    Y = dopTab.(name);
    if size(Y, 1) < grid_point_idx || size(Y, 2) ~= numel(t_arr)
        error('TWRNFC:viz:InvalidInput', 'dopTab.%s size incompatible with grid_point_idx/t_arr.', name);
    end
    y = Y(grid_point_idx, :).';
    plot(ax, t_arr, y, '-', 'LineWidth', 1.2, 'Color', cmap(k, :));
    leg{end + 1, 1} = name; %#ok<AGROW>
end

if isfield(opts, 'threshold_line') && ~isempty(opts.threshold_line) && isfinite(opts.threshold_line)
    yl = opts.threshold_line;
    plot(ax, [t_arr(1), t_arr(end)], [yl, yl], '--', 'Color', [0.5 0.5 0.5], 'LineWidth', 1.0);
    leg{end + 1, 1} = 'threshold'; %#ok<AGROW>
end
hold(ax, 'off');
xlabel(ax, 'UTC');
ylabel(ax, 'DOP');
title(ax, sprintf('DOP @ grid %d', grid_point_idx));
if ~isempty(leg)
    legend(ax, leg, 'Location', 'best');
end
grid(ax, 'on');
apply_figure_style(ax, struct('style', char(opts.theme)));

end
