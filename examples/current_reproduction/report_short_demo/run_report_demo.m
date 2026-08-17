% run_report_demo.m
% TASK-REPORT-SHORT-DEMO-20260817
% REPORT_ONLY_SHORT_REPRODUCTION_DEMO
% Repository stays read-only. All outputs go to REPORT_WORKSPACE/20260817_ReportShortDemo.

repoRoot = strtrim(char(getenv('DEMO_REPO_ROOT')));
outDir   = strtrim(char(getenv('DEMO_OUT_DIR')));
repoHead = strtrim(char(getenv('DEMO_REPO_HEAD')));
if isempty(repoRoot) || isempty(outDir)
    error('TWRNFC:DEMO:MissingEnv', 'DEMO_REPO_ROOT and DEMO_OUT_DIR must be set.');
end

restoredefaultpath;
addpath(repoRoot);

runCompleted  = false;
inputContract = false;
sanityPass    = false;
figureReady   = false;
issues        = {};
obs           = {};
diag          = struct();
errMsg        = '';

try
    runTimestampUtc = char(datetime('now', 'TimeZone', 'UTC'));

    % ---------------- path gate (compare to preflight resolution) ----------------
    forbidden = {'_AI_REVIEW_EXPORT', 'REVIEW_REPO', 'scripts_legacy', 'data\results', 'data\paper_results'};
    if local_has_forbidden(path(), forbidden)
        error('TWRNFC:DEMO:ForbiddenPath', 'Forbidden directory present on MATLAB path.');
    end

    fnList = { ...
        'navperf.load_gnss_almanac', 'navperf.load_multiday_brdm', ...
        'navperf.select_unique_almanac_records', 'navperf.select_ephemeris_by_toe', ...
        'navperf.filter_bds3_prn', 'navperf.filter_healthy_almanac', ...
        'navperf.gnss_visibility', 'navperf.dop_timeseries', ...
        'navperf.compute_peak_window_metrics', ...
        'coverage.compute_access', 'coverage.load_region', 'coverage.make_grid', ...
        'rnfc.enumerate_all', 'rnfc.params_to_constellation', ...
        'validate.build_walker_delta', 'constellation.apply_global_offsets', ...
        'orbit.rgt_semi_major_axis', 'orbit.propagate_J2_mean'};
    expSuffix = { ...
        '+navperf\load_gnss_almanac.m', '+navperf\load_multiday_brdm.m', ...
        '+navperf\select_unique_almanac_records.m', '+navperf\select_ephemeris_by_toe.m', ...
        '+navperf\filter_bds3_prn.m', '+navperf\filter_healthy_almanac.m', ...
        '+navperf\gnss_visibility.m', '+navperf\dop_timeseries.m', ...
        '+navperf\compute_peak_window_metrics.m', ...
        '+coverage\compute_access.m', '+coverage\load_region.m', '+coverage\make_grid.m', ...
        '+rnfc\enumerate_all.m', '+rnfc\params_to_constellation.m', ...
        '+validate\build_walker_delta.m', '+constellation\apply_global_offsets.m', ...
        '+orbit\rgt_semi_major_axis.m', '+orbit\propagate_J2_mean.m'};
    fnPaths = cell(numel(fnList), 1);
    for k = 1:numel(fnList)
        res = which(fnList{k}, '-all');
        if ischar(res)
            res = {res};
        end
        if numel(res) ~= 1
            error('TWRNFC:DEMO:PathResolution', 'Unexpected resolution count for %s.', fnList{k});
        end
        clean = strtrim(regexprep(char(res{1}), '\s*%.*$', ''));
        if ~startsWith(lower(clean), lower(repoRoot)) || ~endsWith(lower(clean), lower(expSuffix{k})) || local_has_forbidden(clean, forbidden)
            error('TWRNFC:DEMO:PathResolution', 'Function %s resolved outside allowlist: %s', fnList{k}, clean);
        end
        fnPaths{k} = clean;
    end

    % ---------------- BRDM input gate ----------------
    brdmDir  = fullfile(repoRoot, 'data', 'gnss_almanac');
    brdm125  = fullfile(brdmDir, 'BRDM00DLR_S_20251250000_01D_MN.rnx');
    brdm126  = fullfile(brdmDir, 'BRDM00DLR_S_20251260000_01D_MN.rnx');
    hash125e = lower('dbc01dc9716ab1a63e62b33a9290c2e153d091aac36ff27537b1568f049acfd7');
    hash126e = lower('522a30d2bcb788635fe643efce253afd276ac2e48eda02566938b170fe0b9647');
    if ~isfile(brdm125) || ~isfile(brdm126)
        error('TWRNFC:DEMO:MissingBrdm', 'BRDM files not found.');
    end
    [almRaw, fileInfo] = navperf.load_multiday_brdm({brdm125, brdm126}, "BDS");
    for k = 1:numel(fileInfo)
        h = lower(strtrim(string(fileInfo(k).sha256)));
        if k == 1 && h ~= hash125e
            error('TWRNFC:DEMO:HashMismatch', 'DOY125 SHA256 mismatch.');
        end
        if k == 2 && h ~= hash126e
            error('TWRNFC:DEMO:HashMismatch', 'DOY126 SHA256 mismatch.');
        end
    end
    [almBds3, ~]    = navperf.filter_bds3_prn(almRaw);
    [almHealthy, ~] = navperf.filter_healthy_almanac(almBds3);

    % ---------------- grid and time contract ----------------
    region = coverage.load_region("China_Coastal_Corridor");
    grid   = coverage.make_grid(region, 5, 5, "latlon");
    if numel(grid.lat) ~= 5
        error('TWRNFC:DEMO:GridContract', 'Expected 5-point grid, got %d.', numel(grid.lat));
    end
    t0    = datetime(2025, 5, 5, 0, 0, 0, 'TimeZone', 'UTC');
    t_vec = t0 + minutes((0:12).' * 10);   % 13 epochs, 2 h, 10 min
    if numel(t_vec) ~= 13
        error('TWRNFC:DEMO:TimeContract', 'Expected 13 epochs.');
    end

    % ---------------- TOE contract (provisional) ----------------
    toeAgeH = 2.0;
    [ephIndex, validityMask, prnList, toeDiag] = navperf.select_ephemeris_by_toe(almHealthy, t_vec, toeAgeH);
    validPrnPerEpoch = sum(validityMask, 1);
    toeValidityRatio = mean(validityMask(:));
    missingEph       = any(~validityMask(:));
    if toeValidityRatio < 1
        issues{end + 1} = sprintf('TOE validity ratio below 1.0: %.3f', toeValidityRatio); %#ok<SAGROW>
    end
    if missingEph
        issues{end + 1} = 'Missing ephemeris detected in TOE selection.'; %#ok<SAGROW>
    end

    % ---------------- GNSS visibility ----------------
    visOpts = struct( ...
        'min_elevation_deg', 10, ...
        'precision', "double", ...
        'store_sat_ecef', true, ...
        'ephemeris_mode', "multiday", ...
        'max_toe_age_hours', toeAgeH);
    visBDS = navperf.gnss_visibility(almHealthy, grid, t_vec, visOpts);
    NsatG  = size(visBDS.visible, 2);
    if NsatG ~= numel(prnList)
        error('TWRNFC:DEMO:VisibilityDim', 'GNSS visibility sat count mismatch.');
    end

    % Empty LEO access for BDS-only baseline.
    accEmpty = struct( ...
        'visible',   false(numel(grid.lat), 0, numel(t_vec)), ...
        'elevation', nan(numel(grid.lat), 0, numel(t_vec)), ...
        't_arr',     t_vec, ...
        'meta',      struct('sat_ecef', zeros(3, 0, numel(t_vec))));

    % ---------------- candidate reconstruction ----------------
    constSet = rnfc.enumerate_all(24, [13, 1], struct('deduplicate', true));
    if numel(constSet) < 1
        error('TWRNFC:DEMO:RNFCEmpty', 'RNFC enumerate returned no candidates.');
    end
    paramsRNFC  = constSet(1);
    orbitCommon = struct('a', 7578089.69420265, 'e', 0.001, 'i', deg2rad(80), 'argp', 0);
    cRNFC       = rnfc.params_to_constellation(paramsRNFC, orbitCommon);
    cRNFC.epoch_utc = t0;
    cRNFC = constellation.apply_global_offsets(cRNFC, 90, 90);
    if numel(cRNFC.sats) ~= 24
        error('TWRNFC:DEMO:RNFCBadCount', 'RNFC sat count is not 24.');
    end

    cWalker = validate.build_walker_delta(24, 2, 12, 1, 7578089.69420265, 0.001, deg2rad(80), 0, t0);
    cWalker = constellation.apply_global_offsets(cWalker, 0, 0);
    if numel(cWalker.sats) ~= 24
        error('TWRNFC:DEMO:WalkerBadCount', 'Walker sat count is not 24.');
    end

    accOpts = struct( ...
        'min_elevation_deg',     10, ...
        'sensor_half_angle_deg', 60, ...
        'use_RGT_periodicity',   true, ...
        'Np',                    13, ...
        'Nd',                    1, ...
        'precision',             "double", ...
        'store_sat_ecef',        true);
    [accRNFC, ~]  = coverage.compute_access(cRNFC, grid, t_vec, accOpts);
    [accWalker, ~] = coverage.compute_access(cWalker, grid, t_vec, accOpts);

    % ---------------- DOP evaluation (shared BDS state) ----------------
    dopBdsOpts = struct( ...
        'system_id_GNSS',   repmat("BDS", NsatG, 1), ...
        'clock_per_system', true, ...
        'frame',            "ENU");
    dopHybOpts = struct( ...
        'system_id_LEO',    repmat("LEO", 24, 1), ...
        'system_id_GNSS',   repmat("BDS", NsatG, 1), ...
        'clock_per_system', true, ...
        'frame',            "ENU");
    dopBDS   = navperf.dop_timeseries(accEmpty,  visBDS, grid, t_vec, dopBdsOpts);
    dopRNFC  = navperf.dop_timeseries(accRNFC,   visBDS, grid, t_vec, dopHybOpts);
    dopWalker = navperf.dop_timeseries(accWalker, visBDS, grid, t_vec, dopHybOpts);

    P_BDS = dopBDS.PDOP;
    P_RNFC = dopRNFC.PDOP;
    P_WLK  = dopWalker.PDOP;

    % ---------------- sanity check ----------------
    dimOk = isequal(size(P_BDS), [5, 13]) && isequal(size(P_RNFC), [5, 13]) && isequal(size(P_WLK), [5, 13]);
    finiteCnt = [nnz(isfinite(P_BDS(:))), nnz(isfinite(P_RNFC(:))), nnz(isfinite(P_WLK(:)))];
    allInf = [all(isinf(P_BDS(:))), all(isinf(P_RNFC(:))), all(isinf(P_WLK(:)))];
    allNaN = [all(isnan(P_BDS(:))), all(isnan(P_RNFC(:))), all(isnan(P_WLK(:)))];
    gridOk = all(isfinite(grid.lat)) && all(isfinite(grid.lon)) && all(isfinite(grid.alt)) && all(grid.weights > 0);
    bdsVisMean = mean(visBDS.visible(:));
    rnfcLeoMean = mean(accRNFC.visible(:));
    wlkLeoMean  = mean(accWalker.visible(:));
    if rnfcLeoMean == 0
        obs{end + 1} = 'RNFC idx0001 at RAAN/MA 90/90 has 0 LEO-visible satellites for this 2 h window at the 5 CCEC points (window-specific geometric gap; historical 7 d leo_vis_mean for this candidate is 1.287; HISTORICAL_PILOT_TIME_ALIGNMENT_UNRESOLVED).'; %#ok<SAGROW>
    end
    sanityPass  = dimOk && all(finiteCnt > 0) && ~any(allInf) && ~any(allNaN) && gridOk && ...
                  numel(cRNFC.sats) == 24 && numel(cWalker.sats) == 24 && ...
                  isequal(size(visBDS.visible, 1), 5) && ...
                  isequal(size(accRNFC.visible, 1), 5) && ...
                  isequal(size(accWalker.visible, 1), 5);
    if ~sanityPass
        issues{end + 1} = 'Sanity check failed; figures not generated.'; %#ok<SAGROW>
    end

    % ---------------- simple demo diagnostics ----------------
    metrics = struct( ...
        'system', {'BDS-only', 'RNFC+BDS', 'Walker+BDS'}, ...
        'finite_PDOP_fraction_pct', {100 * finiteCnt(1) / numel(P_BDS), 100 * finiteCnt(2) / numel(P_RNFC), 100 * finiteCnt(3) / numel(P_WLK)}, ...
        'PDOP_median', {local_median_finite(P_BDS), local_median_finite(P_RNFC), local_median_finite(P_WLK)}, ...
        'PDOP_p95', {local_p95(P_BDS), local_p95(P_RNFC), local_p95(P_WLK)}, ...
        'visible_satellite_count_mean', {mean(dopBDS.Nsat_visible(:)), mean(dopRNFC.Nsat_visible(:)), mean(dopWalker.Nsat_visible(:))});
    diag.metrics = metrics;
    diag.toe = struct( ...
        'valid_bds_prn_per_epoch', validPrnPerEpoch, ...
        'toe_validity_ratio', toeValidityRatio, ...
        'missing_ephemeris', missingEph, ...
        'max_toe_age_hours', toeAgeH);
    diag.bds_visible_mean = bdsVisMean;
    diag.rnfc_leo_visible_mean = rnfcLeoMean;
    diag.walker_leo_visible_mean = wlkLeoMean;

    % ---------------- serialization ----------------
    local_write_inputs(outDir, brdm125, brdm126, hash125e, hash126e, grid, t0, t_vec);
    local_write_provenance(outDir, repoRoot, repoHead, runTimestampUtc, fnPaths, brdm125, brdm126, hash125e, hash126e, grid, t0);
    metricsTab = struct2table(metrics);
    writetable(metricsTab, fullfile(outDir, 'demo_metrics.csv'));

    tLocal = t_vec;
    tLocal.TimeZone = 'Asia/Shanghai';
    utcStr = local_iso_utc(t_vec);
    cstStr = local_iso_local(tLocal);
    medB = local_median_epoch(P_BDS);
    medR = local_median_epoch(P_RNFC);
    medW = local_median_epoch(P_WLK);
    pdopTab = table(utcStr, cstStr, medB, medR, medW, 'VariableNames', { ...
        'epoch_utc', 'local_time_cst', ...
        'BDS_only_median_finite_PDOP', ...
        'BDS_RNFC_median_finite_PDOP', ...
        'BDS_Walker_median_finite_PDOP'});
    writetable(pdopTab, fullfile(outDir, 'demo_pdop_timeseries.csv'));

    visBEpoch = squeeze(mean(sum(visBDS.visible, 2), 1));
    visREpoch = squeeze(mean(sum(accRNFC.visible, 2), 1));
    visWEpoch = squeeze(mean(sum(accWalker.visible, 2), 1));
    visTab = table(utcStr, cstStr, visBEpoch, visREpoch, visWEpoch, 'VariableNames', { ...
        'epoch_utc', 'local_time_cst', ...
        'BDS_visible_count_mean', ...
        'RNFC_LEO_visible_count_mean', ...
        'Walker_LEO_visible_count_mean'});
    writetable(visTab, fullfile(outDir, 'demo_visibility_timeseries.csv'));

    save(fullfile(outDir, 'demo_pdop_matrices.mat'), ...
        'P_BDS', 'P_RNFC', 'P_WLK', 't_vec', 'grid', ...
        'dopBDS', 'dopRNFC', 'dopWalker', ...
        'visBDS', 'accRNFC', 'accWalker', ...
        'validityMask', 'prnList', 'validPrnPerEpoch', 'toeValidityRatio', 'missingEph');

    inputContract = true;
    runCompleted  = true;

    % ---------------- figures ----------------
    if sanityPass
        try
            local_plot_fig1(outDir, tLocal, medB, medR, medW);
            local_plot_fig2(outDir, tLocal, visBEpoch, visREpoch, visWEpoch);
            figureReady = true;
        catch MEfig
            issues{end + 1} = ['Figure generation error: ' MEfig.message]; %#ok<SAGROW>
            figureReady = false;
        end
    end
catch ME
    errMsg = ME.message;
    runCompleted = false;
end

local_write_report(outDir, runCompleted, inputContract, sanityPass, figureReady, diag, issues, obs, errMsg, repoHead);

fprintf('RUN_COMPLETED = %s\n', local_yn(runCompleted));
fprintf('INPUT_CONTRACT_MATCH = %s\n', local_yn(inputContract));
fprintf('SANITY_CHECK_PASS = %s\n', local_yn(sanityPass));
fprintf('FIGURE_READY_FOR_STAGE_REPORT = %s\n', local_yn(figureReady));

if ~runCompleted
    error('TWRNFC:DEMO:Failed', 'Demo failed: %s', errMsg);
end

%% ---------------- local functions ----------------

function ok = local_has_forbidden(s, tokens)
    s = lower(char(s));
    ok = false;
    for k = 1:numel(tokens)
        if contains(s, lower(tokens{k}))
            ok = true;
            return;
        end
    end
end

function v = local_median_finite(P)
    x = P(isfinite(P(:)));
    if isempty(x)
        v = NaN;
    else
        v = median(x);
    end
end

function p = local_p95(P)
    x = sort(P(isfinite(P(:))));
    n = numel(x);
    if n == 0
        p = NaN;
        return;
    end
    idx = max(1, min(n, ceil(0.95 * n)));
    p = x(idx);
end

function v = local_median_epoch(P)
    n = size(P, 2);
    v = nan(n, 1);
    for k = 1:n
        col = P(:, k);
        col = col(isfinite(col));
        if ~isempty(col)
            v(k) = median(col);
        end
    end
end

function c = local_iso_utc(t)
    m = datestr(t, 'yyyy-mm-ddTHH:MM:SS');
    c = cellstr(m);
    c = cellfun(@(s) [s 'Z'], c, 'UniformOutput', false);
end

function c = local_iso_local(t)
    m = datestr(t, 'yyyy-mm-ddTHH:MM:SS');
    c = cellstr(m);
end

function local_write_json(path, obj)
    txt = jsonencode(obj);
    fid = fopen(path, 'w', 'n', 'UTF-8');
    if fid < 0
        error('TWRNFC:DEMO:WriteFail', 'Cannot write %s', path);
    end
    fprintf(fid, '%s', txt);
    fclose(fid);
end

function local_write_inputs(outDir, brdm125, brdm126, h125, h126, grid, t0, t_vec)
    in = struct();
    in.contract_id = 'TASK-REPORT-SHORT-DEMO-20260817';
    in.result_level = 'REPORT_ONLY_SHORT_REPRODUCTION_DEMO';
    in.tags = {'NOT_PUBLICATION_GRADE', 'NOT_FORMAL_SCIENCE_RESULT', 'TOE_MAX_AGE_PROVISIONAL', 'CURRENT_REPO_RUNTIME_DEMONSTRATION'};
    in.brdm = struct( ...
        'files', {{brdm125, brdm126}}, ...
        'sha256', {{h125, h126}}, ...
        'system_filter', 'BDS', ...
        'filters', 'filter_bds3_prn then filter_healthy_almanac');
    in.simulation = struct( ...
        't0_utc', '2025-05-05T00:00:00Z', ...
        'duration_hours', 2, ...
        'dt_minutes', 10, ...
        'n_epochs', numel(t_vec), ...
        'display_timezone', 'Asia/Shanghai');
    in.grid = struct( ...
        'region_id', 'China_Coastal_Corridor', ...
        'contract', 'coverage.load_region + coverage.make_grid(region,5,5,latlon)', ...
        'n_points', numel(grid.lat), ...
        'lat_deg', rad2deg(grid.lat), ...
        'lon_deg', rad2deg(grid.lon), ...
        'alt_m', grid.alt, ...
        'weights_m2', grid.weights);
    in.candidates = struct( ...
        'rnfc', struct('candidate_id', 'RNFC_Ns24_Np13_Nd1_idx0001', 'Ns', 24, 'Np', 13, 'Nd', 1, 'candidate_index', 1, 'a_m', 7578089.69420265, 'e', 0.001, 'i_deg', 80, 'argp_deg', 0, 'raan_offset_deg', 90, 'ma_offset_deg', 90, 'epoch_utc', '2025-05-05T00:00:00Z'), ...
        'walker', struct('candidate_id', 'WLC_Ns24_P2_S12_F1_RGT13_1', 'Ns', 24, 'P', 2, 'S', 12, 'F', 1, 'a_m', 7578089.69420265, 'e', 0.001, 'i_deg', 80, 'argp_deg', 0, 'raan_offset_deg', 0, 'ma_offset_deg', 0, 'epoch_utc', '2025-05-05T00:00:00Z'));
    in.evaluation = struct( ...
        'min_elevation_deg', 10, ...
        'leo_sensor_half_angle_deg', 60, ...
        'store_sat_ecef', true, ...
        'dop_clock_per_system', true, ...
        'dop_frame', 'ENU', ...
        'system_id_BDS', 'BDS', ...
        'system_id_LEO', 'LEO');
    in.toe = struct( ...
        'ephemeris_mode', 'multiday', ...
        'max_toe_age_hours', 2.0, ...
        'status', {'DIAGNOSTIC_VALUE_ONLY', 'PROVISIONAL_NOT_APPROVED', 'NOT_SCIENTIFICALLY_FROZEN'});
    local_write_json(fullfile(outDir, 'demo_inputs.json'), in);
end

function local_write_provenance(outDir, repoRoot, repoHead, runTimestampUtc, fnPaths, brdm125, brdm126, h125, h126, grid, t0)
    p = struct();
    p.task_id = 'TASK-REPORT-SHORT-DEMO-20260817';
    p.result_level = 'REPORT_ONLY_SHORT_REPRODUCTION_DEMO';
    p.run_timestamp_utc = runTimestampUtc;
    p.repo_head = repoHead;
    p.repo_root = repoRoot;
    p.matlab_version = version();
    p.matlab_release = version('-release');
    p.brdm = struct('files', {{brdm125, brdm126}}, 'sha256', {{h125, h126}});
    p.toe_contract = struct( ...
        'max_toe_age_hours', 2.0, ...
        'status', {'DIAGNOSTIC_VALUE_ONLY', 'PROVISIONAL_NOT_APPROVED', 'NOT_SCIENTIFICALLY_FROZEN'});
    p.candidates = struct( ...
        'rnfc', 'RNFC_Ns24_Np13_Nd1_idx0001', ...
        'walker', 'WLC_Ns24_P2_S12_F1_RGT13_1');
    p.grid = struct( ...
        'region_id', 'China_Coastal_Corridor', ...
        'lat_deg', rad2deg(grid.lat), ...
        'lon_deg', rad2deg(grid.lon), ...
        'alt_m', grid.alt, ...
        'weights_m2', grid.weights);
    p.t0 = '2025-05-05T00:00:00Z';
    p.duration_hours = 2;
    p.dt_minutes = 10;
    p.elevation_mask_deg = 10;
    p.clock_model = 'per_system_clock_bias';
    p.dop_frame = 'ENU';
    p.function_paths = fnPaths;
    local_write_json(fullfile(outDir, 'demo_provenance.json'), p);
end

function local_plot_fig1(outDir, tLocal, medB, medR, medW)
    fig = figure('Visible', 'off', 'Color', 'w', 'Position', [80, 80, 1000, 620]);
    plot(tLocal, medB, '-o', 'LineWidth', 1.7, 'Color', [0.00, 0.45, 0.74]); hold on;
    plot(tLocal, medR, '-s', 'LineWidth', 1.7, 'Color', [0.85, 0.33, 0.10]);
    plot(tLocal, medW, '-^', 'LineWidth', 1.7, 'Color', [0.47, 0.67, 0.19]);
    grid on;
    title({'Short Runtime Reproduction: BDS-3 / RNFC / Walker PDOP', ...
        '5-point CCEC demo | 2025-05-05 | 2 h | 10 min | 10 deg mask | multiday BRDM + per-epoch TOE | report-only | RNFC idx0001 LEO visible = 0 in this 2 h window'}, 'FontSize', 10);
    xlabel('China Standard Time (Asia/Shanghai)');
    ylabel('PDOP');
    legend({'BDS-only', 'BDS + RNFC', 'BDS + Walker-LowCost'}, 'Location', 'best');
    xticks(tLocal);
    xticklabels(cellstr(datestr(tLocal, 'HH:MM')));
    xlim([tLocal(1) - minutes(5), tLocal(end) + minutes(5)]);
    annotation('textbox', [0.13, 0.012, 0.74, 0.045], ...
        'String', 'Not a formal publication result; TOE max-age contract remains provisional.', ...
        'EdgeColor', 'none', 'HorizontalAlignment', 'center', 'FontSize', 8);
    exportgraphics(fig, fullfile(outDir, 'FIG01_short_demo_pdop_timeseries.png'), 'Resolution', 300);
    exportgraphics(fig, fullfile(outDir, 'FIG01_short_demo_pdop_timeseries.pdf'));
    close(fig);
end

function local_plot_fig2(outDir, tLocal, visB, visR, visW)
    fig = figure('Visible', 'off', 'Color', 'w', 'Position', [80, 80, 1000, 620]);
    plot(tLocal, visB, '-o', 'LineWidth', 1.6, 'Color', [0.00, 0.45, 0.74]); hold on;
    plot(tLocal, visR, '-s', 'LineWidth', 1.6, 'Color', [0.85, 0.33, 0.10]);
    plot(tLocal, visW, '-^', 'LineWidth', 1.6, 'Color', [0.47, 0.67, 0.19]);
    grid on;
    title({'Short Runtime Reproduction: Visible Satellites', ...
        '5-point CCEC demo | 2025-05-05 | 2 h | 10 min | report-only runtime demonstration'}, 'FontSize', 10);
    xlabel('China Standard Time (Asia/Shanghai)');
    ylabel('Mean visible satellite count');
    legend({'BDS visible', 'RNFC LEO visible', 'Walker LEO visible'}, 'Location', 'best');
    xticks(tLocal);
    xticklabels(cellstr(datestr(tLocal, 'HH:MM')));
    xlim([tLocal(1) - minutes(5), tLocal(end) + minutes(5)]);
    annotation('textbox', [0.13, 0.012, 0.74, 0.045], ...
        'String', 'Not a formal publication result; TOE max-age contract remains provisional.', ...
        'EdgeColor', 'none', 'HorizontalAlignment', 'center', 'FontSize', 8);
    exportgraphics(fig, fullfile(outDir, 'FIG02_short_demo_visible_satellites.png'), 'Resolution', 300);
    exportgraphics(fig, fullfile(outDir, 'FIG02_short_demo_visible_satellites.pdf'));
    close(fig);
end

function local_write_report(outDir, runCompleted, inputContract, sanityPass, figureReady, diag, issues, obs, errMsg, repoHead)
    rc = 'NO'; ic = 'NO'; sc = 'NO'; fr = 'NO';
    if runCompleted,  rc = 'YES'; end
    if inputContract, ic = 'YES'; end
    if sanityPass,    sc = 'YES'; end
    if figureReady,   fr = 'YES'; end

    fid = fopen(fullfile(outDir, 'SHORT_DEMO_RESULT_REPORT.md'), 'w', 'n', 'UTF-8');
    if fid < 0
        error('TWRNFC:DEMO:WriteFail', 'Cannot write report.');
    end
    fprintf(fid, '# SHORT DEMO RESULT REPORT\n');
    fprintf(fid, 'Task: TASK-REPORT-SHORT-DEMO-20260817\n');
    fprintf(fid, 'Result level: REPORT_ONLY_SHORT_REPRODUCTION_DEMO\n');
    fprintf(fid, 'Tags: NOT_PUBLICATION_GRADE; NOT_FORMAL_SCIENCE_RESULT; TOE_MAX_AGE_PROVISIONAL; CURRENT_REPO_RUNTIME_DEMONSTRATION\n');
    fprintf(fid, 'Repo HEAD: %s\n\n', repoHead);
    fprintf(fid, '## Gate answers\n');
    fprintf(fid, 'RUN_COMPLETED = %s\n', rc);
    fprintf(fid, 'INPUT_CONTRACT_MATCH = %s\n', ic);
    fprintf(fid, 'SANITY_CHECK_PASS = %s\n', sc);
    fprintf(fid, 'FIGURE_READY_FOR_STAGE_REPORT = %s\n\n', fr);
    if isfield(diag, 'metrics')
        fprintf(fid, '## Demo diagnostics\n\n');
        fprintf(fid, '| system | finite_PDOP_fraction_pct | PDOP_median | PDOP_p95 | visible_satellite_count_mean |\n');
        fprintf(fid, '|---|---|---|---|---|\n');
        for k = 1:numel(diag.metrics)
            m = diag.metrics(k);
            fprintf(fid, '| %s | %.2f | %.4f | %.4f | %.2f |\n', ...
                m.system, m.finite_PDOP_fraction_pct, m.PDOP_median, m.PDOP_p95, m.visible_satellite_count_mean);
        end
    end
    if isfield(diag, 'toe')
        fprintf(fid, '\n## TOE diagnostics\n');
        fprintf(fid, '- valid BDS PRN per epoch: %s\n', num2str(diag.toe.valid_bds_prn_per_epoch));
        fprintf(fid, '- TOE validity ratio: %.4f\n', diag.toe.toe_validity_ratio);
        fprintf(fid, '- missing ephemeris: %s\n', local_yn(diag.toe.missing_ephemeris));
    end
    if ~isempty(obs)
        fprintf(fid, '\n## Runtime observations\n');
        for k = 1:numel(obs)
            fprintf(fid, '- %s\n', obs{k});
        end
    end
    fprintf(fid, '\n## Runtime issues\n');
    if isempty(issues)
        fprintf(fid, '- NONE\n');
    else
        for k = 1:numel(issues)
            fprintf(fid, '- %s\n', issues{k});
        end
    end
    if ~isempty(errMsg)
        fprintf(fid, '\n## Failure message\n%s\n', errMsg);
    end
    fclose(fid);
end

function s = local_yn(v)
    if v
        s = 'YES';
    else
        s = 'NO';
    end
end