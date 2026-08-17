%% S02b_paper_pilot_diagnostic.m
%S02B_PAPER_PILOT_DIAGNOSTIC  Round 07B Phase 1: 3x3 China grid x 24h BDS DOP pilot.
%
%   result_level = pilot_diagnostic (not publication-grade; no scientific conclusions).
%   Writes smoke_extended_summary.json + result_manifest.json under data/paper_results/<run_id>/.

function S02b_paper_pilot_diagnostic %#ok<DEFNU>
root = fileparts(fileparts(mfilename('fullpath')));
paperDir = fullfile(root, 'scripts_paper');
utilsDir = fullfile(paperDir, 'paper_utils');
addpath(utilsDir); %#ok<ADDPATH>
cPath = onCleanup(@() rmpath(utilsDir));

fprintf('S02b_paper_pilot_diagnostic: Round 07B Phase 1 (9 grid x 24 epochs)\n');

fprintf('  [1/7] S00_validate_paper_contracts ...\n');
cd(paperDir);
S00_validate_paper_contracts;

fprintf('  [2/7] setup_paths + evaluator version ...\n');
cd(root);
setup_paths();
evalVer = navperf.dop_evaluator_version();

runId = string(strtrim(getenv('PAPER_RUN_ID')));
if strlength(runId) == 0
    ts = datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd''T''HHmmss''Z');
    runId = string(ts) + "_pilot_diagnostic_extended";
    runId = replace(runId, ":", "");
end
dataAssetId = string(strtrim(getenv('PAPER_DATA_ASSET_ID')));
if strlength(dataAssetId) == 0
    dataAssetId = "gnss_brdm_2025_125_01d_single_day";
end

fprintf('  [3/7] load_gnss_almanac + BDS filters ...\n');
bdsFile = local_find_bds_file(root);
almRaw = navperf.load_gnss_almanac(string(bdsFile), "BDS");
epochsRaw = [almRaw.epoch_utc];
epochsRaw = epochsRaw(isfinite(epochsRaw));
if isempty(epochsRaw)
    error('TWRNFC:paper:PilotNoEpoch', 'No finite epoch_utc in BRDM almanac.');
end
refTime = dateshift(min(epochsRaw), 'start', 'hour');
almUnique = navperf.select_unique_almanac_records(almRaw, refTime);
almBds3 = navperf.filter_bds3_prn(almUnique);
alm = navperf.filter_healthy_almanac(almBds3);
if isempty(alm)
    error('TWRNFC:paper:PilotNoAlm', 'No healthy BDS almanac records after filter.');
end
refTime.TimeZone = 'UTC';
Nt = 24;
t_arr = refTime + hours(0:Nt - 1)';
t_arr.TimeZone = 'UTC';

latDeg = [25, 35, 45];
lonDeg = [100, 110, 120];
[LonG, LatG] = meshgrid(lonDeg, latDeg);
Ngrid = numel(LatG);
grid = struct();
grid.lat = deg2rad(LatG(:));
grid.lon = deg2rad(LonG(:));
grid.alt = zeros(Ngrid, 1);
grid.weights = ones(Ngrid, 1);
grid.name = "pilot_" + string(1:Ngrid)';

fprintf('  [4/7] gnss_visibility + dop_timeseries (%d x %d) ...\n', Ngrid, Nt);
visOpts = struct('min_elevation_deg', 10, 'precision', 'single', 'store_sat_ecef', true);
visBDS = navperf.gnss_visibility(alm, grid, t_arr, visOpts);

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

pdop = double(dopTab.PDOP);
nsat = double(dopTab.Nsat_visible);
validPdop = isfinite(pdop) & pdop >= 1 & pdop <= 100;
pdopStats = struct( ...
    'min', min(pdop(validPdop), [], 'omitnan'), ...
    'max', max(pdop(validPdop), [], 'omitnan'), ...
    'mean', mean(pdop(validPdop), 'omitnan'), ...
    'valid_fraction', sum(validPdop(:)) / numel(pdop));
nsatPerEpoch = max(nsat, [], 1);
epochFracGe4 = mean(nsatPerEpoch >= 4);

fprintf('  [5/7] assert_fairness self-check (identical configs) ...\n');
clockModel = struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true);
fairCfg = struct( ...
    'data_asset_id', char(dataAssetId), ...
    'evaluator_version', evalVer, ...
    'clock_model', clockModel, ...
    'grid_lat', grid.lat, ...
    'grid_lon', grid.lon, ...
    'grid_alt', grid.alt, ...
    't_arr', t_arr);
