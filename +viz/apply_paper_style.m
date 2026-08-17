function apply_paper_style(fig, opts)
%APPLY_PAPER_STYLE  Apply compact, journal-style defaults to a figure.
%
%   This helper intentionally changes only presentation properties. It does
%   not create, remove, or reorder plotted data.

arguments
    fig {mustBeValidGraphics}
    opts (1, 1) struct = struct()
end

opts = local_defaults(opts);
target = fig;
if ~isa(fig, 'matlab.ui.Figure')
    target = ancestor(fig, 'figure');
end

set(target, 'Color', 'w', 'InvertHardcopy', 'off');
axesList = findall(target, 'Type', 'axes');
for k = 1:numel(axesList)
    ax = axesList(k);
    if strcmp(get(ax, 'Tag'), 'Colorbar')
        local_style_colorbar(ax, opts);
    else
        local_style_axes(ax, opts);
    end
end

colorbars = findall(target, 'Type', 'ColorBar');
for k = 1:numel(colorbars)
    set(colorbars(k), 'FontName', opts.font_name, 'FontSize', opts.font_size, ...
        'LineWidth', opts.axis_line_width);
end

legends = findall(target, 'Type', 'legend');
for k = 1:numel(legends)
    set(legends(k), 'FontName', opts.font_name, 'FontSize', opts.legend_font_size, ...
        'Box', opts.legend_box, 'Interpreter', 'none');
end

texts = findall(target, 'Type', 'text');
for k = 1:numel(texts)
    set(texts(k), 'FontName', opts.font_name);
end

end

function local_style_axes(ax, opts)
set(ax, 'FontName', opts.font_name, ...
    'FontSize', opts.font_size, ...
    'LineWidth', opts.axis_line_width, ...
    'Box', opts.box, ...
    'TickDir', 'out', ...
    'XGrid', opts.grid, ...
    'YGrid', opts.grid, ...
    'GridAlpha', 0.18, ...
    'MinorGridAlpha', 0.10);
ax.Title.FontSize = opts.title_font_size;
ax.Title.FontWeight = 'normal';
ax.XLabel.FontSize = opts.label_font_size;
ax.YLabel.FontSize = opts.label_font_size;
try
    ax.ZLabel.FontSize = opts.label_font_size;
catch
end
end

function local_style_colorbar(ax, opts)
set(ax, 'FontName', opts.font_name, 'FontSize', opts.font_size, ...
    'LineWidth', opts.axis_line_width, 'Box', 'off');
end

function opts = local_defaults(opts)
if ~isfield(opts, 'font_name') || isempty(opts.font_name), opts.font_name = 'Arial'; end
if ~isfield(opts, 'font_size') || isempty(opts.font_size), opts.font_size = 8; end
if ~isfield(opts, 'label_font_size') || isempty(opts.label_font_size), opts.label_font_size = 9; end
if ~isfield(opts, 'title_font_size') || isempty(opts.title_font_size), opts.title_font_size = 9; end
if ~isfield(opts, 'legend_font_size') || isempty(opts.legend_font_size), opts.legend_font_size = 8; end
if ~isfield(opts, 'axis_line_width') || isempty(opts.axis_line_width), opts.axis_line_width = 0.75; end
if ~isfield(opts, 'grid') || isempty(opts.grid), opts.grid = 'on'; end
if ~isfield(opts, 'box') || isempty(opts.box), opts.box = 'on'; end
if ~isfield(opts, 'legend_box') || isempty(opts.legend_box), opts.legend_box = 'off'; end
end

function mustBeValidGraphics(h)
if ~(isgraphics(h) && isscalar(h) && isvalid(h))
    throwAsCaller(MException('TWRNFC:viz:InvalidInput', 'fig must be a scalar valid graphics object.'));
end
end
