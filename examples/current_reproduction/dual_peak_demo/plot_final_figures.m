% plot_final_figures.m
% Pure plotting from existing CSVs; no simulation, no compute_access, no DOP.
% Reads morning/evening PDOP+visibility CSVs and the 24h visibility CSV.

outDir = strtrim(char(getenv('DEMO_OUT_DIR')));
auxCsv = strtrim(char(getenv('DEMO_AUX_CSV')));
if isempty(outDir) || isempty(auxCsv)
    error('TWRNFC:PLOT:MissingEnv', 'DEMO_OUT_DIR and DEMO_AUX_CSV must be set.');
end

dotCh = char(183);

% ---------------- load existing data ----------------
mPdop = readtable(fullfile(outDir, 'morning_pdop.csv'));
ePdop = readtable(fullfile(outDir, 'evening_pdop.csv'));
mVis  = readtable(fullfile(outDir, 'morning_visibility.csv'));
eVis  = readtable(fullfile(outDir, 'evening_visibility.csv'));
aux   = readtable(auxCsv);

tM = datetime(string(mPdop.local_time_cst), 'InputFormat', 'yyyy-MM-dd''T''HH:mm:ss', 'TimeZone', 'Asia/Shanghai');
tE = datetime(string(ePdop.local_time_cst), 'InputFormat', 'yyyy-MM-dd''T''HH:mm:ss', 'TimeZone', 'Asia/Shanghai');
tA = datetime(string(aux.epoch_utc), 'InputFormat', 'yyyy-MM-dd''T''HH:mm:ss''Z''', 'TimeZone', 'UTC');
tALocal = tA;
tALocal.TimeZone = 'Asia/Shanghai';

medBM = mPdop.BDS_only_median_finite_PDOP;
medRM = mPdop.BDS_RNFC_median_finite_PDOP;
medWM = mPdop.BDS_Walker_median_finite_PDOP;
medBE = ePdop.BDS_only_median_finite_PDOP;
medRE = ePdop.BDS_RNFC_median_finite_PDOP;
medWE = ePdop.BDS_Walker_median_finite_PDOP;

meanRM = mean(mVis.RNFC_LEO_visible_count_mean);
meanWM = mean(mVis.Walker_LEO_visible_count_mean);
meanRE = mean(eVis.RNFC_LEO_visible_count_mean);
meanWE = mean(eVis.Walker_LEO_visible_count_mean);

meanRA = aux.RNFC_mean_visible_LEO;
meanWA = aux.Walker_mean_visible_LEO;
mom = strcmpi(string(aux.window), 'morning');
eve = strcmpi(string(aux.window), 'evening');
rnfcMorningMean = mean(meanRA(mom));
rnfcEveningMean = mean(meanRA(eve));

% ---------------- shared y limits ----------------
allVals = [medBM(:); medRM(:); medWM(:); medBE(:); medRE(:); medWE(:)];
fin = allVals(isfinite(allVals));
if isempty(fin)
    ylo = 0; yhi = 1;
else
    ylo = min(fin); yhi = max(fin);
    pad = max(0.05 * (yhi - ylo), 0.05);
    ylo = max(0, ylo - pad); yhi = yhi + pad;
end

% ================= FIG_MAIN =================
fig1 = figure('Visible', 'off', 'Color', 'w', 'Position', [40, 40, 1500, 820]);
ax1 = axes('Parent', fig1, 'Position', [0.08, 0.14, 0.41, 0.70]);
ax2 = axes('Parent', fig1, 'Position', [0.53, 0.14, 0.41, 0.70]);
idx = 1:3:numel(tM);
h1 = plot(ax1, tM, medBM, '-', 'LineWidth', 2.0, 'Color', [0.25, 0.45, 0.75], 'Marker', 'o', 'MarkerIndices', idx, 'MarkerSize', 5);
hold(ax1, 'on');
h2 = plot(ax1, tM, medRM, '-', 'LineWidth', 2.0, 'Color', [0.85, 0.35, 0.10], 'Marker', 's', 'MarkerIndices', idx, 'MarkerSize', 5);
h3 = plot(ax1, tM, medWM, '-', 'LineWidth', 2.0, 'Color', [0.30, 0.60, 0.30], 'Marker', '^', 'MarkerIndices', idx, 'MarkerSize', 5);
plot(ax2, tE, medBE, '-', 'LineWidth', 2.0, 'Color', [0.25, 0.45, 0.75], 'Marker', 'o', 'MarkerIndices', idx, 'MarkerSize', 5);
hold(ax2, 'on');
plot(ax2, tE, medRE, '-', 'LineWidth', 2.0, 'Color', [0.85, 0.35, 0.10], 'Marker', 's', 'MarkerIndices', idx, 'MarkerSize', 5);
plot(ax2, tE, medWE, '-', 'LineWidth', 2.0, 'Color', [0.30, 0.60, 0.30], 'Marker', '^', 'MarkerIndices', idx, 'MarkerSize', 5);
for ax = [ax1, ax2]
    grid(ax, 'on');
    set(ax, 'GridAlpha', 0.15, 'GridColor', [0.6 0.6 0.6], 'FontSize', 11);
    ylim(ax, [ylo, yhi]);
    xlim(ax, [tM(1), tM(end)]);
    xticks(ax, tM(1:2:end));
    xticklabels(ax, cellstr(datestr(tM(1:2:end), 'HH:MM')));
    xlabel(ax, 'China Standard Time');
    ylabel(ax, 'PDOP');