assert_fairness(fairCfg, fairCfg);

metrics = struct( ...
    'n_alm_raw', numel(almRaw), ...
    'n_alm_healthy', numel(alm), ...
    'n_grid', Ngrid, ...
    'n_epochs', Nt, ...
    'brdm_ref_epoch_utc', char(refTime), ...
    'pdop', pdopStats, ...
    'nsat_visible_min', min(nsat(:)), ...
    'nsat_visible_max', max(nsat(:)), ...
    'epoch_fraction_nsat_ge4', epochFracGe4);

local_assertPilotAcceptance(pdopStats, epochFracGe4);

fprintf('  [6/7] write_result_manifest (pilot_diagnostic) ...\n');
manifestIn = struct( ...
    'run_id', char(runId), ...
    'result_level', 'pilot_diagnostic', ...
    'data_asset_id', char(dataAssetId), ...
    'evaluator_version', evalVer, ...
    'clock_model', clockModel, ...
    'constellation_type', 'BDS_only_pilot_diagnostic', ...
    'metrics', metrics, ...
    'pipeline_entry', 'scripts_paper/S02b_paper_pilot_diagnostic.m', ...
    'forbidden_inputs_used', {{}}, ...
    'legacy_inputs_used', {{}}, ...
    'authorization_status', 'Round07B_AUTHORIZED', ...
    'official', false, ...
    'publication_grade', false, ...
    'notes', 'Round 07B Phase 1 pilot — 3x3 CN grid x 24h — diagnostic only; no conclusions');
manifestPath = write_result_manifest(manifestIn, root);

fprintf('  [7/7] smoke_extended_summary.json ...\n');
runRoot = fullfile(root, 'data', 'paper_results', char(runId));
summaryPath = fullfile(runRoot, 'smoke_extended_summary.json');
summary = struct( ...
    'run_id', char(runId), ...
    'result_level', 'pilot_diagnostic', ...
    'authorization_status', 'Round07B_AUTHORIZED', ...
    'bds_file', char(bdsFile), ...
    'evaluator_version', evalVer, ...
    'manifest_path', manifestPath, ...
    'grid', struct('lat_deg', latDeg, 'lon_deg', lonDeg, 'alt_m', 0, 'n_points', Ngrid), ...
    'time', struct('Nt', Nt, 'ref_epoch_utc', char(refTime), 'spacing_hours', 1), ...
    'n_alm_healthy', numel(alm), ...
    'pdop_stats', pdopStats, ...
    'nsat_visible', struct('min', metrics.nsat_visible_min, 'max', metrics.nsat_visible_max), ...
    'epoch_fraction_nsat_ge4', epochFracGe4, ...
    'fairness_self_check', 'PASS', ...
    'bridge_note', 'Phase 1 extended pilot; RNFC/Walker arms not executed in this script');
fid = fopen(summaryPath, 'w');
if fid < 0
    error('TWRNFC:paper:SummaryWriteFail', 'Could not write %s.', summaryPath);
end
c2 = onCleanup(@() fclose(fid));
fprintf(fid, '%s', jsonencode(summary));

fprintf('S02b_paper_pilot_diagnostic: complete\n');
fprintf('  run_root: %s\n', runRoot);
fprintf('  manifest: %s\n', manifestPath);
fprintf('  PDOP min=%.3f max=%.3f mean=%.3f valid_fraction=%.3f\n', ...
    pdopStats.min, pdopStats.max, pdopStats.mean, pdopStats.valid_fraction);
fprintf('  epoch_fraction_nsat_ge4=%.3f\n', epochFracGe4);
fprintf('  official=false publication_grade=false\n');
end

function local_assertPilotAcceptance(pdopStats, epochFracGe4)
if pdopStats.valid_fraction <= 0 || ~isfinite(pdopStats.mean)
    error('TWRNFC:paper:PilotAcceptanceFail', ...
        'PDOP valid_fraction must be > 0 (got %.3f).', pdopStats.valid_fraction);
end
if pdopStats.min < 1 || pdopStats.max > 100
    error('TWRNFC:paper:PilotAcceptanceFail', ...
        'PDOP range must lie in [1,100] for valid cells (min=%.3f max=%.3f).', ...
        pdopStats.min, pdopStats.max);
end
if epochFracGe4 <= 0.5
    error('TWRNFC:paper:PilotAcceptanceFail', ...
        'epoch_fraction_nsat_ge4 must be > 0.5 (got %.3f).', epochFracGe4);
end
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
