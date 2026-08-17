%% S09A2_geometry_prescreen.m
% Phase 9A2: geometry-only LEO access pre-screen (no BRDM load, no DOP/PDOP).
%
%   Reads Phase 9C-0 job/candidate tables; family-balanced job execution;
%   writes pass_geometry / diagnostic_only / reject_geometry statuses.

function S09A2_geometry_prescreen %#ok<DEFNU>

root = fileparts(fileparts(mfilename('fullpath')));
cd(root);
if isempty(getenv('S09A2_PRESERVE_MATLAB_PATH'))
    restoredefaultpath;
end
setup_paths();
addpath(fullfile(root, 'scripts_paper', 'paper_utils'));
rehash toolboxcache;

fprintf('S09A2_geometry_prescreen: Phase 9A2 geometry-only access pre-screen\n');

%% --- Config ---
defaultPhase9c0RunId = 'v29_s09c0_materialization_20260519T154909Z';
defaultMaxJobs = 240;
smokeMode = local_env_flag('S09A2_SMOKE');
if smokeMode
    defaultMaxJobs = 8;
end

maxJobs = local_env_double('S09A2_MAX_JOBS', defaultMaxJobs);
if local_env_flag('S09A2_RUN_ALL_JOBS')
    maxJobs = inf;
end

gridMode = lower(string(strtrim(getenv('S09A2_GRID_MODE'))));
if strlength(gridMode) == 0
    gridMode = "pilot_7x7";
    if smokeMode
        gridMode = "pilot_3x3";
    end
end

dtMin = local_env_double('S09A2_DT_MIN', 5);
durationDays = local_env_double('S09A2_DURATION_DAYS', 1);
if smokeMode
    dtMin = local_env_double('S09A2_DT_MIN', 60);
    durationDays = 1;
end
Nt = max(2, floor(durationDays * 24 * 60 / dtMin) + 1);
tStartUtc = datetime(2025, 5, 5, 0, 0, 0, 'TimeZone', 'UTC');
minElevDeg = 10;
maskId = "open_sky_10deg";
gridId = char(gridMode);
timeGridId = sprintf('pilot_%dd_%dmin_%dep', durationDays, dtMin, Nt);

runId = string(strtrim(getenv('PAPER_RUN_ID')));
if strlength(runId) == 0
    ts = datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd''T''HHmmss''Z');
    runId = "v29_s09a2_geometry_prescreen_" + replace(string(ts), ":", "");
end
resultLevel = "geometry_only";
dataAssetId = string(strtrim(getenv('PAPER_DATA_ASSET_ID')));
if strlength(dataAssetId) == 0
    dataAssetId = "geometry_only_no_brdm";
end

runRoot = fullfile(root, 'data', 'paper_results', char(runId));
if ~isfolder(runRoot)
    mkdir(runRoot);
end
logPath = fullfile(runRoot, 's09a2_terminal.log');
diary(logPath);
diary on;
cDiary = onCleanup(@() diary('off'));

%% --- Resolve inputs ---
[jobsPath, candRnfcPath, candWalkerPath, phase9c0RunId, phase9c0Dir] = ...
    local_resolve_job_inputs(root);
designMatrixPath = local_resolve_design_matrix_path(root, phase9c0Dir);

TjobsAll = local_read_csv(jobsPath);
if ismember('run_mode', TjobsAll.Properties.VariableNames)
    rm = lower(string(TjobsAll.run_mode));
    TjobsAll = TjobsAll(rm == "geometry_only", :);
end
TrnfcPool = local_read_csv(candRnfcPath);
TwalkerPool = local_read_csv(candWalkerPath);
nJobsAvailable = height(TjobsAll);

[Tsel, selReason, selMeta] = local_select_jobs_balanced(TjobsAll, maxJobs);
Tsel.selection_reason = selReason;
nJobsSelected = height(Tsel);
familyComparisonEnabled = selMeta.family_comparison_enabled;
imbalanceRatio = selMeta.imbalance_ratio;

