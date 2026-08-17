% plot_polished_service_geometry.m
% Re-draw the existing 24 h LEO service geometry diagnostic for PPT use.
% Reads SERVICE_WINDOW_VISIBILITY.csv; no geometry rerun.

outDir = strtrim(char(getenv('DEMO_OUT_DIR')));
auxCsv = strtrim(char(getenv('DEMO_AUX_CSV')));
if isempty(outDir) || isempty(auxCsv)
    error('TWRNFC:DEMO:MissingEnv', 'DEMO_OUT_DIR and DEMO_AUX_CSV must be set.');
end

tab = readtable(auxCsv);
if height(tab) < 2
    error('TWRNFC:DEMO:EmptyAuxCsv', 'Aux visibility CSV is empty.');
end
tUTC = datetime(string(tab.epoch_utc), 'InputFormat', 'yyyy-MM-dd''T''HH:mm:ss''Z''', 'TimeZone', 'UTC');
tLocal = tUTC;
tLocal.TimeZone = 'Asia/Shanghai';
meanR = tab.RNFC_mean_visible_LEO;
meanW = tab.Walker_mean_visible_LEO;
if height(tab) ~= 145
    warning('TWRNFC:DEMO:AuxRows', 'Aux CSV has %d rows; expected 145.', height(tab)); %#ok<WNTAG>
end

% Factual callouts from the existing diagnostic.
morningIdx = strcmpi(string(tab.window), 'morning');
eveningIdx = strcmpi(string(tab.window), 'evening');
if any(morningIdx)
    rnfcMorningMean = mean(meanR(morningIdx));
else
    rnfcMorningMean = 0;
end
if any(eveningIdx)
    rnfcEveningMean = mean(meanR(eveningIdx));
else
    rnfcEveningMean = 0;
end

fig = figure('Visible', 'off', 'Color', 'w', 'Position', [60, 60, 1250, 660]);
ax = axes('Parent', fig, 'Position', [0.09, 0.13, 0.87, 0.68]);
hold(ax, 'on');
y0 = [0, max([max(meanR), max(meanW)]) * 1.15 + 0.2];
tM1 = tLocal(1) + hours(7);
tM2 = tLocal(1) + hours(9);
tE1 = tLocal(1) + hours(17);
tE2 = tLocal(1) + hours(19);
patch(ax, [tM1 tM2 tM2 tM1], [y0(1) y0(1) y0(2) y0(2)], [0.90, 0.93, 0.97], 'FaceAlpha', 0.35, 'EdgeColor', 'none');
patch(ax, [tE1 tE2 tE2 tE1], [y0(1) y0(1) y0(2) y0(2)], [0.97, 0.93, 0.90], 'FaceAlpha', 0.35, 'EdgeColor', 'none');
idx = 1:6:numel(tLocal);
plot(ax, tLocal, meanR, '-', 'LineWidth', 2.2, 'Color', [0.00, 0.45, 0.74], 'Marker', 'o', 'MarkerIndices', idx, 'MarkerSize', 5);
plot(ax, tLocal, meanW, '-', 'LineWidth', 2.2, 'Color', [0.85, 0.33, 0.10], 'Marker', 's', 'MarkerIndices', idx, 'MarkerSize', 5);
ylim(ax, y0);
grid(ax, 'on');
set(ax, 'GridAlpha', 0.15, 'GridColor', [0.6 0.6 0.6], 'FontSize', 11);
text(ax, tM1 + minutes(20), y0(2) * 0.965, {'Morning', '07:00-09:00'}, 'FontSize', 9, 'HorizontalAlignment', 'left', 'VerticalAlignment', 'top');
text(ax, tE1 + minutes(20), y0(2) * 0.965, {'Evening', '17:00-19:00'}, 'FontSize', 9, 'HorizontalAlignment', 'left', 'VerticalAlignment', 'top');
text(ax, tM1 + minutes(15), y0(2) * 0.60, sprintf('RNFC morning: mean = %.2f', rnfcMorningMean), 'FontSize', 9, 'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', 'BackgroundColor', 'w', 'EdgeColor', 'none');
text(ax, tE1 + minutes(15), y0(2) * 0.60, sprintf('RNFC evening: mean = %.2f', rnfcEveningMean), 'FontSize', 9, 'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', 'BackgroundColor', 'w', 'EdgeColor', 'none');
xt = tLocal(1) + hours(0:2:24);
xticks(ax, xt);
xticklabels(ax, cellstr(datestr(xt, 'HH:MM')));
xlim(ax, [tLocal(1), tLocal(end)]);
xlabel(ax, 'China Standard Time (Asia/Shanghai)');
ylabel(ax, 'Mean visible LEO satellites');
legend(ax, {'RNFC', 'Walker-LowCost'}, 'Location', 'best');
title(ax, {'24-h LEO Service Geometry over CCEC', ...
    'Fixed Ns=24 candidates / 5-point CCEC / 10 deg mask / non-periodic propagation'}, 'FontSize', 12);
annotation(fig, 'textbox', [0.10, 0.015, 0.80, 0.035], ...
    'String', 'Geometry-only diagnostic; no BDS / no DOP; non-periodic propagation.', ...
    'EdgeColor', 'none', 'HorizontalAlignment', 'center', 'FontSize', 8);
exportgraphics(fig, fullfile(outDir, 'FIG_AUX_24H_service_geometry_polished.png'), 'Resolution', 300);
exportgraphics(fig, fullfile(outDir, 'FIG_AUX_24H_service_geometry_polished.pdf'));
close(fig);