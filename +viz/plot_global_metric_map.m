function ax = plot_global_metric_map(grid, metric, opts)
%PLOT_GLOBAL_METRIC_MAP  Paper-style global longitude/latitude metric heatmap.
%
%   ax = viz.plot_global_metric_map(grid, metric, opts) plots one scalar per
%   grid point on an equirectangular world map. It supports regular global
%   latitude/longitude grids via pcolor/imagesc-style cells and falls back to
%   scatter for irregular grids.

arguments
    grid (1,1) struct
    metric (:,1) double
    opts (1,1) struct = struct()
end

if ~isfield(grid, 'lat') || ~isfield(grid, 'lon')
    error('TWRNFC:viz:InvalidInput', 'grid must include .lat and .lon.');
end
if numel(grid.lat) ~= numel(metric)
    error('TWRNFC:viz:InvalidInput', 'metric length must match grid size.');
end
opts = local_defaults(opts);

lon = wrapTo180Local(rad2deg(double(grid.lon(:))));
lat = rad2deg(double(grid.lat(:)));

fig = figure('Color', 'w', 'Visible', opts.visible);
ax = axes(fig);
hold(ax, 'on');

[okRegular, lonU, latU, Z] = local_regular_grid(lon, lat, metric);
if okRegular
    [LON, LAT] = meshgrid(lonU, latU);
    h = pcolor(ax, LON, LAT, Z);
    set(h, 'EdgeColor', 'none');
    shading(ax, 'flat');
else
    scatter(ax, lon, lat, double(opts.marker_size), metric, 'filled', ...
        'MarkerFaceAlpha', 0.95, 'MarkerEdgeAlpha', 0);
end

local_plot_coast(ax);
xlim(ax, [-180, 180]);
ylim(ax, [-90, 90]);
axis(ax, 'equal');
box(ax, 'on');
set(ax, 'XGrid', 'on', 'YGrid', 'on');
set(ax, 'Layer', 'top', 'XTick', -180:60:180, 'YTick', -90:30:90);
xlabel(ax, 'Longitude (deg)');
ylabel(ax, 'Latitude (deg)');
if strlength(string(opts.title)) > 0
    title(ax, char(opts.title));
end
cb = colorbar(ax);
ylabel(cb, char(opts.colorbar_label));
if ~isempty(opts.clim)
    clim(ax, double(opts.clim));
end
if ~isempty(opts.colorbar_ticks)
    cb.Ticks = double(opts.colorbar_ticks);
end
if ~isempty(opts.cmap)
    colormap(ax, opts.cmap);
else
    colormap(ax, parula(256));
end
if logical(opts.reverse_colormap)
    colormap(ax, flipud(colormap(ax)));
end
viz.apply_paper_style(fig, struct('font_size', 7.5, 'label_font_size', 8.5, 'title_font_size', 8.5));

end

function opts = local_defaults(opts)
if ~isfield(opts, 'title') || isempty(opts.title), opts.title = ""; end
if ~isfield(opts, 'colorbar_label') || isempty(opts.colorbar_label), opts.colorbar_label = ""; end
if ~isfield(opts, 'theme') || isempty(opts.theme), opts.theme = "paper"; end
if ~isfield(opts, 'visible') || isempty(opts.visible), opts.visible = 'off'; end
if ~isfield(opts, 'marker_size') || isempty(opts.marker_size), opts.marker_size = 24; end
if ~isfield(opts, 'clim'), opts.clim = []; end
if ~isfield(opts, 'cmap'), opts.cmap = []; end
if ~isfield(opts, 'colorbar_ticks'), opts.colorbar_ticks = []; end
if ~isfield(opts, 'reverse_colormap') || isempty(opts.reverse_colormap), opts.reverse_colormap = false; end
end

function [ok, lonU, latU, Z] = local_regular_grid(lon, lat, metric)
lonU = unique(round(lon(:), 10));
latU = unique(round(lat(:), 10));
ok = numel(lonU) * numel(latU) == numel(metric);
Z = [];
if ~ok
    return
end
Z = nan(numel(latU), numel(lonU));
[~, ixLon] = ismember(round(lon(:), 10), lonU);
[~, ixLat] = ismember(round(lat(:), 10), latU);
lin = sub2ind(size(Z), ixLat, ixLon);
if numel(unique(lin)) ~= numel(lin)
    ok = false;
    Z = [];
    return
end
Z(lin) = metric(:);
if any(isnan(Z), 'all')
    ok = false;
    Z = [];
end
end

function local_plot_coast(ax)
try
    S = load('coastlines');
    plot(ax, S.coastlon, S.coastlat, 'Color', [0.22 0.22 0.22], 'LineWidth', 0.45);
catch
    rectangle(ax, 'Position', [-180, -90, 360, 180], 'EdgeColor', [0.25 0.25 0.25], 'LineWidth', 0.6);
end
end

function lon = wrapTo180Local(lon)
lon = mod(lon + 180, 360) - 180;
lon(lon == -180) = 180;
end
