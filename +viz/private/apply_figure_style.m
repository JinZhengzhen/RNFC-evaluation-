function apply_figure_style(ax, opts)
%APPLY_FIGURE_STYLE  Paper vs screen typography and line defaults (+viz).

arguments
    ax matlab.graphics.axis.Axes
    opts (1, 1) struct
end

mode = "paper";
if isfield(opts, 'style') && ~isempty(opts.style)
    s = lower(string(opts.style));
    if strlength(strtrim(s)) > 0
        mode = s;
    end
end

if mode == "screen"
    fs = 11;
    if isfield(opts, 'font_size') && ~isempty(opts.font_size)
        fs = double(opts.font_size);
    end
    set(ax, 'FontName', 'Helvetica', 'FontSize', fs, 'LineWidth', 1.2, 'Box', 'on', ...
        'Color', [1 1 1], 'XColor', [0.15 0.15 0.15], 'YColor', [0.15 0.15 0.15]);
else
    page = "column";
    if isfield(opts, 'page') && ~isempty(opts.page)
        page = lower(string(opts.page));
    end
    if page == "full"
        fs = 12;
    else
        fs = 10;
    end
    if isfield(opts, 'font_size') && ~isempty(opts.font_size)
        fs = double(opts.font_size);
    end
    set(ax, 'FontName', 'Helvetica', 'FontSize', fs, 'LineWidth', 1.2, 'Box', 'on', ...
        'Color', [1 1 1], 'XColor', 'k', 'YColor', 'k');
end

fig = ancestor(ax, 'figure');
if ~isempty(fig) && isgraphics(fig)
    set(fig, 'Color', 'w', 'InvertHardcopy', 'off');
end

end