end
title(ax1, '(a) Morning commute 07:00-09:00', 'FontSize', 12);
title(ax2, '(b) Evening commute 17:00-19:00', 'FontSize', 12);
text(ax1, 0.03, 0.95, 'BDS+RNFC overlaps BDS-only (RNFC LEO visible = 0)', ...
    'Units', 'normalized', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', ...
    'FontSize', 7.5, 'BackgroundColor', 'w', 'EdgeColor', 'none');
text(ax1, 0.99, 0.95, sprintf('RNFC LEO mean = %.2f\nWalker LEO mean = %.2f', meanRM, meanWM), ...
    'Units', 'normalized', 'HorizontalAlignment', 'right', 'VerticalAlignment', 'top', ...
    'FontSize', 7.5, 'BackgroundColor', 'w', 'EdgeColor', 'none');
text(ax2, 0.99, 0.95, sprintf('RNFC LEO mean = %.2f\nWalker LEO mean = %.2f', meanRE, meanWE), ...
    'Units', 'normalized', 'HorizontalAlignment', 'right', 'VerticalAlignment', 'top', ...
    'FontSize', 7.5, 'BackgroundColor', 'w', 'EdgeColor', 'none');
titleText1 = ['Commute-Window PDOP over CCEC', newline, ...
    'Fixed RNFC and Walker candidates', dotCh, ' same BDS-3 / evaluator', dotCh, ' 2025-05-06'];
hTitle1 = annotation(fig1, 'textbox', [0.15, 0.925, 0.70, 0.055], ...
    'String', titleText1, 'EdgeColor', 'none', 'HorizontalAlignment', 'center', ...
    'FontSize', 13, 'FontWeight', 'bold', 'VerticalAlignment', 'top');
lg1 = legend(ax1, [h1, h2, h3], {'BDS-only', 'BDS + RNFC', 'BDS + Walker-LowCost'}, ...
    'Orientation', 'horizontal', 'NumColumns', 3, 'Position', [0.22, 0.885, 0.56, 0.035], ...
    'Box', 'off', 'FontSize', 10);
footer1 = ['Report-only reproduction', dotCh, ' same candidates in both windows', dotCh, ' no post-hoc reselection'];
hFoot1 = annotation(fig1, 'textbox', [0.08, 0.012, 0.84, 0.040], ...
    'String', footer1, 'EdgeColor', 'none', 'HorizontalAlignment', 'center', 'FontSize', 9);
exportgraphics(fig1, fullfile(outDir, 'FIG_MAIN_dual_peak_pdop_FINAL.png'), 'Resolution', 300);
exportgraphics(fig1, fullfile(outDir, 'FIG_MAIN_dual_peak_pdop_FINAL.pdf'));
drawnow;

