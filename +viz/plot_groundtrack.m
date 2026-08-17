function plot_groundtrack(constellation, t_arr, opts)
%PLOT_GROUNDTRACK  ECEF ground tracks via J2-mean propagation (He 2025 context).
%
%   orbit.propagate_J2_mean → kep2cart (ECI) → eci2ecef → ecef2geodetic.
%
%   opts: .style ('worldmap'|'2d'), .nsat_sample (Inf), .theme ('paper'|'screen'), .page, .font_size

arguments
    constellation (1, 1) struct
    t_arr (:, 1) datetime
    opts (1, 1) struct = struct()
end

if ~isfield(opts, 'style')
    opts.style = '2d';
end
if ~isfield(opts, 'nsat_sample')
    opts.nsat_sample = inf;
end
if ~isfield(opts, 'theme')
    opts.theme = 'paper';
end

if ~isfield(constellation, 'sats') || isempty(constellation.sats)
    error('TWRNFC:viz:InvalidInput', 'constellation.sats must be non-empty.');
end
if ~isfield(constellation, 'epoch_utc') || ~isdatetime(constellation.epoch_utc)
    error('TWRNFC:viz:InvalidInput', 'constellation.epoch_utc must be datetime UTC.');
end

sats = constellation.sats(:);
Nsat = numel(sats);
idx = 1:Nsat;
if isfinite(opts.nsat_sample) && opts.nsat_sample < Nsat
    idx = round(linspace(1, Nsat, min(Nsat, max(1, floor(opts.nsat_sample)))));
end

mu = 3.986004418e14;
t_sec = seconds(t_arr - constellation.epoch_utc);
coe0 = pack_coe_row(sats(idx));
coe_t = orbit.propagate_J2_mean(coe0, t_sec);

fig = figure('Color', 'w');
Nt = numel(t_arr);
plotMode = lower(string(opts.style));
useGeo = plotMode == "worldmap";

if useGeo
    try
        gx = geoaxes(fig);
        hold(gx, 'on');
        cmap = lines(numel(idx));
        for k = 1:numel(idx)
            [latv, lonv] = groundtrack_series(coe_t, k, t_arr, mu, Nt);
            geoplot(gx, latv, lonv, '-', 'Color', cmap(k, :), 'LineWidth', 1.2);
        end
        hold(gx, 'off');
        title(gx, 'Ground tracks');
        apply_figure_style(gx, build_theme_opts(opts));
        return
    catch
        % fall through to 2-D
    end
end

ax = axes(fig);
hold(ax, 'on');
cmap = lines(numel(idx));
for k = 1:numel(idx)
    [latv, lonv] = groundtrack_series(coe_t, k, t_arr, mu, Nt);
    plot(ax, lonv, latv, '-', 'Color', cmap(k, :), 'LineWidth', 1.2);
end
hold(ax, 'off');
xlabel(ax, 'Longitude (deg)');
ylabel(ax, 'Latitude (deg)');
title(ax, 'Ground tracks (2-D)');
axis(ax, 'equal');
grid(ax, 'on');
apply_figure_style(ax, build_theme_opts(opts));

end

function o = build_theme_opts(opts)
o = struct('style', char(opts.theme));
if isfield(opts, 'page')
    o.page = opts.page;
end
if isfield(opts, 'font_size')
    o.font_size = opts.font_size;
end
end

function [latv, lonv] = groundtrack_series(coe_t, k, t_arr, mu, Nt)
latv = zeros(1, Nt);
lonv = zeros(1, Nt);
for it = 1:Nt
    coe = struct( ...
        'a', coe_t.a(k, it), 'e', coe_t.e(k, it), 'i', coe_t.i(k, it), ...
        'RAAN', coe_t.RAAN(k, it), 'argp', coe_t.argp(k, it), 'M', coe_t.M(k, it));
    r_eci = orbit.kep2cart(coe, mu);
    R = orbit.eci2ecef_matrix(t_arr(it));
    r_ecef = R * r_eci;
    llh = orbit.ecef2geodetic(r_ecef);
    latv(it) = rad2deg(llh(1));
    lonv(it) = rad2deg(llh(2));
end
end
