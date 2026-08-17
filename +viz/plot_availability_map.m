function plot_availability_map(gridIn, availability, opts)
%PLOT_AVAILABILITY_MAP  Availability heatmap on §2.3 grid.

arguments
    gridIn (1, 1) struct
    availability (:, 1) double
    opts (1, 1) struct = struct()
end

if ~isfield(gridIn, 'lat') || ~isfield(gridIn, 'lon')
    error('TWRNFC:viz:InvalidInput', 'grid must have .lat and .lon.');
end
N = numel(gridIn.lat);
if numel(availability) ~= N
    error('TWRNFC:viz:InvalidInput', 'availability must be Ngrid×1 matching grid.');
end

if ~isfield(opts, 'theme')
    opts.theme = 'paper';
end
if ~isfield(opts, 'title')
    opts.title = 'Availability';
end
if ~isfield(opts, 'cmap')
    opts.cmap = [];
end

lon_deg = rad2deg(gridIn.lon(:));
lat_deg = rad2deg(gridIn.lat(:));

fig = figure('Color', 'w');
ax = axes(fig);
scatter(ax, lon_deg, lat_deg, 48, availability, 'filled');
xlabel(ax, 'Longitude (deg)');
ylabel(ax, 'Latitude (deg)');
title(ax, char(opts.title));
xlim(ax, [-180, 180]);
ylim(ax, [-90, 90]);
grid(ax, 'on');
cb = colorbar(ax);
ylabel(cb, 'Availability');
if isempty(opts.cmap)
    if strcmp(char(opts.theme), 'screen')
        colormap(ax, parula(256));
    else
        colormap(ax, flipud(parula(256)));
    end
else
    colormap(ax, opts.cmap);
end
apply_figure_style(ax, struct('style', char(opts.theme)));

end