% ================= FIG_AUX =================
fig2 = figure('Visible', 'off', 'Color', 'w', 'Position', [40, 40, 1300, 760]);
axA = axes('Parent', fig2, 'Position', [0.09, 0.17, 0.86, 0.61]);
hold(axA, 'on');
yA0 = [0, max([max(meanRA), max(meanWA)]) * 1.18 + 0.2];
tM1 = tALocal(1) + hours(7);
tM2 = tALocal(1) + hours(9);
tE1 = tALocal(1) + hours(17);
tE2 = tALocal(1) + hours(19);
pM = patch(axA, [tM1, tM2, tM2, tM1], [yA0(1), yA0(1), yA0(2), yA0(2)], [0.90, 0.93, 0.97], 'FaceAlpha', 0.35, 'EdgeColor', 'none');
set(pM, 'HandleVisibility', 'off');
pE = patch(axA, [tE1, tE2, tE2, tE1], [yA0(1), yA0(1), yA0(2), yA0(2)], [0.97, 0.93, 0.90], 'FaceAlpha', 0.35, 'EdgeColor', 'none');
set(pE, 'HandleVisibility', 'off');
idxA = 1:6:numel(tALocal);
hRA = plot(axA, tALocal, meanRA, '-', 'LineWidth', 2.2, 'Color', [0.00, 0.45, 0.74], 'Marker', 'o', 'MarkerIndices', idxA, 'MarkerSize', 5);
hWA = plot(axA, tALocal, meanWA, '-', 'LineWidth', 2.2, 'Color', [0.85, 0.33, 0.10], 'Marker', 's', 'MarkerIndices', idxA, 'MarkerSize', 5);
ylim(axA, yA0);
grid(axA, 'on');
set(axA, 'GridAlpha', 0.15, 'GridColor', [0.6 0.6 0.6], 'FontSize', 11);
text(axA, tM1 + minutes(20), yA0(2) * 0.965, {'Morning', '07:00-09:00'}, 'FontSize', 9, 'HorizontalAlignment', 'left', 'VerticalAlignment', 'top');
text(axA, tE1 + minutes(20), yA0(2) * 0.965, {'Evening', '17:00-19:00'}, 'FontSize', 9, 'HorizontalAlignment', 'left', 'VerticalAlignment', 'top');
text(axA, tM1 + minutes(15), yA0(2) * 0.62, sprintf('RNFC morning: mean = %.2f', rnfcMorningMean), 'FontSize', 9, 'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', 'BackgroundColor', 'w', 'EdgeColor', 'none');
text(axA, tE1 + minutes(15), yA0(2) * 0.62, sprintf('RNFC evening: mean = %.2f', rnfcEveningMean), 'FontSize', 9, 'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', 'BackgroundColor', 'w', 'EdgeColor', 'none');
xtA = tALocal(1) + hours(0:2:24);
xticks(axA, xtA);
xticklabels(axA, cellstr(datestr(xtA, 'HH:MM')));
xlim(axA, [tALocal(1), tALocal(end)]);
xlabel(axA, 'China Standard Time (Asia/Shanghai)');
ylabel(axA, 'Mean visible LEO satellites');
subtitleA = ['Fixed Ns=24 candidates', dotCh, ' 5-point CCEC', dotCh, ' 10 deg mask', dotCh, ' non-periodic propagation', dotCh, ' 2025-05-05'];
hTitle2 = annotation(fig2, 'textbox', [0.15, 0.925, 0.70, 0.06], ...
    'String', {'24-h LEO Service Geometry over CCEC', subtitleA}, ...
    'EdgeColor', 'none', 'HorizontalAlignment', 'center', 'FontSize', 12, 'FontWeight', 'bold', 'VerticalAlignment', 'top');
lg2 = legend(axA, [hRA, hWA], {'RNFC', 'Walker-LowCost'}, ...
    'Orientation', 'horizontal', 'NumColumns', 2, 'Position', [0.34, 0.105, 0.32, 0.035], ...
    'Box', 'off', 'FontSize', 10);
footer2 = ['Geometry-only diagnostic', dotCh, ' no BDS / no DOP', dotCh, ' non-periodic propagation'];
hFoot2 = annotation(fig2, 'textbox', [0.10, 0.012, 0.80, 0.030], ...
    'String', footer2, 'EdgeColor', 'none', 'HorizontalAlignment', 'center', 'FontSize', 9);
exportgraphics(fig2, fullfile(outDir, 'FIG_AUX_24H_service_geometry_FINAL.png'), 'Resolution', 300);
exportgraphics(fig2, fullfile(outDir, 'FIG_AUX_24H_service_geometry_FINAL.pdf'));
drawnow;

% ================= audit =================
okOverlap = true;
okClip = true;
okLegend = true;
okDate = true;
okPpt = true;

% Main layout bounds
ax1p = ax1.Position; ax2p = ax2.Position;
lg1p = lg1.Position; ft1p = hFoot1.Position; ti1p = hTitle1.Position;
if lg1p(2) <= max(ax1p(2) + ax1p(4), ax2p(2) + ax2p(4)) || ...
   ft1p(2) + ft1p(4) >= min(ax1p(2), ax2p(2)) || ...
   ti1p(2) <= lg1p(2) + lg1p(4)
    okOverlap = false;
end
if any([lg1p, ft1p, ti1p, ax1p, ax2p] < 0) || any([lg1p(1)+lg1p(3), ft1p(1)+ft1p(3), ti1p(1)+ti1p(3), ax1p(1)+ax1p(3), ax2p(1)+ax2p(3), lg1p(2)+lg1p(4), ft1p(2)+ft1p(4), ti1p(2)+ti1p(4), ax1p(2)+ax1p(4), ax2p(2)+ax2p(4)] > 1)
    okClip = false;