[grid, region, gridMeta] = local_build_grid_and_region(root, gridMode);
t_arr = tStartUtc + minutes((0:Nt - 1).' * dtMin);
t_arr.TimeZone = 'UTC';

peakSpec = struct('tz', "Asia/Shanghai", 'intervals', {{[7, 9], [17, 19]}});
events = commute.peak_events(t_arr, peakSpec);
morningMask = false(Nt, 1);
eveningMask = false(Nt, 1);
for k = 1:height(events)
    if events.event_type(k) == "morning"
        morningMask = morningMask | events.mask{k};
    elseif events.event_type(k) == "evening"
        eveningMask = eveningMask | events.mask{k};
    end
end

rnfcMap = local_pool_map(TrnfcPool);
walkerMap = local_pool_map(TwalkerPool);

resultRows = cell(nJobsSelected, 1);
nValid = 0;
nFailed = 0;
fprintf('  executing %d / %d geometry jobs (max_jobs=%s)\n', nJobsSelected, nJobsAvailable, ...
    local_fmt_max_jobs(maxJobs));

for j = 1:nJobsSelected
    job = Tsel(j, :);
    try
        row = local_run_one_job(job, rnfcMap, walkerMap, grid, t_arr, ...
            morningMask, eveningMask, tStartUtc, minElevDeg, resultLevel, familyComparisonEnabled);
        nValid = nValid + 1;
    catch ME
        row = local_blank_row(job, resultLevel);
        row.valid_epoch_ratio = 0;
        row.nan_inf_ratio = 1;
        row.screen_status = "reject_geometry";
        row.screen_reason = char(string(ME.identifier) + ": " + string(ME.message));
        nFailed = nFailed + 1;
    end
    resultRows{j} = row;
    if mod(j, max(1, floor(nJobsSelected / 10))) == 0 || j == nJobsSelected
        fprintf('    progress %d/%d\n', j, nJobsSelected);
    end
end

Tresults = struct2table([resultRows{:}]', 'AsArray', true);
Tresults = local_coerce_results_table(Tresults);

nPass = sum(string(Tresults.screen_status) == "pass_geometry");
nDiag = sum(string(Tresults.screen_status) == "diagnostic_only");
nReject = sum(string(Tresults.screen_status) == "reject_geometry");

%% --- Write outputs ---
writetable(Tsel, fullfile(runRoot, 'selected_jobs.csv'));
writetable(Tresults, fullfile(runRoot, 'geometry_prescreen_results.csv'));
local_write_json(fullfile(runRoot, 'selected_jobs.json'), table2struct(Tsel));
local_write_json(fullfile(runRoot, 'geometry_prescreen_results.json'), table2struct(Tresults));

summaryJson = local_build_summary_json(runId, resultLevel, dataAssetId, ...
    jobsPath, candRnfcPath, designMatrixPath, phase9c0RunId, ...
    nJobsAvailable, nJobsSelected, nValid, nFailed, selMeta, ...
    familyComparisonEnabled, imbalanceRatio, gridMeta, gridId, timeGridId, maskId, ...
    Nt, dtMin, tStartUtc, nPass, nDiag, nReject, Tresults, smokeMode);

local_write_json(fullfile(runRoot, 'geometry_prescreen_summary.json'), summaryJson);
local_write_report_md(fullfile(runRoot, 'geometry_prescreen_report.md'), summaryJson, Tresults, gridMeta);

manifest = struct( ...
    'run_id', char(runId), ...
    'script_name', 'scripts_paper/S09A2_geometry_prescreen.m', ...
    'pipeline_entry', 'scripts_paper/S09A2_geometry_prescreen.m', ...
    'result_level', char(resultLevel), ...
    'authorization_status', 'pilot_or_geometry_only_authorized', ...
    'official', false, ...
    'publication_grade', false, ...
    'data_asset_id', char(dataAssetId), ...
    'grid_id', gridId, ...
    'time_grid_id', timeGridId, ...
    'mask_id', char(maskId), ...
    'evaluator_version', char(navperf.dop_evaluator_version()), ...
    'parser_version', 'not_used_no_brdm_load', ...
    'bds_parser_version', 'not_used_no_brdm_load', ...
    'source_candidate_catalog', char(candRnfcPath), ...
    'source_job_table', char(jobsPath), ...
    'source_design_matrix', char(designMatrixPath), ...
    'selected_jobs_total', nJobsSelected, ...
    'selected_jobs_by_family', selMeta.selected_by_family, ...
    'imbalance_ratio', imbalanceRatio, ...
    'family_comparison_enabled', familyComparisonEnabled, ...
    'dop_computed', false, ...
    'pdop_computed', false, ...
    'terminal_log_path', logPath, ...
    'clock_model', struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true), ...
    'constellation_type', 'geometry_prescreen_leo_access', ...
    'forbidden_inputs_used', {{}}, ...
    'legacy_inputs_used', {{}}, ...
    'metrics', struct( ...
        'n_jobs_available', nJobsAvailable, ...
        'n_jobs_selected', nJobsSelected, ...
        'n_jobs_valid', nValid, ...
        'n_jobs_failed', nFailed, ...
        'pass_geometry_count', nPass, ...
        'diagnostic_only_count', nDiag, ...
        'reject_geometry_count', nReject));

write_result_manifest(manifest, root);

fprintf('S09A2 done: run_id=%s\n', char(runId));
fprintf('  selected=%d pass=%d diagnostic=%d reject=%d imbalance=%.2f family_cmp=%d\n', ...
    nJobsSelected, nPass, nDiag, nReject, imbalanceRatio, familyComparisonEnabled);

end

%% --- Input resolution ---

function [jobsPath, rnfcPath, walkerPath, runId, runDir] = local_resolve_job_inputs(root)
jobsPath = string(strtrim(getenv('PHASE_SCAN_JOBS_PATH')));
if strlength(jobsPath) == 0
    jobsPath = string(strtrim(getenv('S09A2_PHASE_SCAN_JOBS_PATH')));
end
rnfcPath = string(strtrim(getenv('S09A2_CANDIDATE_CATALOG_RNFC_PATH')));
walkerPath = string(strtrim(getenv('S09A2_CANDIDATE_CATALOG_WALKER_PATH')));

runId = string(strtrim(getenv('PHASE9C0_RUN_ID')));
runDir = string(strtrim(getenv('PHASE9C0_RUN_DIR')));

if strlength(jobsPath) == 0 || strlength(rnfcPath) == 0
    if strlength(runId) == 0
        runId = local_find_latest_phase9c0_run_id(root);
    end
    if strlength(runDir) == 0
        runDir = fullfile(root, 'data', 'paper_results', char(runId));
    end
    if strlength(jobsPath) == 0
        jobsPath = fullfile(runDir, 'phase9c0_phase_scan_jobs_smoke90.csv');
    end
    if strlength(rnfcPath) == 0
        rnfcPath = fullfile(runDir, 'phase9c0_rnfc_candidate_pool.csv');
    end
    if strlength(walkerPath) == 0
        walkerPath = fullfile(runDir, 'phase9c0_walker_candidate_pool.csv');
    end
end

if ~isfile(jobsPath)
    error('TWRNFC:paper:S09A2MissingInput', 'Job table not found: %s', jobsPath);
end
if ~isfile(rnfcPath)
    error('TWRNFC:paper:S09A2MissingInput', 'RNFC pool not found: %s', rnfcPath);
end
if ~isfile(walkerPath)
    error('TWRNFC:paper:S09A2MissingInput', 'Walker pool not found: %s', walkerPath);
end
end

function runId = local_find_latest_phase9c0_run_id(root)
base = fullfile(root, 'data', 'paper_results');
d = dir(base);
runId = "v29_s09c0_materialization_20260519T154909Z";
bestT = datetime(1900, 1, 1, 'TimeZone', 'UTC');
for k = 1:numel(d)
    if ~d(k).isdir || ismember(d(k).name, {'.', '..', 'RUN_TEMPLATE'})
        continue
    end
    cand = fullfile(base, d(k).name, 'phase9c0_phase_scan_jobs_smoke90.csv');
    if isfile(cand)
        if d(k).datenum > datenum(bestT)
            bestT = datetime(d(k).datenum, 'ConvertFrom', 'datenum', 'TimeZone', 'UTC');
            runId = string(d(k).name);
        end
    end
end
end

function p = local_resolve_design_matrix_path(root, phase9c0Dir)
p = string(strtrim(getenv('S09A2_DESIGN_MATRIX_PATH')));
if strlength(p) > 0
    p = char(p);
    return
end
summaryPath = fullfile(phase9c0Dir, 'phase9c0_candidate_pool_summary.json');
if isfile(summaryPath)
    s = jsondecode(fileread(summaryPath));
    if isfield(s, 'source_phase9b_run_dir')
        p = char(s.source_phase9b_run_dir);
        return
    end
end
p = char(fullfile(root, 'data', 'paper_results', 'v29_s09b_design_matrix_20260519T154909Z'));
end

%% --- Job selection (family-balanced) ---

function [Tsel, reasons, meta] = local_select_jobs_balanced(Tjobs, maxJobs)
Tjobs = local_sort_jobs_deterministic(Tjobs);
fam = string(Tjobs.constellation_family);
rnfcRows = find(fam == "RNFC");
walkerRows = find(fam == "Walker-LowCost" | fam == "Walker");

if isinf(maxJobs)
    cap = height(Tjobs);
else
    cap = floor(maxJobs);
end
nRnfcCap = floor(cap / 2);
nWalkerCap = cap - nRnfcCap;
pickR = rnfcRows(1:min(nRnfcCap, numel(rnfcRows)));
pickW = walkerRows(1:min(nWalkerCap, numel(walkerRows)));
selectedIdx = local_interleave_rows(pickR, pickW, cap);
reasons = strings(numel(selectedIdx), 1);
for k = 1:numel(selectedIdx)
    if ismember(selectedIdx(k), pickR)
        reasons(k) = "family_balanced_rnfc";
    elseif ismember(selectedIdx(k), pickW)
        reasons(k) = "family_balanced_walker";
    else
        reasons(k) = "deterministic_fill";
    end
end
if numel(selectedIdx) < cap
    remaining = setdiff((1:height(Tjobs)).', selectedIdx, 'stable');
    need = cap - numel(selectedIdx);
    if need > 0
        extra = remaining(1:min(need, numel(remaining)));
        selectedIdx = [selectedIdx; extra(:)];
        reasons = [reasons; repmat("deterministic_fill", numel(extra), 1)];
    end
end
Tsel = Tjobs(selectedIdx, :);
meta = local_selection_meta(Tsel);
end

function idx = local_interleave_rows(pickR, pickW, cap)
idx = zeros(0, 1);
ir = 1;
iw = 1;
while numel(idx) < cap && (ir <= numel(pickR) || iw <= numel(pickW))
    if ir <= numel(pickR)
        idx(end + 1, 1) = pickR(ir); %#ok<AGROW>
        ir = ir + 1;
        if numel(idx) >= cap, break; end
    end
    if iw <= numel(pickW)
        idx(end + 1, 1) = pickW(iw); %#ok<AGROW>
        iw = iw + 1;
    end
end
end

function meta = local_selection_meta(Tsel)
fam = string(Tsel.constellation_family);
nR = sum(fam == "RNFC");
nW = sum(fam == "Walker-LowCost" | fam == "Walker");
meta.selected_by_family = struct('RNFC', nR, 'Walker_LowCost', nW);
if min(nR, nW) > 0
    meta.imbalance_ratio = max(nR, nW) / min(nR, nW);
else
    meta.imbalance_ratio = inf;
end
meta.family_comparison_enabled = isfinite(meta.imbalance_ratio) && meta.imbalance_ratio <= 2.0;
end

function T = local_sort_jobs_deterministic(T)
T = sortrows(T, {'constellation_family', 'design_id', 'candidate_id', 'phase_grid_id'});
end

%% --- Grid ---

function [grid, region, meta] = local_build_grid_and_region(root, gridMode) %#ok<INUSD>
meta = struct('grid_mode', char(gridMode), 'used_fallback', false, ...
    'region_name', '', 'n_grid_points', 0, 'corridor_proxy', 'all_grid');
region = struct('type', 'lat_band', 'name', "pilot_lat_band", 'lat_range', [18, 50]);
if gridMode == "pilot_3x3"
    latDeg = linspace(18, 50, 3);
    lonDeg = linspace(95, 125, 3);
    meta.used_fallback = true;
elseif gridMode == "pilot_7x7"
    latDeg = linspace(18, 50, 7);
    lonDeg = linspace(95, 125, 7);
    meta.used_fallback = true;
else
    try
        region = coverage.load_region("China_Coastal_Corridor");
        grid = coverage.make_grid(region, 5, 5, "latlon");
        meta.region_name = char(region.name);
        meta.used_fallback = false;
        meta.n_grid_points = numel(grid.lat);
        return
    catch
        latDeg = linspace(18, 50, 7);
        lonDeg = linspace(95, 125, 7);
        meta.used_fallback = true;
    end
end
[LonG, LatG] = meshgrid(lonDeg, latDeg);
grid = struct('lat', deg2rad(LatG(:)), 'lon', deg2rad(LonG(:)), ...
    'alt', zeros(numel(LatG), 1), 'weights', ones(numel(LatG), 1));
meta.region_name = 'pilot_lat_band_fallback';
meta.n_grid_points = numel(grid.lat);
end

%% --- Per-job execution ---

function row = local_run_one_job(job, rnfcMap, walkerMap, grid, t_arr, ...
    morningMask, eveningMask, tStartUtc, minElevDeg, resultLevel, familyCmpEnabled)

row = local_blank_row(job, resultLevel);
cid = char(string(job.candidate_id));
fam = string(job.constellation_family);
row.family = fam;
row.subfamily = string(job.source_design_id);

if fam == "RNFC"
    poolRow = rnfcMap(cid);
    Ns = poolRow.Ns;
    Np = poolRow.Np;
    Nd = poolRow.Nd;
    idx = poolRow.rnfc_candidate_index;
    orbitCommon = struct('a', poolRow.semi_major_axis_m, 'e', poolRow.ecc, ...
        'i', deg2rad(poolRow.inclination_deg), 'argp', deg2rad(poolRow.argp_deg));
    constSet = rnfc.enumerate_all(Ns, [Np, Nd], 'deduplicate', true, 'verbose', false);
    cLeo = rnfc.params_to_constellation(constSet(idx), orbitCommon);
    accNp = Np;
    accNd = Nd;
    row.P = NaN;
    row.S = NaN;
    row.F = NaN;
    row.h_km = (poolRow.semi_major_axis_m - 6378137) / 1000;
    row.i_deg = poolRow.inclination_deg;
else
    poolRow = walkerMap(cid);
    Ns = poolRow.Ns;
    P = poolRow.P;
    S = poolRow.S;
    F = poolRow.F;
    Np = poolRow.Np_reference;
    Nd = poolRow.Nd_reference;
    orbitCommon = struct('a', poolRow.semi_major_axis_m_reference, 'e', poolRow.ecc, ...
        'i', deg2rad(poolRow.inclination_deg), 'argp', deg2rad(poolRow.argp_deg));
    cLeo = validate.build_walker_delta(Ns, P, S, F, orbitCommon.a, orbitCommon.e, ...
        orbitCommon.i, orbitCommon.argp, tStartUtc);
    accNp = Np;
    accNd = Nd;
    row.P = P;
    row.S = S;
    row.F = F;
    row.h_km = (poolRow.semi_major_axis_m_reference - 6378137) / 1000;
    row.i_deg = poolRow.inclination_deg;
end

row.Ns = Ns;
row.Np = Np;
row.Nd = Nd;
row.phase_offset_id = string(job.phase_offset_id);
row.raan_offset_deg = local_job_raan_deg(job);
row.mean_anomaly_offset_deg = local_job_mean_anomaly_deg(job);

cLeo.epoch_utc = tStartUtc;
cLeo = constellation.apply_global_offsets(cLeo, row.raan_offset_deg, row.mean_anomaly_offset_deg);

accOpts = struct('min_elevation_deg', minElevDeg, 'sensor_half_angle_deg', 60, ...
    'use_RGT_periodicity', true, 'Np', accNp, 'Nd', accNd, ...
    'precision', 'single', 'store_sat_ecef', false);
[accessTab, ~] = coverage.compute_access(cLeo, grid, t_arr, accOpts);

visCount = squeeze(sum(accessTab.visible, 2));
if isvector(visCount)
    visCount = visCount(:);
end

row = local_fill_geometry_metrics(row, visCount, grid, morningMask, eveningMask);
row = local_assign_screen_status(row, familyCmpEnabled);

end

function row = local_fill_geometry_metrics(row, visCount, grid, morningMask, eveningMask)
vals = visCount(:);
n = numel(vals);
finiteMask = isfinite(vals);
row.valid_epoch_ratio = mean(all(isfinite(visCount), 1), 'omitnan');
row.nan_inf_ratio = 1 - nnz(finiteMask) / max(1, n);

row.mean_visible_leo = mean(vals(finiteMask), 'omitnan');
row.median_visible_leo = median(vals(finiteMask), 'omitnan');
row.max_visible_leo = max(vals(finiteMask), [], 'omitnan');
row.min_visible_leo = min(vals(finiteMask), [], 'omitnan');
row.std_visible_leo = std(vals(finiteMask), 'omitnan');

row.pct_ge1 = 100 * nnz(vals >= 1) / n;
row.pct_ge2 = 100 * nnz(vals >= 2) / n;
row.pct_ge3 = 100 * nnz(vals >= 3) / n;
row.pct_ge4 = 100 * nnz(vals >= 4) / n;
row.coverage_ratio = nnz(vals >= 1) / n;

visEpoch = mean(visCount, 2, 'omitnan');
muE = mean(visEpoch, 'omitnan');
mxE = max(visEpoch, [], 'omitnan');
if ~isfinite(muE) || muE <= 0
    row.temporal_concentration = NaN;
else
    row.temporal_concentration = mxE / muE;
end

row.morning_commute_hit_rate = local_mask_pct_ge2(visCount, morningMask);
row.evening_commute_hit_rate = local_mask_pct_ge2(visCount, eveningMask);
row.commute_window_hit_rate = mean([row.morning_commute_hit_rate, row.evening_commute_hit_rate], 'omitnan');
row.corridor_hit_rate = row.pct_ge2;
row.corridor_proxy = "all_grid";

latDeg = rad2deg(grid.lat(:));
t1 = prctile(latDeg, 100 / 3);
t2 = prctile(latDeg, 200 / 3);
northMask = latDeg >= t2;
midMask = latDeg > t1 & latDeg < t2;
southMask = latDeg <= t1;
row.north_band_pct_ge2 = local_band_pct_ge2(vals, visCount, northMask);
row.mid_band_pct_ge2 = local_band_pct_ge2(vals, visCount, midMask);
row.south_band_pct_ge2 = local_band_pct_ge2(vals, visCount, southMask);
bmax = max([row.north_band_pct_ge2, row.mid_band_pct_ge2, row.south_band_pct_ge2]);
bmin = min([row.north_band_pct_ge2, row.mid_band_pct_ge2, row.south_band_pct_ge2]);
if ~isfinite(bmax) || bmax <= 0
    row.north_mid_south_balance = NaN;
else
    row.north_mid_south_balance = bmin / bmax;
end
end

function pct = local_mask_pct_ge2(visCount, epochMask)
if ~any(epochMask)
    pct = NaN;
    return
end
sub = visCount(:, epochMask);
pct = 100 * nnz(sub(:) >= 2) / max(1, numel(sub));
end

function pct = local_band_pct_ge2(vals, visCount, bandMask) %#ok<INUSD>
if ~any(bandMask)
    pct = NaN;
    return
end
nEp = size(visCount, 2);
nGp = size(visCount, 1);
if numel(bandMask) ~= nGp
    pct = NaN;
    return
end
sub = visCount(bandMask, :);
pct = 100 * nnz(sub(:) >= 2) / max(1, numel(sub));
end

function row = local_assign_screen_status(row, familyCmpEnabled)
% Thresholds: default (pilot) vs strict (S09A2_STRICT_SCREEN=1).
strict = local_env_flag('S09A2_STRICT_SCREEN');
if strict
    rejCov = 0.15;
    rejGe2 = 10;
    rejGe3 = 5;
    diagCorr = 10;
    diagTemp = 3;
    diagBal = 0.25;
    passGe3 = 12;
else
    rejCov = 0.05;
    rejGe2 = 1;
    rejGe3 = 0;
    diagCorr = 1;
    diagTemp = 5;
    diagBal = 0.1;
    passGe3 = 0;
end

row.screen_reason = "";
if row.nan_inf_ratio > 0.01 || row.valid_epoch_ratio < 0.99
    row.screen_status = "reject_geometry";
    row.screen_reason = "nan_inf_or_invalid_epochs";
    return
end
if row.coverage_ratio < rejCov || row.pct_ge2 < rejGe2 || (rejGe3 > 0 && row.pct_ge3 < rejGe3)
    row.screen_status = "reject_geometry";
    row.screen_reason = "low_coverage_or_pct_ge";
    return
end
if ~familyCmpEnabled
    row.screen_status = "diagnostic_only";
    row.screen_reason = "family_comparison_disabled";
    return
end
if row.temporal_concentration > diagTemp || row.north_mid_south_balance < diagBal
    row.screen_status = "diagnostic_only";
    row.screen_reason = "temporal_or_balance_flag";
    return
end
if row.corridor_hit_rate < diagCorr
    row.screen_status = "diagnostic_only";
    row.screen_reason = "low_corridor_hit_proxy";
    return
end
if passGe3 > 0 && row.pct_ge3 < passGe3
    row.screen_status = "diagnostic_only";
    row.screen_reason = "below_strict_pct_ge3";
    return
end
row.screen_status = "pass_geometry";
row.screen_reason = "eligible_for_later_dop_evaluation";
end

function row = local_blank_row(job, resultLevel)
row = struct( ...
    'job_id', string(job.job_id), ...
    'design_id', string(job.design_id), ...
    'candidate_id', string(job.candidate_id), ...
    'family', "", ...
    'subfamily', "", ...
    'Ns', NaN, 'Np', NaN, 'Nd', NaN, 'P', NaN, 'S', NaN, 'F', NaN, ...
    'h_km', NaN, 'i_deg', NaN, ...
    'phase_offset_id', "", ...
    'raan_offset_deg', local_job_raan_deg(job), ...
    'mean_anomaly_offset_deg', local_job_mean_anomaly_deg(job), ...
    'result_level', resultLevel, ...
    'coverage_ratio', NaN, ...
    'pct_ge1', NaN, 'pct_ge2', NaN, 'pct_ge3', NaN, 'pct_ge4', NaN, ...
    'mean_visible_leo', NaN, 'median_visible_leo', NaN, 'max_visible_leo', NaN, ...
    'min_visible_leo', NaN, 'std_visible_leo', NaN, ...
    'temporal_concentration', NaN, ...
    'commute_window_hit_rate', NaN, ...
    'morning_commute_hit_rate', NaN, ...
    'evening_commute_hit_rate', NaN, ...
    'corridor_hit_rate', NaN, ...
    'corridor_proxy', "all_grid", ...
    'north_band_pct_ge2', NaN, 'mid_band_pct_ge2', NaN, 'south_band_pct_ge2', NaN, ...
    'north_mid_south_balance', NaN, ...
    'valid_epoch_ratio', NaN, ...
    'nan_inf_ratio', NaN, ...
    'screen_status', "reject_geometry", ...
    'screen_reason', "");
end

%% --- Summary / report ---

function s = local_build_summary_json(runId, resultLevel, dataAssetId, ...
    jobsPath, rnfcPath, designPath, phase9c0RunId, ...
    nAvail, nSel, nValid, nFailed, selMeta, famCmp, imbRatio, gridMeta, ...
    gridId, timeGridId, maskId, Nt, dtMin, tStartUtc, nPass, nDiag, nReject, T, smokeMode)

s = struct();
s.run_id = char(runId);
s.result_level = char(resultLevel);
s.official = false;
s.publication_grade = false;
s.dop_computed = false;
s.pdop_computed = false;
s.data_asset_id = char(dataAssetId);
s.selected_jobs_total = nSel;
s.selected_jobs_by_family = selMeta.selected_by_family;
s.imbalance_ratio = imbRatio;
s.family_comparison_enabled = famCmp;
s.pass_geometry_count = nPass;
s.diagnostic_only_count = nDiag;
s.reject_geometry_count = nReject;
s.n_jobs_available = nAvail;
s.n_jobs_valid = nValid;
s.n_jobs_failed = nFailed;
s.source_phase9c0_run_id = char(phase9c0RunId);
s.source_job_table = char(jobsPath);
s.source_candidate_catalog_rnfc = char(rnfcPath);
s.source_design_matrix = char(designPath);
s.grid_id = gridId;
s.time_grid_id = timeGridId;
s.mask_id = char(maskId);
s.time_config = struct('t_start_utc', char(tStartUtc), 'n_epochs', Nt, 'dt_min', dtMin);
s.grid_config = gridMeta;
s.smoke_mode = smokeMode;
s.warnings = { ...
    'Geometry screen only; pass_geometry does not imply PDOP superiority.', ...
    'No DOP, PDOP, or BDS baseline computed.', ...
    'corridor_hit_rate uses all-grid pct_ge2 proxy unless CCEC segmentation exists.'};

if famCmp && height(T) > 0
    ok = string(T.screen_status) ~= "reject_geometry";
    T2 = T(ok, :);
    if height(T2) > 0
        [~, ix3] = max(T2.pct_ge3);
        [~, ixC] = max(T2.commute_window_hit_rate);
        [~, ixB] = max(T2.north_mid_south_balance);
        s.top_geometry_candidates_by_pct_ge3 = char(string(T2.candidate_id(ix3)));
        s.top_geometry_candidates_by_commute_hit = char(string(T2.candidate_id(ixC)));
        s.top_geometry_candidates_by_balance = char(string(T2.candidate_id(ixB)));
    end
end
end

function local_write_report_md(path, summary, T, gridMeta)
lines = { ...
    '# Phase 9A2 Geometry-Only Pre-Screen Report', ...
    '', ...
    '## 1. Scope', ...
    'LEO access/visibility geometry screening for candidate jobs. **No DOP/PDOP.**', ...
    '', ...
    '## 2. Inputs', ...
    sprintf('- run_id: %s', summary.run_id), ...
    sprintf('- job table: %s', summary.source_job_table), ...
    sprintf('- Phase 9C-0: %s', summary.source_phase9c0_run_id), ...
    '', ...
    '## 3. What was NOT computed', ...
    '- No DOP / PDOP', ...
    '- No BDS baseline load from BRDM', ...
    '- No official or publication-grade conclusion', ...
    '', ...
    '## 4. Grid / time / mask', ...
    sprintf('- grid_id: %s (%d points, fallback=%d)', summary.grid_id, ...
        gridMeta.n_grid_points, gridMeta.used_fallback), ...
    sprintf('- time_grid_id: %s', summary.time_grid_id), ...
    sprintf('- mask_id: %s (min elevation 10 deg)', summary.mask_id), ...
    '', ...
    '## 5. Family balance', ...
    sprintf('- selected_jobs_total: %d', summary.selected_jobs_total), ...
    sprintf('- imbalance_ratio: %.3f', summary.imbalance_ratio), ...
    sprintf('- family_comparison_enabled: %d', summary.family_comparison_enabled), ...
    '', ...
    '## 6. Metric definitions', ...
    '- visible_count: visible LEO sats per grid-point x epoch', ...
    '- pct_geK: percent of grid-time cells with visible_count >= K', ...
    '- coverage_ratio: fraction of cells with visible_count >= 1', ...
    '- temporal_concentration: max(epoch_mean_visible) / mean(epoch_mean_visible)', ...
    '- commute_*_hit_rate: pct_ge2 over morning [07,09] or evening [17,19] Asia/Shanghai', ...
    '- commute_window_hit_rate: mean(morning, evening) hit rates', ...
    '- corridor_hit_rate: pct_ge2 over all grid (proxy=all_grid)', ...
    '- north/mid/south_band_pct_ge2: latitude tertile bands', ...
    '- north_mid_south_balance: min(band pct_ge2) / max(band pct_ge2)', ...
    '', ...
    '## 7. Screening thresholds', ...
    '- reject_geometry: coverage_ratio<0.05 OR pct_ge2<1% OR nan_inf_ratio>0.01 OR valid_epoch_ratio<0.99', ...
    '- diagnostic_only: imbalance, temporal_concentration>5, balance<0.1, low corridor proxy', ...
    '- pass_geometry: otherwise (eligible for later DOP only)', ...
    '', ...
    '## 8. Results summary', ...
    sprintf('- pass_geometry: %d', summary.pass_geometry_count), ...
    sprintf('- diagnostic_only: %d', summary.diagnostic_only_count), ...
    sprintf('- reject_geometry: %d', summary.reject_geometry_count), ...
    '', ...
    '## 9. Candidate preview (first 10 rows)', ...
    ''};

if height(T) > 0
    prev = T(1:min(10, height(T)), {'candidate_id', 'family', 'pct_ge3', 'commute_window_hit_rate', 'screen_status'});
    lines{end + 1} = evalc('disp(prev)');
end

lines{end + 1} = '';
lines{end + 1} = '## 10. Warnings';
w = summary.warnings;
if iscell(w)
    for iw = 1:numel(w)
        lines{end + 1} = char(string(w{iw})); %#ok<AGROW>
    end
else
    lines{end + 1} = char(string(w));
end
lines{end + 1} = '';
lines{end + 1} = '## 11. Next steps';
lines{end + 1} = '- Freeze pass_geometry candidates before any DOP campaign';
lines{end + 1} = '- Obtain 7-14 day BRDM for engineering_prep (not engineering without authorization)';
lines{end + 1} = '- Add BDS SP3/golden truth validation fixture';
lines{end + 1} = '';
fid = fopen(path, 'w');
if fid < 0
    error('TWRNFC:paper:S09A2WriteFail', 'Could not write %s', path);
end
c = onCleanup(@() fclose(fid));
for k = 1:numel(lines)
    fprintf(fid, '%s\n', lines{k});
end
end

%% --- Utilities ---

function M = local_pool_map(T)
M = containers.Map('KeyType', 'char', 'ValueType', 'any');
for r = 1:height(T)
    M(char(string(T.candidate_id(r)))) = T(r, :);
end
end

function T = local_read_csv(path)
opts = detectImportOptions(path, 'Delimiter', ',', 'VariableNamingRule', 'preserve');
T = readtable(path, opts);
end

function T = local_coerce_results_table(T)
numCols = {'Ns', 'Np', 'Nd', 'P', 'S', 'F', 'h_km', 'i_deg', 'raan_offset_deg', ...
    'mean_anomaly_offset_deg', 'coverage_ratio', 'pct_ge1', 'pct_ge2', 'pct_ge3', 'pct_ge4', ...
    'mean_visible_leo', 'median_visible_leo', 'max_visible_leo', 'min_visible_leo', 'std_visible_leo', ...
    'temporal_concentration', 'commute_window_hit_rate', 'morning_commute_hit_rate', ...
    'evening_commute_hit_rate', 'corridor_hit_rate', 'north_band_pct_ge2', 'mid_band_pct_ge2', ...
    'south_band_pct_ge2', 'north_mid_south_balance', 'valid_epoch_ratio', 'nan_inf_ratio'};
for k = 1:numel(numCols)
    c = numCols{k};
    if ismember(c, T.Properties.VariableNames)
        T.(c) = double(T.(c));
    end
end
strCols = {'job_id', 'design_id', 'candidate_id', 'family', 'subfamily', ...
    'phase_offset_id', 'result_level', 'screen_status', 'screen_reason', 'corridor_proxy'};
for k = 1:numel(strCols)
    c = strCols{k};
    if ismember(c, T.Properties.VariableNames)
        T.(c) = string(T.(c));
    end
end
end

function raan = local_job_raan_deg(job)
if istable(job)
    if ismember('raan_offset_deg', job.Properties.VariableNames)
        raan = job.raan_offset_deg;
    else
        raan = job.RAAN_global_offset_deg;
    end
elseif isstruct(job)
    if isfield(job, 'raan_offset_deg'), raan = job.raan_offset_deg;
    elseif isfield(job, 'RAAN_global_offset_deg'), raan = job.RAAN_global_offset_deg;
    else, raan = 0; end
else
    raan = 0;
end
end

function m = local_job_mean_anomaly_deg(job)
if istable(job)
    if ismember('mean_anomaly_offset_deg', job.Properties.VariableNames)
        m = job.mean_anomaly_offset_deg;
    else
        m = job.M_global_offset_deg;
    end
elseif isstruct(job)
    if isfield(job, 'mean_anomaly_offset_deg'), m = job.mean_anomaly_offset_deg;
    elseif isfield(job, 'M_global_offset_deg'), m = job.M_global_offset_deg;
    else, m = 0; end
else
    m = 0;
end
end

function v = local_env_double(name, defaultVal)
s = strtrim(getenv(name));
if isempty(s), v = defaultVal; else, v = str2double(s); end
end

function tf = local_env_flag(name)
tf = ismember(lower(strtrim(getenv(name))), {'1', 'true', 'yes', 'on'});
end

function s = local_fmt_max_jobs(maxJobs)
if isinf(maxJobs), s = 'ALL'; else, s = sprintf('%d', floor(maxJobs)); end
end

function local_write_json(path, s)
fid = fopen(path, 'w');
if fid < 0, error('TWRNFC:paper:S09A2WriteFail', 'Could not write %s', path); end
c = onCleanup(@() fclose(fid));
fprintf(fid, '%s', jsonencode(s));
end
