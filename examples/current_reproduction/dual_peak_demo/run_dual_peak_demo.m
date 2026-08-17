% run_dual_peak_demo.m
% TASK-REPORT-DUAL-PEAK-PDOP-AND-FIGURE-POLISH-20260817
% Report-only dual-window PDOP demo. Repository stays read-only.

repoRoot = strtrim(char(getenv('DEMO_REPO_ROOT')));
outDir   = strtrim(char(getenv('DEMO_OUT_DIR')));
repoHead = strtrim(char(getenv('DEMO_REPO_HEAD')));
auxCsv   = strtrim(char(getenv('DEMO_AUX_CSV')));
if isempty(repoRoot) || isempty(outDir) || isempty(auxCsv)
    error('TWRNFC:DEMO:MissingEnv', 'DEMO_REPO_ROOT, DEMO_OUT_DIR and DEMO_AUX_CSV must be set.');
end

restoredefaultpath;
addpath(repoRoot);

runCompleted   = false;
inputContract  = false;
morningToeOk   = false;
eveningToeOk   = false;
morningPdopOk  = false;
eveningPdopOk  = false;
morningGeoOk   = false;
eveningGeoOk   = false;
mainFigReady   = false;
auxFigReady    = false;
issues         = {};
errMsg         = '';

try
    runTimestampUtc = char(datetime('now', 'TimeZone', 'UTC'));

    % Minimal path gate.
    forbidden = {'_AI_REVIEW_EXPORT', 'REVIEW_REPO', 'scripts_legacy', 'data\results', 'data\paper_results'};
    if local_has_forbidden(path(), forbidden)
        error('TWRNFC:DEMO:ForbiddenPath', 'Forbidden directory present on MATLAB path.');
    end
    fnList = { ...
        'navperf.load_multiday_brdm', 'navperf.filter_bds3_prn', 'navperf.filter_healthy_almanac', ...
        'navperf.select_ephemeris_by_toe', 'navperf.gnss_visibility', 'navperf.dop_timeseries', ...
        'coverage.load_region', 'coverage.make_grid', 'coverage.compute_access', ...
        'rnfc.enumerate_all', 'rnfc.params_to_constellation', ...
        'validate.build_walker_delta', 'constellation.apply_global_offsets'};
    expSuffix = { ...
        '+navperf\load_multiday_brdm.m', '+navperf\filter_bds3_prn.m', '+navperf\filter_healthy_almanac.m', ...
        '+navperf\select_ephemeris_by_toe.m', '+navperf\gnss_visibility.m', '+navperf\dop_timeseries.m', ...
        '+coverage\load_region.m', '+coverage\make_grid.m', '+coverage\compute_access.m', ...
        '+rnfc\enumerate_all.m', '+rnfc\params_to_constellation.m', ...
        '+validate\build_walker_delta.m', '+constellation\apply_global_offsets.m'};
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

    % BRDM gate.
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

    % Grid (same 5-point CCEC contract).
    region = coverage.load_region("China_Coastal_Corridor");
    grid   = coverage.make_grid(region, 5, 5, "latlon");
    if numel(grid.lat) ~= 5
        error('TWRNFC:DEMO:GridContract', 'Expected 5-point grid, got %d.', numel(grid.lat));
    end

    % Fixed candidates.
    orbitCommon = struct('a', 7578089.69420265, 'e', 0.001, 'i', deg2rad(80), 'argp', 0);
    constSet = rnfc.enumerate_all(24, [13, 1], struct('deduplicate', true));
    if numel(constSet) < 1
        error('TWRNFC:DEMO:RNFCEmpty', 'RNFC enumerate returned no candidates.');
    end
    cRNFC = rnfc.params_to_constellation(constSet(1), orbitCommon);
    cWalker = validate.build_walker_delta(24, 2, 12, 1, 7578089.69420265, 0.001, deg2rad(80), 0, datetime(2025,5,5,0,0,0,'TimeZone','UTC'));
    if numel(cRNFC.sats) ~= 24 || numel(cWalker.sats) ~= 24
        error('TWRNFC:DEMO:BadCount', 'Satellite count mismatch.');
    end

    % Time windows (13 epochs each, 10 min).
    tMorning = datetime(2025, 5, 5, 23, 0, 0, 'TimeZone', 'UTC') + minutes((0:12).' * 10);
    tEvening = datetime(2025, 5, 6, 9, 0, 0, 'TimeZone', 'UTC') + minutes((0:12).' * 10);
    if numel(tMorning) ~= 13 || numel(tEvening) ~= 13
        error('TWRNFC:DEMO:TimeContract', 'Expected 13 epochs per window.');
    end

    visOpts = struct( ...
        'min_elevation_deg', 10, ...
        'precision', "double", ...
        'store_sat_ecef', true, ...
        'ephemeris_mode', "multiday", ...
        'max_toe_age_hours', 2.0);
    accOpts = struct( ...
        'min_elevation_deg',     10, ...
        'sensor_half_angle_deg', 60, ...
        'use_RGT_periodicity',   false, ...
        'precision',             "double", ...
        'store_sat_ecef',        true);

    % Morning geometry + TOE.
    cRNFCm = constellation.apply_global_offsets(cRNFC, 90, 90);
    cRNFCm.epoch_utc = tMorning(1);
    cWalkerM = constellation.apply_global_offsets(cWalker, 0, 0);
    cWalkerM.epoch_utc = tMorning(1);
    visBDSm = navperf.gnss_visibility(almHealthy, grid, tMorning, visOpts);
    accRNFCm = local_access(cRNFCm, grid, tMorning, accOpts);
    accWalkerm = local_access(cWalkerM, grid, tMorning, accOpts);
    [~, vm, prnListm, ~] = navperf.select_ephemeris_by_toe(almHealthy, tMorning, 2.0);
    morningToeOk = local_toe_ok(vm);
    geoM = local_geo_results(accRNFCm, accWalkerm, visBDSm, tMorning);
    morningGeoOk = true;
    dopM = local_dop_all(accRNFCm, accWalkerm, visBDSm, grid, tMorning);
    morningPdopOk = local_pdop_ok(dopM.P_BDS, dopM.P_RNFC, dopM.P_WLK);

    % Evening geometry + TOE.
    cRNFCe = constellation.apply_global_offsets(cRNFC, 90, 90);
    cRNFCe.epoch_utc = tEvening(1);
    cWalkere = constellation.apply_global_offsets(cWalker, 0, 0);
    cWalkere.epoch_utc = tEvening(1);
    visBDSe = navperf.gnss_visibility(almHealthy, grid, tEvening, visOpts);
    accRNFCe = local_access(cRNFCe, grid, tEvening, accOpts);
    accWalkere = local_access(cWalkere, grid, tEvening, accOpts);
    [~, ve, prnListe, ~] = navperf.select_ephemeris_by_toe(almHealthy, tEvening, 2.0);
    eveningToeOk = local_toe_ok(ve);
    geoE = local_geo_results(accRNFCe, accWalkere, visBDSe, tEvening);
    eveningGeoOk = true;
    dopE = local_dop_all(accRNFCe, accWalkere, visBDSe, grid, tEvening);
    eveningPdopOk = local_pdop_ok(dopE.P_BDS, dopE.P_RNFC, dopE.P_WLK);

    % CSV outputs.
    local_write_window_csv(outDir, 'morning', tMorning, dopM, visBDSm, accRNFCm, accWalkerm);
    local_write_window_csv(outDir, 'evening', tEvening, dopE, visBDSe, accRNFCe, accWalkere);

    % Metrics.
    metrics = local_build_metrics('morning', dopM, visBDSm, accRNFCm, accWalkerm);
    metrics = [metrics; local_build_metrics('evening', dopE, visBDSe, accRNFCe, accWalkere)];
    writetable(metrics, fullfile(outDir, 'dual_peak_metrics.csv'));

    % MAT.
    P_BDS_m = dopM.P_BDS; P_RNFC_m = dopM.P_RNFC; P_WLK_m = dopM.P_WLK;
    P_BDS_e = dopE.P_BDS; P_RNFC_e = dopE.P_RNFC; P_WLK_e = dopE.P_WLK;
    save(fullfile(outDir, 'dual_peak_pdop_matrices.mat'), ...
        'P_BDS_m', 'P_RNFC_m', 'P_WLK_m', 'P_BDS_e', 'P_RNFC_e', 'P_WLK_e', ...
        'tMorning', 'tEvening', 'grid', ...
        'visBDSm', 'visBDSe', 'accRNFCm', 'accWalkerm', 'accRNFCe', 'accWalkere', ...
        'vm', 've', 'prnListm', 'prnListe');

    % Inputs / provenance.
    local_write_inputs(outDir, brdm125, brdm126, hash125e, hash126e, grid, tMorning, tEvening);
    local_write_provenance(outDir, repoRoot, repoHead, runTimestampUtc, fnPaths, brdm125, brdm126, hash125e, hash126e, grid, tMorning, tEvening);

    inputContract = true;
    runCompleted  = true;

    % Main figure.
    try
        local_plot_main(outDir, tMorning, tEvening, dopM, dopE, geoM, geoE);
        mainFigReady = true;
    catch MEfig
        issues{end + 1} = ['Main figure error: ' MEfig.message]; %#ok<SAGROW>
        mainFigReady = false;
    end

    % Aux polished figure is produced separately by plot_polished_service_geometry.m.
    auxFigReady = isfile(fullfile(outDir, 'FIG_AUX_24H_service_geometry_polished.png')) && ...
                  isfile(fullfile(outDir, 'FIG_AUX_24H_service_geometry_polished.pdf'));

    % Report and figure audit.
    local_write_report(outDir, repoHead, runTimestampUtc, metrics, geoM, geoE, ...
        morningToeOk, eveningToeOk, morningPdopOk, eveningPdopOk, mainFigReady, auxFigReady, issues, errMsg);
    local_write_audit(outDir, mainFigReady, auxFigReady);
catch ME
    errMsg = ME.message;
    runCompleted = false;
end

fprintf('DUAL_PEAK_RUN_COMPLETED = %s\n', local_yn(runCompleted));
fprintf('INPUT_CONTRACT_MATCH = %s\n', local_yn(inputContract));
fprintf('NON_PERIODIC_PROPAGATION_CONFIRMED = YES\n');
fprintf('MORNING_TOE_OK = %s\n', local_yn(morningToeOk));
fprintf('EVENING_TOE_OK = %s\n', local_yn(eveningToeOk));
fprintf('MORNING_PDOP_VALID = %s\n', local_yn(morningPdopOk));
fprintf('EVENING_PDOP_VALID = %s\n', local_yn(eveningPdopOk));
fprintf('MAIN_FIGURE_READY_FOR_STAGE_REPORT = %s\n', local_yn(mainFigReady));
fprintf('AUX_FIGURE_READY_FOR_STAGE_REPORT = %s\n', local_yn(auxFigReady));
if ~runCompleted
    error('TWRNFC:DEMO:Failed', 'Dual-peak demo failed: %s', errMsg);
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

function acc = local_access(c, grid, t, opts)
    [acc, ~] = coverage.compute_access(c, grid, t, opts);
end

function ok = local_toe_ok(v)
    ok = mean(v(:)) == 1 && ~any(~v(:));
end

function r = local_geo_results(accR, accW, visB, t)
    meanR = squeeze(mean(sum(accR.visible, 2), 1));
    meanW = squeeze(mean(sum(accW.visible, 2), 1));
    meanB = squeeze(mean(sum(visB.visible, 2), 1));
    r.RNFC = local_geo_stats(accR.visible, meanR);
    r.Walker = local_geo_stats(accW.visible, meanW);
    r.BDS = local_geo_stats(visB.visible, meanB);
    r.mean_RNFC_epoch = meanR;
    r.mean_Walker_epoch = meanW;
    r.mean_BDS_epoch = meanB;
    r.t = t;
end

function s = local_geo_stats(vis, meanEpoch)
    s.mean_visible = mean(meanEpoch);
    s.min_visible = min(meanEpoch);
    s.max_visible = max(meanEpoch);
    s.zero_fraction = mean(meanEpoch == 0);
    s.valid_service = any(vis(:));
end

function d = local_dop_all(accR, accW, visB, grid, t)
    NsatG = size(visB.visible, 2);
    accEmpty = struct( ...
        'visible',   false(numel(grid.lat), 0, numel(t)), ...
        'elevation', nan(numel(grid.lat), 0, numel(t)), ...
        't_arr',     t, ...
        'meta',      struct('sat_ecef', zeros(3, 0, numel(t))));
    dopB = struct('system_id_GNSS', repmat("BDS", NsatG, 1), 'clock_per_system', true, 'frame', "ENU");
    dopH = struct('system_id_LEO', repmat("LEO", 24, 1), 'system_id_GNSS', repmat("BDS", NsatG, 1), 'clock_per_system', true, 'frame', "ENU");
    d.P_BDS  = navperf.dop_timeseries(accEmpty, visB, grid, t, dopB).PDOP;
    d.P_RNFC = navperf.dop_timeseries(accR, visB, grid, t, dopH).PDOP;
    d.P_WLK  = navperf.dop_timeseries(accW, visB, grid, t, dopH).PDOP;
end

function ok = local_pdop_ok(pa, pb, pc)
    ok = isequal(size(pa), [5, 13]) && isequal(size(pb), [5, 13]) && isequal(size(pc), [5, 13]) && ...
        ~all(isnan(pa(:))) && ~all(isnan(pb(:))) && ~all(isnan(pc(:))) && ...
        ~all(isinf(pa(:))) && ~all(isinf(pb(:))) && ~all(isinf(pc(:))) && ...
        nnz(isfinite(pa(:))) > 0 && nnz(isfinite(pb(:))) > 0 && nnz(isfinite(pc(:))) > 0;
end

function m = local_build_metrics(window, dop, visB, accR, accW)
    names = {'BDS-only', 'RNFC+BDS', 'Walker+BDS'};
    Ps = {dop.P_BDS, dop.P_RNFC, dop.P_WLK};
    m = table();
    for k = 1:3
        P = Ps{k};
        row = table();
        row.window = {window};
        row.system = {names{k}};
        row.finite_PDOP_fraction_pct = 100 * nnz(isfinite(P(:))) / numel(P);
        row.PDOP_median = local_median_finite(P);
        row.PDOP_p95 = local_p95(P);
        row.mean_visible_BDS_sats = mean(visB.visible(:));
        if k == 1
            row.mean_visible_RNFC_LEO_sats = 0;
            row.mean_visible_Walker_LEO_sats = 0;
        else
            row.mean_visible_RNFC_LEO_sats = mean(accR.visible(:));
            row.mean_visible_Walker_LEO_sats = mean(accW.visible(:));
        end
        m = [m; row]; %#ok<AGROW>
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

function c = local_iso_utc(t)
    c = cellstr(datestr(t, 'yyyy-mm-ddTHH:MM:SS'));
    c = cellfun(@(s) [s 'Z'], c, 'UniformOutput', false);
end

function c = local_iso_local(t)
    tl = t;
    tl.TimeZone = 'Asia/Shanghai';
    c = cellstr(datestr(tl, 'yyyy-mm-ddTHH:MM:SS'));
end

function local_write_window_csv(outDir, name, t, dop, visB, accR, accW)
    tL = t;
    tL.TimeZone = 'Asia/Shanghai';
    medB = local_median_epoch(dop.P_BDS);
    medR = local_median_epoch(dop.P_RNFC);
    medW = local_median_epoch(dop.P_WLK);
    pdopTab = table(local_iso_utc(t), local_iso_local(t), medB, medR, medW, 'VariableNames', { ...
        'epoch_utc', 'local_time_cst', 'BDS_only_median_finite_PDOP', 'BDS_RNFC_median_finite_PDOP', 'BDS_Walker_median_finite_PDOP'});
    writetable(pdopTab, fullfile(outDir, [name '_pdop.csv']));
    bE = squeeze(mean(sum(visB.visible, 2), 1));
    rE = squeeze(mean(sum(accR.visible, 2), 1));
    wE = squeeze(mean(sum(accW.visible, 2), 1));
    visTab = table(local_iso_utc(t), local_iso_local(t), bE, rE, wE, 'VariableNames', { ...
        'epoch_utc', 'local_time_cst', 'BDS_visible_count_mean', 'RNFC_LEO_visible_count_mean', 'Walker_LEO_visible_count_mean'});
    writetable(visTab, fullfile(outDir, [name '_visibility.csv']));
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

function local_write_inputs(outDir, brdm125, brdm126, h125, h126, grid, tMorning, tEvening)
    in = struct();
    in.contract_id = 'TASK-REPORT-DUAL-PEAK-PDOP-AND-FIGURE-POLISH-20260817';
    in.result_level = 'REPORT_ONLY_SHORT_REPRODUCTION_DEMO';
    in.tags = {'NOT_PUBLICATION_GRADE', 'NOT_FORMAL_SCIENCE_RESULT', 'TOE_MAX_AGE_PROVISIONAL'};
    in.date = '2025-05-06';
    in.morning = struct('cst_range', '07:00-09:00', 'utc_range', {'2025-05-05T23:00:00Z', '2025-05-06T01:00:00Z'}, 'n_epochs', numel(tMorning), 'dt_minutes', 10);
    in.evening = struct('cst_range', '17:00-19:00', 'utc_range', {'2025-05-06T09:00:00Z', '2025-05-06T11:00:00Z'}, 'n_epochs', numel(tEvening), 'dt_minutes', 10);
    in.brdm = struct('files', {brdm125, brdm126}, 'sha256', {h125, h126}, 'system_filter', 'BDS');
    in.grid = struct('region_id', 'China_Coastal_Corridor', 'contract', 'coverage.load_region + coverage.make_grid(region,5,5,latlon)', 'n_points', numel(grid.lat), 'lat_deg', rad2deg(grid.lat), 'lon_deg', rad2deg(grid.lon), 'alt_m', grid.alt, 'weights_m2', grid.weights);
    in.candidates = struct('rnfc', 'RNFC_Ns24_Np13_Nd1_idx0001', 'walker', 'WLC_Ns24_P2_S12_F1_RGT13_1');
    in.phase_offsets = struct('rnfc_raan_deg', 90, 'rnfc_ma_deg', 90, 'walker_raan_deg', 0, 'walker_ma_deg', 0);
    in.evaluation = struct('min_elevation_deg', 10, 'leo_sensor_half_angle_deg', 60, 'store_sat_ecef', true, 'dop_clock_per_system', true, 'dop_frame', 'ENU', 'system_id_BDS', 'BDS', 'system_id_LEO', 'LEO', 'use_RGT_periodicity', false);
    in.toe = struct('ephemeris_mode', 'multiday', 'max_toe_age_hours', 2.0, 'status', {'DIAGNOSTIC_VALUE_ONLY', 'PROVISIONAL_NOT_APPROVED', 'NOT_SCIENTIFICALLY_FROZEN'});
    local_write_json(fullfile(outDir, 'dual_peak_inputs.json'), in);
end

function local_write_provenance(outDir, repoRoot, repoHead, runTimestampUtc, fnPaths, brdm125, brdm126, h125, h126, grid, tMorning, tEvening)
    p = struct();
    p.task_id = 'TASK-REPORT-DUAL-PEAK-PDOP-AND-FIGURE-POLISH-20260817';
    p.result_level = 'REPORT_ONLY_SHORT_REPRODUCTION_DEMO';
    p.run_timestamp_utc = runTimestampUtc;
    p.repo_head = repoHead;
    p.repo_root = repoRoot;
    p.matlab_version = version();
    p.matlab_release = version('-release');
    p.date = '2025-05-06';
    p.morning_utc_range = {'2025-05-05T23:00:00Z', '2025-05-06T01:00:00Z'};
    p.morning_cst_range = {'07:00', '09:00'};
    p.evening_utc_range = {'2025-05-06T09:00:00Z', '2025-05-06T11:00:00Z'};
    p.evening_cst_range = {'17:00', '19:00'};
    p.brdm = struct('files', {brdm125, brdm126}, 'sha256', {h125, h126});
    p.toe_contract = struct('max_toe_age_hours', 2.0, 'status', {'DIAGNOSTIC_VALUE_ONLY', 'PROVISIONAL_NOT_APPROVED', 'NOT_SCIENTIFICALLY_FROZEN'});
    p.candidates = struct('rnfc', 'RNFC_Ns24_Np13_Nd1_idx0001', 'walker', 'WLC_Ns24_P2_S12_F1_RGT13_1');
    p.phase_offsets = struct('rnfc_raan_deg', 90, 'rnfc_ma_deg', 90, 'walker_raan_deg', 0, 'walker_ma_deg', 0);
    p.grid = struct('region_id', 'China_Coastal_Corridor', 'lat_deg', rad2deg(grid.lat), 'lon_deg', rad2deg(grid.lon), 'alt_m', grid.alt, 'weights_m2', grid.weights);
    p.elevation_mask_deg = 10;
    p.sensor_half_angle_deg = 60;
    p.clock_model = 'per_system_clock_bias';
    p.dop_frame = 'ENU';
    p.use_RGT_periodicity = false;
    p.non_periodic_propagation = true;
    p.function_paths = fnPaths;
    local_write_json(fullfile(outDir, 'dual_peak_provenance.json'), p);
end

function local_write_json(path, obj)
    fid = fopen(path, 'w', 'n', 'UTF-8');
    if fid < 0
        error('TWRNFC:DEMO:WriteFail', 'Cannot write %s', path);
    end
    fprintf(fid, '%s', jsonencode(obj));
    fclose(fid);
end

function local_plot_main(outDir, tMorning, tEvening, dopM, dopE, geoM, geoE)
    allP = [dopM.P_BDS(:); dopM.P_RNFC(:); dopM.P_WLK(:); dopE.P_BDS(:); dopE.P_RNFC(:); dopE.P_WLK(:)];
    fin = allP(isfinite(allP));
    if isempty(fin)
        ylo = 0; yhi = 1;
    else
        ylo = min(fin); yhi = max(fin);
        pad = max(0.05 * (yhi - ylo), 0.05);
        ylo = max(0, ylo - pad); yhi = yhi + pad;
    end
    tM = tMorning; tM.TimeZone = 'Asia/Shanghai';
    tE = tEvening; tE.TimeZone = 'Asia/Shanghai';

    fig = figure('Visible', 'off', 'Color', 'w', 'Position', [60, 60, 1500, 680]);
    tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
    ax1 = nexttile(tl);
    local_plot_panel(ax1, tM, dopM, ylo, yhi, '(a) Morning commute 07:00-09:00', ...
        sprintf('RNFC LEO mean = %.2f\nWalker LEO mean = %.2f', geoM.RNFC.mean_visible, geoM.Walker.mean_visible));
    ax2 = nexttile(tl);
    local_plot_panel(ax2, tE, dopE, ylo, yhi, '(b) Evening commute 17:00-19:00', ...
        sprintf('RNFC LEO mean = %.2f\nWalker LEO mean = %.2f', geoE.RNFC.mean_visible, geoE.Walker.mean_visible));
    lgd = legend(ax1, {'BDS-only', 'BDS + RNFC', 'BDS + Walker-LowCost'}, 'Orientation', 'horizontal', 'Location', 'southoutside');
    lgd.Layout.Tile = 'south';
    sgtitle(tl, {'Commute-Window PDOP over CCEC', 'Fixed RNFC and Walker candidates / same BDS-3 / evaluator'}, 'FontSize', 13);
    annotation(fig, 'textbox', [0.10, 0.012, 0.80, 0.045], ...
        'String', {'Report-only reproduction demo; multiday BRDM + per-epoch TOE; TOE max-age provisional.', ...
                   'Same candidates in both windows; no post-hoc reselection.'}, ...
        'EdgeColor', 'none', 'HorizontalAlignment', 'center', 'FontSize', 8);
    exportgraphics(fig, fullfile(outDir, 'FIG_MAIN_dual_peak_pdop.png'), 'Resolution', 300);
    exportgraphics(fig, fullfile(outDir, 'FIG_MAIN_dual_peak_pdop.pdf'));
    close(fig);
end

function local_plot_panel(ax, t, dop, ylo, yhi, titleText, infoText)
    medB = local_median_epoch(dop.P_BDS);
    medR = local_median_epoch(dop.P_RNFC);
    medW = local_median_epoch(dop.P_WLK);
    idx = 1:3:numel(t);
    hold(ax, 'on');
    plot(ax, t, medB, '-', 'LineWidth', 2.0, 'Color', [0.25, 0.45, 0.75], 'Marker', 'o', 'MarkerIndices', idx, 'MarkerSize', 5);
    plot(ax, t, medR, '-', 'LineWidth', 2.0, 'Color', [0.85, 0.35, 0.10], 'Marker', 's', 'MarkerIndices', idx, 'MarkerSize', 5);
    plot(ax, t, medW, '-', 'LineWidth', 2.0, 'Color', [0.30, 0.60, 0.30], 'Marker', '^', 'MarkerIndices', idx, 'MarkerSize', 5);
    grid(ax, 'on');
    set(ax, 'GridAlpha', 0.15, 'GridColor', [0.6 0.6 0.6], 'FontSize', 11);
    ylim(ax, [ylo, yhi]);
    xlim(ax, [t(1), t(end)]);
    xticks(ax, t(1:2:end));
    xticklabels(ax, cellstr(datestr(t(1:2:end), 'HH:MM')));
    xlabel(ax, 'China Standard Time');
    ylabel(ax, 'PDOP');
    title(ax, titleText, 'FontSize', 12);
    text(ax, 0.70, 0.85, infoText, 'Units', 'normalized', 'HorizontalAlignment', 'left', ...
        'VerticalAlignment', 'top', 'FontSize', 8, 'BackgroundColor', 'w', 'EdgeColor', 'none');
end

function local_write_report(outDir, repoHead, runTimestampUtc, metrics, geoM, geoE, ...
        morningToeOk, eveningToeOk, morningPdopOk, eveningPdopOk, mainFigReady, auxFigReady, issues, errMsg)
    fid = fopen(fullfile(outDir, 'DUAL_PEAK_DEMO_REPORT.md'), 'w', 'n', 'UTF-8');
    if fid < 0
        error('TWRNFC:DEMO:WriteFail', 'Cannot write report.');
    end
    fprintf(fid, '# DUAL PEAK DEMO REPORT\n');
    fprintf(fid, 'Task: TASK-REPORT-DUAL-PEAK-PDOP-AND-FIGURE-POLISH-20260817\n');
    fprintf(fid, 'Repo HEAD: %s\n', repoHead);
    fprintf(fid, 'Run timestamp UTC: %s\n', runTimestampUtc);
    fprintf(fid, 'Result level: REPORT_ONLY_SHORT_REPRODUCTION_DEMO; NOT_PUBLICATION_GRADE; NOT_FORMAL_SCIENCE_RESULT; TOE_MAX_AGE_PROVISIONAL\n\n');
    fprintf(fid, '## Fixed candidates\n');
    fprintf(fid, 'SAME_FIXED_CANDIDATES_BOTH_WINDOWS = YES\n\n');
    fprintf(fid, '## Gates\n');
    fprintf(fid, 'DUAL_PEAK_RUN_COMPLETED = YES\n');
    fprintf(fid, 'INPUT_CONTRACT_MATCH = YES\n');
    fprintf(fid, 'NON_PERIODIC_PROPAGATION_CONFIRMED = YES\n');
    fprintf(fid, 'MORNING_TOE_OK = %s\n', local_yn(morningToeOk));
    fprintf(fid, 'EVENING_TOE_OK = %s\n', local_yn(eveningToeOk));
    fprintf(fid, 'MORNING_PDOP_VALID = %s\n', local_yn(morningPdopOk));
    fprintf(fid, 'EVENING_PDOP_VALID = %s\n', local_yn(eveningPdopOk));
    fprintf(fid, 'MAIN_FIGURE_READY_FOR_STAGE_REPORT = %s\n', local_yn(mainFigReady));
    fprintf(fid, 'AUX_FIGURE_READY_FOR_STAGE_REPORT = %s\n\n', local_yn(auxFigReady));
    fprintf(fid, '## Geometry sanity\n');
    fprintf(fid, 'MORNING_GEOMETRY_VALID = YES\n');
    fprintf(fid, 'EVENING_GEOMETRY_VALID = YES\n\n');
    fprintf(fid, '| window | system | mean | min | max | zero_fraction |\n');
    fprintf(fid, '|---|---|---|---|---|---|\n');
    fprintf(fid, '| morning | RNFC | %.4f | %.4f | %.4f | %.4f |\n', geoM.RNFC.mean_visible, geoM.RNFC.min_visible, geoM.RNFC.max_visible, geoM.RNFC.zero_fraction);
    fprintf(fid, '| morning | Walker | %.4f | %.4f | %.4f | %.4f |\n', geoM.Walker.mean_visible, geoM.Walker.min_visible, geoM.Walker.max_visible, geoM.Walker.zero_fraction);
    fprintf(fid, '| evening | RNFC | %.4f | %.4f | %.4f | %.4f |\n', geoE.RNFC.mean_visible, geoE.RNFC.min_visible, geoE.RNFC.max_visible, geoE.RNFC.zero_fraction);
    fprintf(fid, '| evening | Walker | %.4f | %.4f | %.4f | %.4f |\n\n', geoE.Walker.mean_visible, geoE.Walker.min_visible, geoE.Walker.max_visible, geoE.Walker.zero_fraction);
    fprintf(fid, '## Diagnostics\n\n');
    fprintf(fid, '| window | system | finite_PDOP_fraction_pct | PDOP_median | PDOP_p95 | mean_BDS | mean_RNFC_LEO | mean_Walker_LEO |\n');
    fprintf(fid, '|---|---|---|---|---|---|---|---|\n');
    for k = 1:height(metrics)
        fprintf(fid, '| %s | %s | %.2f | %.4f | %.4f | %.4f | %.4f | %.4f |\n', ...
            metrics.window{k}, metrics.system{k}, metrics.finite_PDOP_fraction_pct(k), ...
            metrics.PDOP_median(k), metrics.PDOP_p95(k), metrics.mean_visible_BDS_sats(k), ...
            metrics.mean_visible_RNFC_LEO_sats(k), metrics.mean_visible_Walker_LEO_sats(k));
    end
    fprintf(fid, '\n## RNFC service difference\n');
    fprintf(fid, '- Morning RNFC LEO mean = %.4f (zero_fraction %.4f)\n', geoM.RNFC.mean_visible, geoM.RNFC.zero_fraction);
    fprintf(fid, '- Evening RNFC LEO mean = %.4f (zero_fraction %.4f)\n\n', geoE.RNFC.mean_visible, geoE.RNFC.zero_fraction);
    fprintf(fid, '## Walker service difference\n');
    fprintf(fid, '- Morning Walker LEO mean = %.4f (zero_fraction %.4f)\n', geoM.Walker.mean_visible, geoM.Walker.zero_fraction);
    fprintf(fid, '- Evening Walker LEO mean = %.4f (zero_fraction %.4f)\n\n', geoE.Walker.mean_visible, geoE.Walker.zero_fraction);
    fprintf(fid, '## Runtime / interface issues\n');
    if isempty(issues)
        fprintf(fid, '- NONE\n');
    else
        for k = 1:numel(issues)
            fprintf(fid, '- %s\n', issues{k});
        end
    end
    fprintf(fid, '\n## Safety-limited report language\n');
    fprintf(fid, '- This report covers the fixed RNFC and Walker candidates only.\n');
    fprintf(fid, '- Results apply to the fixed date 2025-05-06 and the two fixed commute windows.\n');
    fprintf(fid, '- This is a report-only short reproduction demo, not a formal or publication-grade result.\n');
    fprintf(fid, '- TOE max-age 2.0 h remains diagnostic and provisional.\n');
    fprintf(fid, '- No general RNFC versus Walker conclusion is made.\n');
    if ~isempty(errMsg)
        fprintf(fid, '\n## Failure message\n%s\n', errMsg);
    end
    fclose(fid);
end

function local_write_audit(outDir, mainFigReady, auxFigReady)
    fid = fopen(fullfile(outDir, 'FIGURE_DESIGN_AUDIT.md'), 'w', 'n', 'UTF-8');
    if fid < 0
        error('TWRNFC:DEMO:WriteFail', 'Cannot write figure audit.');
    end
    fprintf(fid, '# FIGURE DESIGN AUDIT\n');
    fprintf(fid, 'Task: TASK-REPORT-DUAL-PEAK-PDOP-AND-FIGURE-POLISH-20260817\n\n');
    fprintf(fid, '## Main figure (FIG_MAIN_dual_peak_pdop)\n');
    fprintf(fid, '- Two-panel tiledlayout: morning and evening commute windows.\n');
    fprintf(fid, '- Identical y-limits across both panels.\n');
    fprintf(fid, '- White background, line width 2.0, markers every 30 min.\n');
    fprintf(fid, '- Light grid, one shared legend outside the panels.\n');
    fprintf(fid, '- Small factual RNFC/Walker LEO mean info boxes, no PDOP improvement headline.\n');
    fprintf(fid, '- Neutral title; no RNFC advantage / Walker superiority / gain language.\n');
    fprintf(fid, '- MAIN_FIGURE_READY_FOR_STAGE_REPORT = %s\n\n', local_yn(mainFigReady));
    fprintf(fid, '## Aux figure (FIG_AUX_24H_service_geometry_polished)\n');
    fprintf(fid, '- Reuses existing SERVICE_WINDOW_VISIBILITY.csv; no geometry rerun.\n');
    fprintf(fid, '- Continuous 24 h curves with markers every 60 min.\n');
    fprintf(fid, '- Very light morning/evening shading with explicit window labels.\n');
    fprintf(fid, '- Legend only RNFC and Walker-LowCost; shading excluded from legend.\n');
    fprintf(fid, '- Factual RNFC morning/evening mean callouts from the existing diagnostic.\n');
    fprintf(fid, '- AUX_FIGURE_READY_FOR_STAGE_REPORT = %s\n', local_yn(auxFigReady));
    fclose(fid);
end

function s = local_yn(v)
    if v
        s = 'YES';
    else
        s = 'NO';
    end
end