end
if ~local_text_bounds(ax1) || ~local_text_bounds(ax2)
    okClip = false;
end
lstr1 = string(lg1.String);
if numel(lstr1) ~= 3 || ~all(strcmp(lstr1, ["BDS-only", "BDS + RNFC", "BDS + Walker-LowCost"]))
    okLegend = false;
end
if ~contains(strjoin(hTitle1.String, ' '), '2025-05-06')
    okDate = false;
end

% Aux layout bounds
axAp = axA.Position;
lg2p = lg2.Position; ft2p = hFoot2.Position; ti2p = hTitle2.Position;
if lg2p(2) + lg2p(4) >= axAp(2) || ft2p(2) + ft2p(4) >= lg2p(2) || ti2p(2) <= axAp(2) + axAp(4)
    okOverlap = false;
end
if any([lg2p, ft2p, ti2p, axAp] < 0) || any([lg2p(1)+lg2p(3), ft2p(1)+ft2p(3), ti2p(1)+ti2p(3), axAp(1)+axAp(3), lg2p(2)+lg2p(4), ft2p(2)+ft2p(4), ti2p(2)+ti2p(4), axAp(2)+axAp(4)] > 1)
    okClip = false;
end
if ~local_text_bounds(axA)
    okClip = false;
end
lstr2 = string(lg2.String);
if numel(lstr2) ~= 2 || ~all(strcmp(lstr2, ["RNFC", "Walker-LowCost"]))
    okLegend = false;
end
if ~contains(strjoin(hTitle2.String, ' '), '2025-05-05')
    okDate = false;
end
okPpt = okOverlap && okClip && okLegend && okDate;

% Write audit file
fid = fopen(fullfile(outDir, 'FINAL_FIGURE_CHECKS.md'), 'w', 'n', 'UTF-8');
fprintf(fid, '# FINAL FIGURE CHECKS\n');
fprintf(fid, 'Task: TASK-REPORT-DUAL-PEAK-PDOP-AND-FIGURE-POLISH-20260817\n\n');
fprintf(fid, 'NO_TEXT_OVERLAP = %s\n', local_yn(okOverlap));
fprintf(fid, 'NO_CLIPPING = %s\n', local_yn(okClip));
fprintf(fid, 'LEGEND_CORRECT = %s\n', local_yn(okLegend));
fprintf(fid, 'DATE_UNAMBIGUOUS = %s\n', local_yn(okDate));
fprintf(fid, 'READY_FOR_PPT = %s\n\n', local_yn(okPpt));
fprintf(fid, '## Main layout (normalized)\n');
fprintf(fid, '- axes1 position: %s\n', mat2str(ax1p, 3));
fprintf(fid, '- axes2 position: %s\n', mat2str(ax2p, 3));
fprintf(fid, '- legend position: %s\n', mat2str(lg1p, 3));
fprintf(fid, '- title position: %s\n', mat2str(ti1p, 3));
fprintf(fid, '- footer position: %s\n\n', mat2str(ft1p, 3));
fprintf(fid, '## Aux layout (normalized)\n');
fprintf(fid, '- axes position: %s\n', mat2str(axAp, 3));
fprintf(fid, '- legend position: %s\n', mat2str(lg2p, 3));
fprintf(fid, '- title position: %s\n', mat2str(ti2p, 3));
fprintf(fid, '- footer position: %s\n', mat2str(ft2p, 3));
fclose(fid);

fprintf('NO_TEXT_OVERLAP = %s\n', local_yn(okOverlap));
fprintf('NO_CLIPPING = %s\n', local_yn(okClip));
fprintf('LEGEND_CORRECT = %s\n', local_yn(okLegend));
fprintf('DATE_UNAMBIGUOUS = %s\n', local_yn(okDate));
fprintf('READY_FOR_PPT = %s\n', local_yn(okPpt));
close(fig1);
close(fig2);

%% ---------------- helpers ----------------
function ok = local_text_bounds(ax)
    ok = true;
    ts = findobj(ax, 'Type', 'text');
    for k = 1:numel(ts)
        if strcmp(get(ts(k), 'Units'), 'normalized')
            ext = get(ts(k), 'Extent');
            if ext(1) < -0.02 || ext(2) < -0.02 || ext(1) + ext(3) > 1.02 || ext(2) + ext(4) > 1.02
                ok = false;
            end
        end
    end
end

function s = local_yn(v)
    if v
        s = 'YES';
    else
        s = 'NO';
    end
end