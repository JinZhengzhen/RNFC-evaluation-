function plot_region_coverage(region, accessTab, t_k, opts)
%PLOT_REGION_COVERAGE  Heatmap of visible satellite count at epoch t_k (equirectangular-style).
%
%   region: coverage.load_region key (string/char) or region struct.
%   accessTab: .visible Ngrid×Nsat×Nt logical (see coverage.compute_access).
%   t_k: time index 1..Nt (integer).
%   opts: .projection ('equirectangular'), .cmap, .grid (override make_grid), .grid_dlat, .grid_dlon, .theme

arguments
    region
    accessTab (1, 1) struct
    t_k (1, 1) {mustBeInteger, mustBePositive}
    opts (1, 1) struct = struct()
end

if ~isfield(opts, 'projection')
    opts.projection = 'equirectangular';
end
if ~isfield(opts, 'theme')
    opts.theme = 'paper';
end
if ~isfield(opts, 'grid_dlat')
    opts.grid_dlat = 3;
end
if ~isfield(opts, 'grid_dlon')
    opts.grid_dlon = 3;
end

if ischar(region) || isstring(region)
    regionS = coverage.load_region(string(region));
else
    regionS = region;
end

if isfield(opts, 'grid') && ~isempty(opts.grid)
    covGrid = opts.grid;
else
    covGrid = coverage.make_grid(regionS, opts.grid_dlat, opts.grid_dlon, "latlon");
end

if ~isfield(accessTab, 'visible')
    error('TWRNFC:viz:InvalidInput', 'accessTab.visible is required.');
end
vis = accessTab.visible;
if ndims(vis) ~= 3 %#ok<ISMAT>
    error('TWRNFC:viz:InvalidInput', 'accessTab.visible must be Ngrid×Nsat×Nt.');
end
Nt = size(vis, 3);
if t_k > Nt
    error('TWRNFC:viz:InvalidInput', 't_k exceeds accessTab time dimension (%d).', Nt);
end
Ngrid = size(vis, 1);
if numel(covGrid.lat) ~= Ngrid
    error('TWRNFC:viz:InvalidInput', 'Grid size must match accessTab Ngrid (%d).', Ngrid);
end

nVis = sum(double(vis(:, :, t_k)), 2);
lon_deg = rad2deg(covGrid.lon(:));
lat_deg = rad2deg(covGrid.lat(:));

fig = figure('Color', 'w');
ax = axes(fig);
if strcmpi(opts.projection, 'equirectangular')
    scatter(ax, lon_deg, lat_deg, 36, nVis, 'filled');
else
    scatter(ax, lon_deg, lat_deg, 36, nVis, 'filled');
end
xlabel(ax, 'Longitude (deg)');
ylabel(ax, 'Latitude (deg)');
title(ax, sprintf('Visible satellites (t_{idx}=%d)', t_k));
xlim(ax, [-180, 180]);
ylim(ax, [-90, 90]);
axis(ax, 'equal');
grid(ax, 'on');
cb = colorbar(ax);
ylabel(cb, '# visible');
if isfield(opts, 'cmap') && ~isempty(opts.cmap)
    colormap(ax, opts.cmap);
else
    if strcmp(char(opts.theme), 'screen')
        colormap(ax, parula(256));
    else
        colormap(ax, flipud(parula(256)));
    end
end
apply_figure_style(ax, struct('style', char(opts.theme)));

end
