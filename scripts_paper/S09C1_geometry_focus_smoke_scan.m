%% S09C1_geometry_focus_smoke_scan.m
% Phase 9C-1: geometry-only service-focus smoke scan (LEO access; no BDS/PDOP).
%
%   Reads Phase 9C-0 candidate pools and smoke_90 job table; executes a bounded subset.

function S09C1_geometry_focus_smoke_scan %#ok<DEFNU>

root = fileparts(fileparts(mfilename('fullpath')));
cd(root);
if isempty(getenv('S09C1_PRESERVE_MATLAB_PATH'))
    restoredefaultpath;
end
setup_paths();
addpath(fullfile(root, 'scripts_paper', 'paper_utils'));

fprintf('S09C1_geometry_focus_smoke_scan: Phase 9C-1 geometry-only smoke scan\n');

%% --- Defaults ---
defaultPhase9c0RunId = '20260518T161412Z_phase9c0_candidate_materialization';
defaultMaxJobs = 240;
defaultJobSelection = 'balanced_family_design_phase';
defaultDtMin = 20;
defaultDurationDays = 2;
defaultGridMode = 'pilot_7x7';
tStartUtc = datetime(2025, 5, 5, 0, 0, 0, 'TimeZone', 'UTC');

phase9c0RunId = local_resolve_phase9c0_run_id(defaultPhase9c0RunId);
phase9c0Dir = local_resolve_phase9c0_run_dir(root, phase9c0RunId);

runId = string(strtrim(getenv('PAPER_RUN_ID')));
if strlength(runId) == 0
    ts = datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd''T''HHmmss''Z');
    runId = replace(string(ts), ":", "") + "_phase9c1_geometry_focus_smoke";
end

resultLevel = string(strtrim(getenv('PAPER_RESULT_LEVEL')));
if strlength(resultLevel) == 0
    resultLevel = "pilot_diagnostic";
end
resultLevel = lower(resultLevel);

dataAssetId = string(strtrim(getenv('PAPER_DATA_ASSET_ID')));
if strlength(dataAssetId) == 0
    dataAssetId = "geometry_only_no_brdm";
end

maxJobs = local_env_double('PHASE9C1_MAX_JOBS', defaultMaxJobs);
if local_env_flag('PHASE9C1_RUN_ALL_JOBS')
    maxJobs = inf;
end
jobSelection = lower(string(strtrim(getenv('PHASE9C1_JOB_SELECTION'))));
if strlength(jobSelection) == 0
    jobSelection = defaultJobSelection;
end
dtMin = local_env_double('PHASE9C1_DT_MIN', defaultDtMin);
durationDays = local_env_double('PHASE9C1_DURATION_DAYS', defaultDurationDays);
gridMode = lower(string(strtrim(getenv('PHASE9C1_GRID_MODE'))));
if strlength(gridMode) == 0
    gridMode = defaultGridMode;
end

%% --- Load Phase 9C-0 ---
rnfcPoolPath = fullfile(phase9c0Dir, 'phase9c0_rnfc_candidate_pool.csv');
walkerPoolPath = fullfile(phase9c0Dir, 'phase9c0_walker_candidate_pool.csv');
jobsPath = fullfile(phase9c0Dir, 'phase9c0_phase_scan_jobs_smoke90.csv');
summaryPath = fullfile(phase9c0Dir, 'phase9c0_candidate_pool_summary.json');
for p = {rnfcPoolPath, walkerPoolPath, jobsPath, summaryPath}
    if ~isfile(p{1})
        error('TWRNFC:paper:S09C1MissingInput', 'Phase 9C-0 file not found: %s', p{1});
    end
end

TrnfcPool = local_read_csv(rnfcPoolPath);
TwalkerPool = local_read_csv(walkerPoolPath);
TjobsAll = local_read_csv(jobsPath);
phase9c0Summary = jsondecode(fileread(summaryPath));
nJobsAvailable = height(TjobsAll);

