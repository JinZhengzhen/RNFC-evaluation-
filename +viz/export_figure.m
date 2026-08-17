function export_figure(fig, filepath, opts)
%EXPORT_FIGURE  Paper-ready export (vector PDF preferred, 600 dpi raster).
%
%   fig: figure handle (or axes / geoaxes — parent figure sized for print).
%   filepath: char or string; extension defaults from opts.format.
%   opts: .format ('pdf'|'png'|'eps'), .dpi, .page ('column'|'full'),
%         .width_cm, .height_cm. Defaults: column=8.6 cm, full=17.8 cm,
%         height=0.62*width, PNG=600 dpi, vector formats=300 dpi.

arguments
    fig {mustBeValidGraphics}
    filepath
    opts (1, 1) struct = struct()
end

filepath = string(filepath);
if ~isfield(opts, 'format')
    opts.format = 'pdf';
end
fmt = lower(string(opts.format));
opts = normalize_export_opts(opts, fmt);
[~, ~, ext] = fileparts(filepath);
if strlength(ext) == 0
    filepath = filepath + "." + fmt;
end

d = fileparts(char(filepath));
if strlength(string(d)) > 0 && ~isfolder(d)
    mkdir(d);
end

target = fig;
if ~isa(fig, 'matlab.ui.Figure')
    target = ancestor(fig, 'figure');
end

if isempty(target) || ~isgraphics(target)
    error('TWRNFC:viz:InvalidInput', 'Could not resolve parent figure.');
end

w = double(opts.width_cm);
h = double(opts.height_cm);
set(target, 'PaperUnits', 'centimeters', 'PaperPosition', [0, 0, w, h]);
set(target, 'Units', 'centimeters', 'Position', [1, 1, w, h], ...
    'Color', 'w', 'InvertHardcopy', 'off', 'Renderer', 'painters');

switch fmt
    case "pdf"
        exportgraphics(target, char(filepath), 'ContentType', 'vector', ...
            'Resolution', double(opts.dpi));
    case "eps"
        print(target, char(filepath), '-depsc', sprintf('-r%d', opts.dpi));
    case "png"
        exportgraphics(target, char(filepath), 'ContentType', 'image', ...
            'Resolution', double(opts.dpi));
    otherwise
        error('TWRNFC:viz:InvalidInput', 'opts.format must be pdf, png, or eps.');
end

end

function opts = normalize_export_opts(opts, fmt)
if ~isfield(opts, 'page') || isempty(opts.page)
    opts.page = "column";
end
page = lower(string(opts.page));
if ~isfield(opts, 'width_cm') || isempty(opts.width_cm)
    if page == "full" || page == "double"
        opts.width_cm = 17.8;
    else
        opts.width_cm = 8.6;
    end
end
if ~isfield(opts, 'height_cm') || isempty(opts.height_cm)
    opts.height_cm = double(opts.width_cm) * 0.62;
end
if ~isfield(opts, 'dpi') || isempty(opts.dpi)
    if fmt == "png"
        opts.dpi = 600;
    else
        opts.dpi = 300;
    end
end
end

function mustBeValidGraphics(h)
if ~(isgraphics(h) && isscalar(h) && isvalid(h))
    throwAsCaller(MException('TWRNFC:viz:InvalidInput', 'fig must be a scalar valid graphics object.'));
end
end
