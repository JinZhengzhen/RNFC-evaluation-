function plot_pareto(paretoFront, paretoParams, obj_labels, opts)
%PLOT_PARETO  2D/3D Pareto scatter + 2-D projections (He 2025 Fig. 6/7 style).
%
%   paretoFront: N×M objectives (minimize). paretoParams: reserved for annotations.
%   obj_labels: 1×M cellstr — axis labels.
%   opts: .mode ('scatter'|'parallel_coords'), .highlight_best (logical)

arguments
    paretoFront (:, :) double
    paretoParams = []
    obj_labels = {}
    opts (1, 1) struct = struct()
end

if ~isfield(opts, 'mode')
    opts.mode = 'scatter';
end
if ~isfield(opts, 'highlight_best')
    opts.highlight_best = false;
end
if ~isfield(opts, 'theme')
    opts.theme = 'paper';
end

if isempty(paretoFront)
    error('TWRNFC:viz:InvalidInput', 'paretoFront must be non-empty.');
end
[~, M] = size(paretoFront);
if isempty(obj_labels)
    obj_labels = arrayfun(@(j) sprintf('f_%d', j), 1:M, 'UniformOutput', false);
end
if numel(obj_labels) ~= M
    error('TWRNFC:viz:InvalidInput', 'obj_labels must have M entries.');
end

fig = figure('Color', 'w');
theme = struct('style', char(opts.theme));

if strcmpi(opts.mode, 'parallel_coords')
    if exist('parallelcoords', 'file')
        parallelcoords(paretoFront);
        ax = gca;
        title(ax, 'Pareto (parallel coordinates)');
        grid(ax, 'on');
    else
        ax = axes(fig);
        xv = 1:M;
        hold(ax, 'on');
        for i = 1:size(paretoFront, 1)
            plot(ax, xv, paretoFront(i, :), '-', 'LineWidth', 1.0, 'Color', [0.55 0.55 0.55]);
        end
        if opts.highlight_best
            [~, ib] = min(sum(paretoFront, 2, 'omitnan'));
            plot(ax, xv, paretoFront(ib, :), 'k-', 'LineWidth', 1.5);
        end
        hold(ax, 'off');
        set(ax, 'XTick', xv, 'XTickLabel', obj_labels);
        title(ax, 'Pareto (parallel)');
        grid(ax, 'on');
    end
    apply_figure_style(gca, theme);
    return
end

if M == 2
    ax = axes(fig);
    scatter(ax, paretoFront(:, 1), paretoFront(:, 2), 36, 'filled', 'MarkerFaceColor', [0.15 0.15 0.15]);
    hold(ax, 'on');
    if opts.highlight_best
        [~, ib] = min(sum(paretoFront, 2, 'omitnan'));
        scatter(ax, paretoFront(ib, 1), paretoFront(ib, 2), 64, 'o', ...
            'MarkerEdgeColor', 'r', 'LineWidth', 1.5, 'MarkerFaceColor', 'none');
    end
    hold(ax, 'off');
    xlabel(ax, char(obj_labels{1}));
    ylabel(ax, char(obj_labels{2}));
    title(ax, 'Pareto front');
    grid(ax, 'on');
    apply_figure_style(ax, theme);
    return
end

if M >= 3
    subplot(2, 2, 1);
    ax3 = gca;
    scatter3(ax3, paretoFront(:, 1), paretoFront(:, 2), paretoFront(:, 3), 36, ...
        paretoFront(:, 3), 'filled');
    hold(ax3, 'on');
    if opts.highlight_best
        [~, ib] = min(sum(paretoFront(:, 1:3), 2, 'omitnan'));
        scatter3(ax3, paretoFront(ib, 1), paretoFront(ib, 2), paretoFront(ib, 3), 80, ...
            'MarkerEdgeColor', 'r', 'MarkerFaceColor', 'none', 'LineWidth', 1.5);
    end
    hold(ax3, 'off');
    xlabel(ax3, char(obj_labels{1}));
    ylabel(ax3, char(obj_labels{2}));
    zlabel(ax3, char(obj_labels{3}));
    title(ax3, 'Pareto (3-D)');
    grid(ax3, 'on');
    apply_figure_style(ax3, theme);

    subplot(2, 2, 2);
    ax = gca;
    scatter(ax, paretoFront(:, 1), paretoFront(:, 2), 36, 'filled', 'MarkerFaceColor', [0.2 0.2 0.2]);
    hold(ax, 'on');
    if opts.highlight_best
        [~, ib] = min(sum(paretoFront, 2, 'omitnan'));
        scatter(ax, paretoFront(ib, 1), paretoFront(ib, 2), 64, 'o', ...
            'MarkerEdgeColor', 'r', 'MarkerFaceColor', 'none', 'LineWidth', 1.5);
    end
    hold(ax, 'off');
    xlabel(ax, char(obj_labels{1}));
    ylabel(ax, char(obj_labels{2}));
    title(ax, 'Projection 1–2');
    grid(ax, 'on');
    apply_figure_style(ax, theme);

    subplot(2, 2, 3);
    ax = gca;
    scatter(ax, paretoFront(:, 1), paretoFront(:, 3), 36, 'filled', 'MarkerFaceColor', [0.2 0.2 0.2]);
    hold(ax, 'on');
    if opts.highlight_best
        [~, ib] = min(sum(paretoFront, 2, 'omitnan'));
        scatter(ax, paretoFront(ib, 1), paretoFront(ib, 3), 64, 'o', ...
            'MarkerEdgeColor', 'r', 'MarkerFaceColor', 'none', 'LineWidth', 1.5);
    end
    hold(ax, 'off');
    xlabel(ax, char(obj_labels{1}));
    ylabel(ax, char(obj_labels{3}));
    title(ax, 'Projection 1–3');
    grid(ax, 'on');
    apply_figure_style(ax, theme);

    subplot(2, 2, 4);
    ax = gca;
    scatter(ax, paretoFront(:, 2), paretoFront(:, 3), 36, 'filled', 'MarkerFaceColor', [0.2 0.2 0.2]);
    hold(ax, 'on');
    if opts.highlight_best
        [~, ib] = min(sum(paretoFront, 2, 'omitnan'));
        scatter(ax, paretoFront(ib, 2), paretoFront(ib, 3), 64, 'o', ...
            'MarkerEdgeColor', 'r', 'MarkerFaceColor', 'none', 'LineWidth', 1.5);
    end
    hold(ax, 'off');
    xlabel(ax, char(obj_labels{2}));
    ylabel(ax, char(obj_labels{3}));
    title(ax, 'Projection 2–3');
    grid(ax, 'on');
    apply_figure_style(ax, theme);
end

end