%% --- Grid / region / time ---
[grid, region, gridMeta] = local_build_grid_and_region(root, gridMode);
Nt = max(2, floor(durationDays * 24 * 60 / dtMin) + 1);
t_arr = tStartUtc + minutes((0:Nt - 1).' * dtMin);
t_arr.TimeZone = 'UTC';

peakSpec = struct('tz', "Asia/Shanghai", 'intervals', {{[7, 9], [17, 19]}});
events = commute.peak_events(t_arr, peakSpec);
peakUnionMask = false(Nt, 1);
for k = 1:height(events)
    peakUnionMask = peakUnionMask | events.mask{k};
end
morningMask = false(Nt, 1);
eveningMask = false(Nt, 1);
for k = 1:height(events)
    if events.event_type(k) == "morning"
        morningMask = morningMask | events.mask{k};
    elseif events.event_type(k) == "evening"
        eveningMask = eveningMask | events.mask{k};
    end
end

timeConfig = struct( ...
    't_start_utc', char(tStartUtc), ...
    'duration_days', durationDays, ...
    'dt_min', dtMin, ...
    'n_epochs', Nt);
peakWindowConfig = struct( ...
    'tz', 'Asia/Shanghai', ...
    'morning_local_hours', [7, 9], ...
    'evening_local_hours', [17, 19]);

%% --- Job selection ---
[Tsel, selectionReason, selMeta] = local_select_jobs(TjobsAll, TwalkerPool, maxJobs, jobSelection);
Tsel.selection_reason = selectionReason;
nJobsSelected = height(Tsel);
familyComparisonEnabled = selMeta.family_comparison_enabled;
imbalanceRatio = selMeta.imbalance_ratio;

%% --- Execute jobs ---
rnfcMap = containers.Map('KeyType', 'char', 'ValueType', 'any');
for r = 1:height(TrnfcPool)
    rnfcMap(char(string(TrnfcPool.candidate_id(r)))) = TrnfcPool(r, :);
end
walkerMap = containers.Map('KeyType', 'char', 'ValueType', 'any');
for r = 1:height(TwalkerPool)
    walkerMap(char(string(TwalkerPool.candidate_id(r)))) = TwalkerPool(r, :);
end

resultRows = {};
nExecuted = 0;
nValid = 0;
nFailed = 0;

fprintf('  executing %d / %d smoke jobs (max_jobs=%s)\n', nJobsSelected, nJobsAvailable, ...
    local_fmt_max_jobs(maxJobs));

for j = 1:nJobsSelected
    job = Tsel(j, :);
    nExecuted = nExecuted + 1;
    try
        row = local_run_one_job(job, rnfcMap, walkerMap, grid, region, t_arr, ...
            events, peakUnionMask, morningMask, eveningMask, tStartUtc);
        row.valid = true;
        row.reject_reason = '';
        nValid = nValid + 1;
    catch ME
        row = local_blank_result_row(job);
        row.valid = false;
        row.reject_reason = char(string(ME.identifier) + ": " + string(ME.message));
        nFailed = nFailed + 1;
    end
    resultRows{end + 1, 1} = row; %#ok<AGROW>
    if mod(j, max(1, floor(nJobsSelected / 10))) == 0 || j == nJobsSelected
        fprintf('    progress %d/%d (valid=%d failed=%d)\n', j, nJobsSelected, nValid, nFailed);
    end
end

if isempty(resultRows)
    Tresults = local_empty_results_table();
else
    Tresults = struct2table([resultRows{:}]', 'AsArray', true);
    Tresults = local_coerce_results_table(Tresults);
end

%% --- Rankings / family summary ---
notesParts = { ...
    'Phase 9C-1 geometry-only smoke scan; not a scientific conclusion.', ...
    'full_30 preview jobs were not executed.', ...
    sprintf('Default executed at most %d smoke jobs.', defaultMaxJobs) };
if ~familyComparisonEnabled
    notesParts{end + 1} = 'family_comparison_disabled due to imbalanced sampling; no RNFC vs Walker ranking.';
end
if familyComparisonEnabled
    [TrnfcTop, TwalkerTop, topRnfcId, topWalkerId] = local_build_top_tables(Tresults);
else
    TrnfcTop = local_empty_results_table();
    TwalkerTop = local_empty_results_table();
    topRnfcId = "";
    topWalkerId = "";
end
Tfamily = local_build_family_summary(Tresults);

%% --- Output ---
runRoot = fullfile(root, 'data', 'paper_results', char(runId));
if ~isfolder(runRoot)
    mkdir(runRoot);
end

writetable(Tsel, fullfile(runRoot, 'phase9c1_selected_jobs.csv'));
writetable(Tresults, fullfile(runRoot, 'phase9c1_geometry_focus_results.csv'));
writetable(TrnfcTop, fullfile(runRoot, 'phase9c1_top_rnfc_by_focus.csv'));
writetable(TwalkerTop, fullfile(runRoot, 'phase9c1_top_walker_by_focus.csv'));
writetable(Tfamily, fullfile(runRoot, 'phase9c1_family_comparison_summary.csv'));

if gridMeta.used_fallback
    notesParts{end + 1} = 'pilot_7x7 fallback grid used; not a final CCEC polygon result.';
end
if ~isfield(gridMeta, 'has_elevation') || ~gridMeta.has_elevation
    notesParts{end + 1} = 'high_elev45_mean/high_elev60_mean may be NaN when elevation not retained.';
end

summaryJson = struct( ...
    'phase_id', 'Phase 9C-1', ...
    'result_level', char(resultLevel), ...
    'official', false, ...
    'publication_grade', false, ...
    'source_phase9c0_run_id', char(phase9c0RunId), ...
    'source_phase9c0_run_dir', phase9c0Dir, ...
    'objective', 'Geometry-only LEO access and service-focus smoke screening (no BDS/PDOP)', ...
    'execute_access', true, ...
    'execute_dop', false, ...
    'execute_bds', false, ...
    'max_jobs', local_json_max_jobs(maxJobs), ...
    'job_selection', char(jobSelection), ...
    'n_jobs_available', nJobsAvailable, ...
    'n_jobs_selected', nJobsSelected, ...
    'n_jobs_executed', nExecuted, ...
    'n_jobs_valid', nValid, ...
    'n_jobs_failed', nFailed, ...
    'time_config', timeConfig, ...
    'grid_config', gridMeta, ...
    'peak_window_config', peakWindowConfig, ...
    'family_counts', local_family_counts(Tresults), ...
    'selected_jobs_by_family', selMeta.selected_by_family, ...
    'selected_jobs_total', nJobsSelected, ...
    'imbalance_ratio', imbalanceRatio, ...
    'family_comparison_enabled', familyComparisonEnabled, ...
    'top_rnfc_candidate_id', char(topRnfcId), ...
    'top_walker_candidate_id', char(topWalkerId), ...
    'notes', strjoin(notesParts, ' '));

local_write_json(fullfile(runRoot, 'phase9c1_geometry_focus_summary.json'), summaryJson);
local_write_readme(fullfile(runRoot, 'README.md'), runId, phase9c0RunId, summaryJson, gridMeta, defaultMaxJobs);

manifest = struct( ...
    'run_id', char(runId), ...
    'result_level', char(resultLevel), ...
    'official', false, ...
    'publication_grade', false, ...
    'data_asset_id', char(dataAssetId), ...
    'evaluator_version', char(navperf.dop_evaluator_version()), ...
    'clock_model', struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true), ...
    'constellation_type', 'geometry_focus_smoke', ...
    'pipeline_entry', 'scripts_paper/S09C1_geometry_focus_smoke_scan.m', ...
    'authorization_status', 'Phase9_geometry_focus_smoke_only', ...
    'forbidden_inputs_used', {{}}, ...
    'legacy_inputs_used', {{}}, ...
    'metrics', struct( ...
        'n_jobs_available', nJobsAvailable, ...
        'n_jobs_selected', nJobsSelected, ...
        'n_jobs_executed', nExecuted, ...
        'n_jobs_valid', nValid, ...
        'n_jobs_failed', nFailed, ...
        'execute_access', true, ...
        'execute_dop', false, ...
        'execute_bds', false));

write_result_manifest(manifest, root);

fprintf('S09C1 done: run_id=%s\n', char(runId));
fprintf('  selected/executed/valid/failed: %d/%d/%d/%d\n', ...
    nJobsSelected, nExecuted, nValid, nFailed);
fprintf('  top RNFC: %s | top Walker: %s\n', char(topRnfcId), char(topWalkerId));

end

%% --- Local helpers ---

function runId = local_resolve_phase9c0_run_id(defaultId)
runId = string(strtrim(getenv('PHASE9C0_RUN_ID')));
if strlength(runId) == 0
    runId = defaultId;
end
end

function dirOut = local_resolve_phase9c0_run_dir(root, runId)
dirOut = string(strtrim(getenv('PHASE9C0_RUN_DIR')));
if strlength(dirOut) == 0
    dirOut = fullfile(root, 'data', 'paper_results', char(runId));
end
if ~isfolder(dirOut)
    error('TWRNFC:paper:S09C1MissingInput', 'Phase 9C-0 run directory not found: %s', dirOut);
end
end

function v = local_env_double(name, defaultVal)
s = strtrim(getenv(name));
if isempty(s)
    v = defaultVal;
else
    v = str2double(s);
    if ~isfinite(v) || v < 0
        error('TWRNFC:paper:S09C1InvalidEnv', '%s must be a non-negative number.', name);
    end
end
end

function tf = local_env_flag(name)
tf = ismember(lower(strtrim(getenv(name))), {'1', 'true', 'yes', 'on'});
end

function s = local_fmt_max_jobs(maxJobs)
if isinf(maxJobs)
    s = 'ALL';
else
    s = sprintf('%d', floor(maxJobs));
end
end

function v = local_json_max_jobs(maxJobs)
if isinf(maxJobs)
    v = 'ALL';
else
    v = floor(maxJobs);
end
end

function T = local_read_csv(path)
opts = detectImportOptions(path, 'Delimiter', ',', 'VariableNamingRule', 'preserve');
T = readtable(path, opts);
end

function [grid, region, meta] = local_build_grid_and_region(root, gridMode)
meta = struct('grid_mode', char(gridMode), 'used_fallback', false, ...
    'region_name', '', 'n_grid_points', 0, 'has_elevation', true);
region = struct('type', 'lat_band', 'name', "pilot_lat_band", 'lat_range', [18, 50]);
grid = struct();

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
    dlat = 5;
    dlon = 5;
    if gridMode == "ccec_coarse"
        dlat = 4;
        dlon = 4;
    end
    grid = coverage.make_grid(region, dlat, dlon, "latlon");
    meta.region_name = char(region.name);
    meta.used_fallback = false;
  catch
    latDeg = linspace(18, 50, 7);
    lonDeg = linspace(95, 125, 7);
    meta.used_fallback = true;
  end
end

if meta.used_fallback
    [LonG, LatG] = meshgrid(lonDeg, latDeg);
    grid = struct('lat', deg2rad(LatG(:)), 'lon', deg2rad(LonG(:)), ...
        'alt', zeros(numel(LatG), 1), 'weights', ones(numel(LatG), 1), ...
        'name', "pilot_" + string(gridMode));
    meta.region_name = 'pilot_lat_band_fallback';
end

meta.n_grid_points = numel(grid.lat);
end

function [Tsel, reasons, meta] = local_select_jobs(Tjobs, ~, maxJobs, mode)
Tjobs = local_sort_jobs_deterministic(Tjobs);

if mode ~= "balanced_family_design_phase"
    nPick = min(height(Tjobs), floor(maxJobs));
    Tsel = Tjobs(1:nPick, :);
    reasons = repmat("deterministic_head", nPick, 1);
    meta = local_selection_meta(Tsel);
    return
end

fam = string(Tjobs.constellation_family);
rnfcRows = find(fam == "RNFC");
walkerRows = find(fam == "Walker-LowCost");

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
reasonTags = strings(numel(selectedIdx), 1);
for k = 1:numel(selectedIdx)
    if ismember(selectedIdx(k), pickR)
        reasonTags(k) = "family_balanced_rnfc";
    elseif ismember(selectedIdx(k), pickW)
        reasonTags(k) = "family_balanced_walker";
    else
        reasonTags(k) = "deterministic_fill";
    end
end

if numel(selectedIdx) < cap
    remaining = setdiff((1:height(Tjobs)).', selectedIdx, 'stable');
    need = cap - numel(selectedIdx);
    if need > 0
        extra = remaining(1:min(need, numel(remaining)));
        selectedIdx = [selectedIdx; extra(:)];
        reasonTags = [reasonTags; repmat("deterministic_fill", numel(extra), 1)];
    end
end

Tsel = Tjobs(selectedIdx, :);
reasons = reasonTags;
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
        if numel(idx) >= cap
            break
        end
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
nW = sum(fam == "Walker-LowCost");
meta.selected_by_family = struct('RNFC', nR, 'Walker_LowCost', nW);
if min(nR, nW) > 0
    meta.imbalance_ratio = max(nR, nW) / min(nR, nW);
else
    meta.imbalance_ratio = inf;
end
meta.family_comparison_enabled = isfinite(meta.imbalance_ratio) && meta.imbalance_ratio <= 2.0;
end

function [selected, reasons] = local_pick_job_row(selected, reasons, maskVec, maxJobs, reasonTag)
if ~isinf(maxJobs) && sum(selected) >= maxJobs
    return
end
ix = find(maskVec & ~selected, 1, 'first');
if ~isempty(ix)
    selected(ix) = true;
    reasons(ix) = reasonTag;
end
end

function v = local_to_double_column(x)
if iscell(x)
    v = nan(numel(x), 1);
    for i = 1:numel(x)
        if isempty(x{i})
            v(i) = NaN;
        else
            v(i) = double(x{i});
        end
    end
else
    v = double(x);
end
end

function T = local_sort_jobs_deterministic(T)
fam = string(T.constellation_family);
T.constellation_family = fam;
T = sortrows(T, {'constellation_family', 'source_design_id', 'candidate_id', 'phase_grid_id'});
end

function row = local_run_one_job(job, rnfcMap, walkerMap, grid, region, t_arr, ...
    events, peakUnionMask, morningMask, eveningMask, tStartUtc)

row = local_blank_result_row(job);
cid = char(string(job.candidate_id));
fam = string(job.constellation_family);

if fam == "RNFC"
    if ~isKey(rnfcMap, cid)
        error('TWRNFC:paper:S09C1MissingCandidate', 'RNFC candidate not in pool: %s', cid);
    end
    poolRow = rnfcMap(cid);
    Ns = poolRow.Ns;
    row.Ns = Ns;
    row.Np = poolRow.Np;
    row.Nd = poolRow.Nd;
    Np = poolRow.Np;
    Nd = poolRow.Nd;
    idx = poolRow.rnfc_candidate_index;
    orbitCommon = struct('a', poolRow.semi_major_axis_m, 'e', poolRow.ecc, ...
        'i', deg2rad(poolRow.inclination_deg), 'argp', deg2rad(poolRow.argp_deg));
    constSet = rnfc.enumerate_all(Ns, [Np, Nd], 'deduplicate', true, 'verbose', false);
    if idx < 1 || idx > numel(constSet)
        error('TWRNFC:paper:S09C1BadIndex', 'RNFC index %d out of range (n=%d).', idx, numel(constSet));
    end
    params = constSet(idx);
    cLeo = rnfc.params_to_constellation(params, orbitCommon);
    accNp = Np;
    accNd = Nd;
    row.P = NaN;
    row.S = NaN;
    row.F = NaN;
else
    if ~isKey(walkerMap, cid)
        error('TWRNFC:paper:S09C1MissingCandidate', 'Walker candidate not in pool: %s', cid);
    end
    poolRow = walkerMap(cid);
    Ns = poolRow.Ns;
    Np = poolRow.Np_reference;
    Nd = poolRow.Nd_reference;
    row.Ns = Ns;
    row.Np = Np;
    row.Nd = Nd;
    P = poolRow.P;
    S = poolRow.S;
    F = poolRow.F;
    if P * S ~= Ns
        error('TWRNFC:paper:S09C1WalkerInvalid', 'Walker requires P*S==Ns.');
    end
    orbitCommon = struct('a', poolRow.semi_major_axis_m_reference, 'e', poolRow.ecc, ...
        'i', deg2rad(poolRow.inclination_deg), 'argp', deg2rad(poolRow.argp_deg));
    cLeo = validate.build_walker_delta(Ns, P, S, F, orbitCommon.a, orbitCommon.e, ...
        orbitCommon.i, orbitCommon.argp, tStartUtc);
    accNp = Np;
    accNd = Nd;
    row.P = P;
    row.S = S;
    row.F = F;
end

cLeo.epoch_utc = tStartUtc;
cLeo = constellation.apply_global_offsets(cLeo, ...
    local_job_raan_deg(job), local_job_mean_anomaly_deg(job));

accOpts = struct('min_elevation_deg', 10, 'sensor_half_angle_deg', 60, ...
    'use_RGT_periodicity', true, 'Np', accNp, 'Nd', accNd, ...
    'precision', 'single', 'store_sat_ecef', false);

[accessTab, ~] = coverage.compute_access(cLeo, grid, t_arr, accOpts);

row.n_epochs = numel(t_arr);
row.n_grid_points = numel(grid.lat);
visCount = local_vis_count_matrix(accessTab.visible);
row = local_fill_visibility_metrics(row, visCount, accessTab, morningMask, eveningMask, peakUnionMask);

visibleWeights = visCount;
centroid = focus.service_centroid(grid, visibleWeights, t_arr);
focusOpts = struct('buffer_km', 0);
metricsFocus = focus.focus_metrics(centroid, region, events, focusOpts);
row = local_fill_focus_metrics(row, centroid, metricsFocus);

end

function visCount = local_vis_count_matrix(visible)
visCount = squeeze(sum(visible, 2));
if isvector(visCount)
    visCount = visCount(:);
end
end

function row = local_fill_visibility_metrics(row, visCount, accessTab, morningMask, eveningMask, peakUnionMask)
vals = visCount(:);
row.visible_mean = mean(vals, 'omitnan');
row.visible_p05 = prctile(vals, 5);
row.visible_p50 = prctile(vals, 50);
row.visible_p95 = prctile(vals, 95);
n = numel(vals);
row.pct_ge1 = 100 * nnz(vals >= 1) / n;
row.pct_ge2 = 100 * nnz(vals >= 2) / n;
row.pct_ge3 = 100 * nnz(vals >= 3) / n;

if isfield(accessTab, 'elevation') && ~isempty(accessTab.elevation)
    elev = accessTab.elevation;
    elevDeg = rad2deg(elev(isfinite(elev)));
    if isempty(elevDeg)
        row.high_elev45_mean = NaN;
        row.high_elev60_mean = NaN;
    else
        row.high_elev45_mean = mean(elevDeg >= 45, 'omitnan') * 100;
        row.high_elev60_mean = mean(elevDeg >= 60, 'omitnan') * 100;
    end
else
    row.high_elev45_mean = NaN;
    row.high_elev60_mean = NaN;
end

visEpoch = mean(visCount, 1, 'omitnan');
visEpoch = visEpoch(:);
row.morning_visible_mean = mean(visEpoch(morningMask), 'omitnan');
row.evening_visible_mean = mean(visEpoch(eveningMask), 'omitnan');
row.morning_evening_gap = abs(row.morning_visible_mean - row.evening_visible_mean);

peakVals = visCount(:, peakUnionMask);
peakVals = peakVals(:);
row.peak_visible_mean = mean(peakVals, 'omitnan');
row.peak_visible_p05 = prctile(peakVals, 5);
row.peak_pct_ge1 = 100 * nnz(peakVals >= 1) / max(1, numel(peakVals));
row.peak_pct_ge2 = 100 * nnz(peakVals >= 2) / max(1, numel(peakVals));
row.peak_pct_ge3 = 100 * nnz(peakVals >= 3) / max(1, numel(peakVals));
end

function row = local_fill_focus_metrics(row, centroid, metricsFocus)
okCent = centroid.valid;
row.centroid_lat_mean = mean(centroid.centroid_lat_deg(okCent), 'omitnan');
row.centroid_lon_mean = mean(centroid.centroid_lon_deg(okCent), 'omitnan');

if isempty(metricsFocus) || height(metricsFocus) == 0
    row.focus_hit_rate = NaN;
    row.focus_distance_km_mean = NaN;
    row.focus_distance_km_p90 = NaN;
    return
end

dists = metricsFocus.centroid_distance_to_region_km;
dists = dists(isfinite(dists));
if isempty(dists)
    row.focus_distance_km_mean = NaN;
    row.focus_distance_km_p90 = NaN;
else
    row.focus_distance_km_mean = mean(dists, 'omitnan');
    row.focus_distance_km_p90 = prctile(dists, 90);
end
if ismember('focus_hit_rate', metricsFocus.Properties.VariableNames)
    fh = metricsFocus.focus_hit_rate;
    row.focus_hit_rate = double(fh(find(isfinite(fh), 1, 'first')));
else
    row.focus_hit_rate = NaN;
end
if ~isfinite(row.focus_hit_rate)
    row.focus_hit_rate = mean(double(metricsFocus.centroid_inside_region_buffer), 'omitnan');
end
end

function T = local_coerce_results_table(T)
numCols = {'Ns', 'Np', 'Nd', 'P', 'S', 'F', 'RAAN_global_offset_deg', 'M_global_offset_deg', ...
    'n_epochs', 'n_grid_points', 'visible_mean', 'visible_p05', 'visible_p50', 'visible_p95', ...
    'pct_ge1', 'pct_ge2', 'pct_ge3', 'high_elev45_mean', 'high_elev60_mean', ...
    'morning_visible_mean', 'evening_visible_mean', 'morning_evening_gap', ...
    'peak_visible_mean', 'peak_visible_p05', 'peak_pct_ge1', 'peak_pct_ge2', 'peak_pct_ge3', ...
    'focus_hit_rate', 'focus_distance_km_mean', 'focus_distance_km_p90', ...
    'centroid_lat_mean', 'centroid_lon_mean'};
for k = 1:numel(numCols)
    c = numCols{k};
    if ismember(c, T.Properties.VariableNames)
        T.(c) = local_to_double_column(T.(c));
    end
end
if ismember('valid', T.Properties.VariableNames)
    T.valid = logical(T.valid);
end
strCols = {'job_id', 'candidate_id', 'constellation_family', 'source_design_id', 'reject_reason'};
for k = 1:numel(strCols)
    c = strCols{k};
    if ismember(c, T.Properties.VariableNames)
        T.(c) = string(T.(c));
    end
end
end

function row = local_blank_result_row(job)
row = struct( ...
    'job_id', string(job.job_id), ...
    'candidate_id', string(job.candidate_id), ...
    'constellation_family', string(job.constellation_family), ...
    'source_design_id', string(job.source_design_id), ...
    'Ns', NaN, 'Np', NaN, 'Nd', NaN, 'P', NaN, 'S', NaN, 'F', NaN, ...
    'RAAN_global_offset_deg', local_job_raan_deg(job), ...
    'M_global_offset_deg', local_job_mean_anomaly_deg(job), ...
    'n_epochs', NaN, 'n_grid_points', NaN, ...
    'visible_mean', NaN, 'visible_p05', NaN, 'visible_p50', NaN, 'visible_p95', NaN, ...
    'pct_ge1', NaN, 'pct_ge2', NaN, 'pct_ge3', NaN, ...
    'high_elev45_mean', NaN, 'high_elev60_mean', NaN, ...
    'morning_visible_mean', NaN, 'evening_visible_mean', NaN, 'morning_evening_gap', NaN, ...
    'peak_visible_mean', NaN, 'peak_visible_p05', NaN, ...
    'peak_pct_ge1', NaN, 'peak_pct_ge2', NaN, 'peak_pct_ge3', NaN, ...
    'focus_hit_rate', NaN, 'focus_distance_km_mean', NaN, 'focus_distance_km_p90', NaN, ...
    'centroid_lat_mean', NaN, 'centroid_lon_mean', NaN, ...
    'valid', false, 'reject_reason', "");
end

function T = local_empty_results_table()
row = local_blank_result_row(struct('job_id', "", 'candidate_id', "", ...
    'constellation_family', "", 'source_design_id', "", ...
    'RAAN_global_offset_deg', 0, 'M_global_offset_deg', 0));
T = struct2table(row);
T = T([], :);
end

function [TrnfcTop, TwalkerTop, topRnfcId, topWalkerId] = local_build_top_tables(T)
TrnfcTop = local_empty_results_table();
TwalkerTop = local_empty_results_table();
topRnfcId = "";
topWalkerId = "";

if isempty(T) || height(T) == 0
    return
end

ok = logical(T.valid);
Tr = T(ok & string(T.constellation_family) == "RNFC", :);
Tw = T(ok & string(T.constellation_family) == "Walker-LowCost", :);

if ~isempty(Tr)
    Tr = local_sort_focus(Tr);
    nTop = min(20, height(Tr));
    TrnfcTop = Tr(1:nTop, :);
    topRnfcId = string(TrnfcTop.candidate_id(1));
end
if ~isempty(Tw)
    Tw = local_sort_focus(Tw);
    nTop = min(20, height(Tw));
    TwalkerTop = Tw(1:nTop, :);
    topWalkerId = string(TwalkerTop.candidate_id(1));
end
end

function T = local_sort_focus(T)
cols = {'peak_pct_ge3', 'focus_hit_rate', 'focus_distance_km_mean', ...
    'morning_evening_gap', 'visible_mean'};
for k = 1:numel(cols)
    if ismember(cols{k}, T.Properties.VariableNames)
        T.(cols{k}) = double(T.(cols{k}));
    end
end
T = sortrows(T, cols, {'descend', 'descend', 'ascend', 'ascend', 'descend'});
end

function Tfamily = local_build_family_summary(T)
fams = ["RNFC", "Walker-LowCost"];
rows = cell(0, 1);
for k = 1:numel(fams)
    sub = T(logical(T.valid) & string(T.constellation_family) == fams(k), :);
    rows{end + 1, 1} = {char(fams(k)), height(sub), ...
        local_median_col(sub, 'visible_mean'), ...
        local_median_col(sub, 'peak_visible_mean'), ...
        local_median_col(sub, 'peak_pct_ge3'), ...
        local_median_col(sub, 'focus_hit_rate'), ...
        local_median_col(sub, 'focus_distance_km_mean'), ...
        local_median_col(sub, 'morning_evening_gap')}; %#ok<AGROW>
end
M = vertcat(rows{:});
Tfamily = cell2table(M, 'VariableNames', { ...
    'constellation_family', 'n_jobs', 'visible_mean_median', 'peak_visible_mean_median', ...
    'peak_pct_ge3_median', 'focus_hit_rate_median', 'focus_distance_km_mean_median', ...
    'morning_evening_gap_median'});
end

function v = local_median_col(T, name)
if isempty(T) || ~ismember(name, T.Properties.VariableNames)
    v = NaN;
else
    v = median(T.(name), 'omitnan');
end
end

function fc = local_family_counts(T)
fc = struct('RNFC', 0, 'Walker_LowCost', 0);
if isempty(T)
    return
end
ok = logical(T.valid);
fc.RNFC = sum(ok & string(T.constellation_family) == "RNFC");
fc.Walker_LowCost = sum(ok & string(T.constellation_family) == "Walker-LowCost");
end

function local_write_json(path, s)
fid = fopen(path, 'w');
if fid < 0
    error('TWRNFC:paper:S09C1WriteFail', 'Could not write %s', path);
end
c = onCleanup(@() fclose(fid));
fprintf(fid, '%s', jsonencode(s));
end

function local_write_readme(path, runId, phase9c0RunId, summary, gridMeta, defaultMaxJobs)
lines = { ...
    '# Phase 9C-1 — Geometry-only Service Focus Smoke Scan', ...
    '', ...
    sprintf('- **run_id**: %s', char(runId)), ...
    sprintf('- **source_phase9c0_run_id**: %s', phase9c0RunId), ...
    '', ...
    '## Scope', ...
    '1. Phase 9C-1 is a geometry-only smoke scan for LEO access and service-focus screening.', ...
    '2. This phase does **not** read BRDM, compute BDS, or compute PDOP.', ...
    '3. Metrics are for phase/service-centroid screening only — not scientific conclusions.', ...
    '4. `phase9c0_phase_scan_jobs_full30_preview.csv` was **not** executed.', ...
    sprintf('5. Default execution caps at **%d** smoke jobs (`PHASE9C1_MAX_JOBS`).', defaultMaxJobs), ...
    '6. Peak windows use Asia/Shanghai local time: morning [07,09), evening [17,19).', ...
    '7. `official=false`, `publication_grade=false`.', ...
    '', ...
    '## Grid', ...
    sprintf('- grid_mode: %s', gridMeta.grid_mode), ...
    sprintf('- used_fallback: %d', gridMeta.used_fallback), ...
    sprintf('- n_grid_points: %d', gridMeta.n_grid_points)};

if gridMeta.used_fallback
    lines{end + 1} = '- **Note**: pilot fallback grid; not a final CCEC polygon result.';
end

lines{end + 1} = '';
lines{end + 1} = '## Counts';
lines{end + 1} = sprintf('- jobs selected: %d', summary.n_jobs_selected);
lines{end + 1} = sprintf('- jobs valid: %d', summary.n_jobs_valid);
lines{end + 1} = sprintf('- jobs failed: %d', summary.n_jobs_failed);

fid = fopen(path, 'w');
if fid < 0
    error('TWRNFC:paper:S09C1WriteFail', 'Could not write %s', path);
end
c = onCleanup(@() fclose(fid));
for k = 1:numel(lines)
    fprintf(fid, '%s\n', lines{k});
end
end

function raan = local_job_raan_deg(job)
if istable(job)
    if ismember('raan_offset_deg', job.Properties.VariableNames)
        raan = job.raan_offset_deg;
    elseif ismember('RAAN_global_offset_deg', job.Properties.VariableNames)
        raan = job.RAAN_global_offset_deg;
    else
        error('TWRNFC:paper:S09C1JobSchema', 'Job table missing raan offset column.');
    end
elseif isstruct(job)
    if isfield(job, 'raan_offset_deg')
        raan = job.raan_offset_deg;
    elseif isfield(job, 'RAAN_global_offset_deg')
        raan = job.RAAN_global_offset_deg;
    else
        raan = 0;
    end
else
    raan = 0;
end
end

function m = local_job_mean_anomaly_deg(job)
if istable(job)
    if ismember('mean_anomaly_offset_deg', job.Properties.VariableNames)
        m = job.mean_anomaly_offset_deg;
    elseif ismember('M_global_offset_deg', job.Properties.VariableNames)
        m = job.M_global_offset_deg;
    else
        error('TWRNFC:paper:S09C1JobSchema', 'Job table missing mean anomaly offset column.');
    end
elseif isstruct(job)
    if isfield(job, 'mean_anomaly_offset_deg')
        m = job.mean_anomaly_offset_deg;
    elseif isfield(job, 'M_global_offset_deg')
        m = job.M_global_offset_deg;
    else
        m = 0;
    end
else
    m = 0;
end
end
