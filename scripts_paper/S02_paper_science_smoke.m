%% S02_paper_science_smoke.m
%S02_PAPER_SCIENCE_SMOKE  Step-0 science bridge: minimal BDS DOP smoke (1 grid x 1 epoch).
%
%   [BRIDGE] Calls navperf.* / coverage.* for a trivial smoke only.
%   [FUTURE] Later batches extend grid, time span, RNFC/Walker arms, assert_fairness.
%
%   result_level = smoke (never official / publication_grade).
%   Does not read legacy archive paths or scripts_legacy (see S00 forbidden-pattern policy).

function S02_paper_science_smoke %#ok<DEFNU>
root = fileparts(fileparts(mfilename('fullpath')));
paperDir = fullfile(root, 'scripts_paper');
utilsDir = fullfile(paperDir, 'paper_utils');
addpath(utilsDir); %#ok<ADDPATH>
cPath = onCleanup(@() rmpath(utilsDir));

fprintf('S02_paper_science_smoke: Step-0 science bridge (smoke)\n');

%% --- [BRIDGE] Step 1: contract gate (forbidden paths on scripts_paper) ---
fprintf('  [1/6] S00_validate_paper_contracts ...\n');
cd(paperDir);
S00_validate_paper_contracts;

%% --- [BRIDGE] Step 2: repo paths + evaluator token ---
fprintf('  [2/6] setup_paths + evaluator version ...\n');
cd(root);
setup_paths();
evalVer = navperf.dop_evaluator_version();

runId = string(strtrim(getenv('PAPER_RUN_ID')));
if strlength(runId) == 0
    ts = datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd''T''HHmmss''Z');
    runId = string(ts) + "_smoke_science_bridge";
    runId = replace(runId, ":", "");
end
dataAssetId = string(strtrim(getenv('PAPER_DATA_ASSET_ID')));
if strlength(dataAssetId) == 0
    dataAssetId = "gnss_brdm_2025_125_01d_single_day";
end

%% --- [BRIDGE] Step 3: load BRDM (BDS) + health filter ---
fprintf('  [3/6] load_gnss_almanac + BDS filters ...\n');
bdsFile = local_find_bds_file(root);
almRaw = navperf.load_gnss_almanac(string(bdsFile), "BDS");
refTime = datetime(2025, 5, 5, 0, 0, 0, 'TimeZone', 'UTC');
almUnique = navperf.select_unique_almanac_records(almRaw, refTime);
almBds3 = navperf.filter_bds3_prn(almUnique);
alm = navperf.filter_healthy_almanac(almBds3);
if isempty(alm)
    error('TWRNFC:paper:SmokeNoAlm', 'No healthy BDS almanac records after filter.');
end

%% --- [BRIDGE] Step 4: 1 point x 1 epoch DOP smoke ---
fprintf('  [4/6] dop_timeseries smoke (1 grid x 1 epoch) ...\n');
lat0 = deg2rad(22.3);
lon0 = deg2rad(114.2);
grid = struct('lat', lat0, 'lon', lon0, 'alt', 0, 'weights', 1, 'name', "smoke");
Nt = 1;
t_arr = refTime;
t_arr.TimeZone = 'UTC';

visOpts = struct('min_elevation_deg', 10, 'precision', 'single', 'store_sat_ecef', true);
visBDS = navperf.gnss_visibility(alm, grid, t_arr, visOpts);

Ngrid = numel(grid.lat);
accLEO = struct( ...
    'visible', false(Ngrid, 0, Nt), ...
    'elevation', nan(Ngrid, 0, Nt, 'single'), ...
    't_arr', t_arr, ...
    'meta', struct('sat_ecef', zeros(3, 0, Nt, 'single')));

dopOpts = struct( ...
    'system_id_GNSS', repmat("BDS", numel(alm), 1), ...
    'clock_per_system', true, ...
    'frame', "ENU", ...
    'use_parallel', false);
dopTab = navperf.dop_timeseries(accLEO, visBDS, grid, t_arr, dopOpts);

metrics = struct( ...
    'n_alm_raw', numel(almRaw), ...
    'n_alm_healthy', numel(alm), ...
    'n_grid', Ngrid, ...
    'n_epochs', Nt, ...
    'pdop_smoke', double(dopTab.PDOP(1)), ...
    'nsat_visible_smoke', double(dopTab.Nsat_visible(1)) ...
    );

%% --- [BRIDGE] Step 5: result_manifest via paper_utils ---
fprintf('  [5/6] write_result_manifest ...\n');
clockModel = struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true);
manifestIn = struct( ...
    'run_id', char(runId), ...
    'result_level', 'smoke', ...
    'data_asset_id', char(dataAssetId), ...
    'evaluator_version', evalVer, ...
    'clock_model', clockModel, ...
    'constellation_type', 'BDS_only_smoke', ...
    'metrics', metrics, ...
    'pipeline_entry', 'scripts_paper/S02_paper_science_smoke.m', ...
    'forbidden_inputs_used', {{}}, ...
    'legacy_inputs_used', {{}}, ...
    'authorization_status', 'Round07B_NOT_AUTHORIZED', ...
    'official', false, ...
    'publication_grade', false, ...
    'notes', 'S02 Step-0 science bridge smoke — 1x1 grid/epoch — not publication-grade');
manifestPath = write_result_manifest(manifestIn, root);

%% --- [BRIDGE] Step 6: smoke_summary.json ---
fprintf('  [6/6] smoke_summary.json ...\n');
runRoot = fullfile(root, 'data', 'paper_results', char(runId));
summaryPath = fullfile(runRoot, 'smoke_summary.json');
summary = struct( ...
    'run_id', char(runId), ...
    'result_level', 'smoke', ...
    'bds_file', char(bdsFile), ...
    'evaluator_version', evalVer, ...
    'manifest_path', manifestPath, ...
    'metrics', metrics, ...
    'bridge_note', 'Step-0 only; RNFC/Walker fairness deferred to later batch');
fid = fopen(summaryPath, 'w');
if fid < 0
    error('TWRNFC:paper:SummaryWriteFail', 'Could not write %s.', summaryPath);
end
c2 = onCleanup(@() fclose(fid));
fprintf(fid, '%s', jsonencode(summary));

fprintf('S02_paper_science_smoke: complete\n');
fprintf('  run_root: %s\n', runRoot);
fprintf('  manifest: %s\n', manifestPath);
fprintf('  official=false publication_grade=false\n');
end

function bdsFile = local_find_bds_file(root)
raw = strtrim(getenv('PAPER_BDS_FILE'));
if strlength(raw) > 0
    if isfile(raw)
        bdsFile = char(raw);
    else
        bdsFile = char(fullfile(root, raw));
    end
    return
end
files = dir(fullfile(root, 'data', 'gnss_almanac', 'BRDM*.rnx'));
if isempty(files)
    error('TWRNFC:paper:MissingBDS', 'No BRDM*.rnx under data/gnss_almanac/.');
end
[~, ix] = max([files.datenum]);
bdsFile = fullfile(files(ix).folder, files(ix).name);
end
