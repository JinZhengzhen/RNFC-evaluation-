%% S04_paper_leo_signal.m
%S04_PAPER_LEO_SIGNAL  Round 07B Phase 4: Ns=24, 10-min x 24h, LEO visibility + hybrid DOP.
%
%   Step 1: visibility diagnostic (Walker-24). Step 2: DOP if coverage gate passes.
%   result_level = pilot_diagnostic; no scientific conclusions.

function S04_paper_leo_signal %#ok<DEFNU>
root = fileparts(fileparts(mfilename('fullpath')));
paperDir = fullfile(root, 'scripts_paper');
utilsDir = fullfile(paperDir, 'paper_utils');
addpath(utilsDir); %#ok<ADDPATH>
cPath = onCleanup(@() rmpath(utilsDir));

quick = local_envFlag('PAPER_S04_QUICK');
forceDop = local_envFlag('PAPER_S04_FORCE_DOP');
fprintf('S04_paper_leo_signal: Phase 4 LEO signal (%s)\n', ternary(quick, 'quick', 'full'));

fprintf('  [1/11] S00_validate_paper_contracts ...\n');
cd(paperDir);
S00_validate_paper_contracts;

cd(root);
setup_paths();
evalVer = navperf.dop_evaluator_version();
RE = 6378137.0;
Np = 14;
Nd = 1;
iRad = deg2rad(55);
aLeo = orbit.rgt_semi_major_axis(Np, Nd, iRad, 'eccentricity', 0);
hLeo = (aLeo - RE) / 1000;

if quick
    Ns = 12;
    Nt = 12;
    dtMin = 10;
    nGridSide = 2;
else
    Ns = 24;
    Nt = 144;
    dtMin = 10;
    nGridSide = local_envScalar('PAPER_S04_GRID_SIDE', 3);
end
nsEnv = strtrim(getenv('PAPER_S04_NS'));
if strlength(nsEnv) > 0
    Ns = round(str2double(nsEnv));
end

runId = string(strtrim(getenv('PAPER_RUN_ID')));
if strlength(runId) == 0
    ts = datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd''T''HHmmss''Z');
    runId = string(ts) + "_leo_signal";
    runId = replace(runId, ":", "");
end
dataAssetId = string(strtrim(getenv('PAPER_DATA_ASSET_ID')));
if strlength(dataAssetId) == 0
    dataAssetId = "gnss_brdm_2025_125_01d_single_day";
end

orbitCommon = struct('a', aLeo, 'e', 0, 'i', iRad, 'argp', 0);

%% BDS + grid + time
fprintf('  [2/11] BDS + grid (%dx%d) + t_arr (%d x %d min) ...\n', nGridSide, nGridSide, Nt, dtMin);
bdsFile = local_find_bds_file(root);
almRaw = navperf.load_gnss_almanac(string(bdsFile), "BDS");
epochsRaw = [almRaw.epoch_utc];
epochsRaw = epochsRaw(isfinite(epochsRaw));
refTime = dateshift(min(epochsRaw), 'start', 'hour');
refTime.TimeZone = 'UTC';
almUnique = navperf.select_unique_almanac_records(almRaw, refTime);
alm = navperf.filter_healthy_almanac(navperf.filter_bds3_prn(almUnique));
if isempty(alm)
    error('TWRNFC:paper:S04NoAlm', 'No healthy BDS after filter.');
end

t_arr = refTime + minutes((0:Nt - 1).' * dtMin);
t_arr.TimeZone = 'UTC';

latDeg = linspace(25, 45, nGridSide);
lonDeg = linspace(100, 120, nGridSide);
[LonG, LatG] = meshgrid(lonDeg, latDeg);
grid = struct('lat', deg2rad(LatG(:)), 'lon', deg2rad(LonG(:)), ...
    'alt', zeros(numel(LatG), 1), 'weights', ones(numel(LatG), 1), ...
    'name', "s04_" + string(1:numel(LatG))');
Ngrid = numel(grid.lat);

accOpts = struct('min_elevation_deg', 10, 'sensor_half_angle_deg', 60, ...
    'use_RGT_periodicity', true, 'Np', Np, 'Nd', Nd, ...
    'precision', 'single', 'store_sat_ecef', true);

%% Walker-24 (or Ns)
P = 4;
S = Ns / P;
if abs(S - round(S)) > 1e-9
    error('TWRNFC:paper:S04Walker', 'Ns=%d not divisible by P=%d.', Ns, P);
end
S = round(S);
F = 1;
fprintf('  [3/11] Walker-δ Ns=%d (P=%d,S=%d,F=%d) visibility diagnostic ...\n', Ns, P, S, F);
walker = validate.build_walker_delta(Ns, P, S, F, aLeo, 0, iRad, 0, refTime);
[accWalker, ~] = coverage.compute_access(walker, grid, t_arr, accOpts);
visCount = squeeze(sum(accWalker.visible, 2));
if isvector(visCount) && size(visCount, 2) == Nt
    visCount = reshape(visCount, [], Nt);
end

visDiag = struct( ...
    'Ns', Ns, 'Np', Np, 'Nd', Nd, 'a_km', aLeo / 1000, 'h_km', hLeo, ...
    'grid_size', Ngrid, 'n_grid_side', nGridSide, 'Nt', Nt, 'dt_min', dtMin, ...
    'min_elevation_deg', accOpts.min_elevation_deg, ...
    'leo_vis_count_min', min(visCount(:)), ...
    'leo_vis_count_max', max(visCount(:)), ...
    'leo_vis_count_mean', mean(visCount(:)), ...
    'pct_at_least_1_leo_visible', 100 * mean(visCount(:) >= 1), ...
    'pct_at_least_2_leo_visible', 100 * mean(visCount(:) >= 2), ...
    'walker_config', struct('P', P, 'S', S, 'F', F));

fprintf('    LEO vis: min=%d max=%d mean=%.2f | >=1: %.1f%% | >=2: %.1f%%\n', ...
    visDiag.leo_vis_count_min, visDiag.leo_vis_count_max, visDiag.leo_vis_count_mean, ...
    visDiag.pct_at_least_1_leo_visible, visDiag.pct_at_least_2_leo_visible);

visGate = visDiag.leo_vis_count_mean > 0.5 && visDiag.pct_at_least_1_leo_visible > 20;
runDop = visGate || forceDop;
if ~runDop
    fprintf('  [4/11] visibility gate NOT met — skipping hybrid DOP (set PAPER_S04_FORCE_DOP=1 to override)\n');
else
    fprintf('  [4/11] visibility gate met — continuing hybrid DOP\n');
end

runRoot = fullfile(root, 'data', 'paper_results', char(runId));
if ~isfolder(runRoot)
    mkdir(runRoot);
end
local_writeJson(fullfile(runRoot, 'visibility_diagnostic.json'), visDiag);

clockModel = struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true);
fairBaseline = struct('data_asset_id', char(dataAssetId), 'evaluator_version', evalVer, ...
    'clock_model', clockModel, 'grid_lat', grid.lat, 'grid_lon', grid.lon, ...
    'grid_alt', grid.alt, 't_arr', t_arr);

comparison = struct( ...
    'phase3_reference', struct('Ns', 6, 'Nt', 24, 'dt_min', 60, 'note', 'Phase 3 had no LEO DOP delta'), ...
    'phase4_rgt', struct('Np', Np, 'Nd', Nd, 'a_km', aLeo / 1000, 'h_km', hLeo), ...
    'visibility_gate_pass', visGate, ...
    'hybrid_dop_ran', runDop, ...
    'note', 'Numeric only; no winner/loser conclusion.');

fairnessDoc = struct('baseline', fairBaseline, 'entries', [], 'all_pass', true);

if runDop
    fprintf('  [5/11] BDS visibility + dop_timeseries (BDS-only) ...\n');
    visOpts = struct('min_elevation_deg', 10, 'precision', 'single', 'store_sat_ecef', true);
    visBDS = navperf.gnss_visibility(alm, grid, t_arr, visOpts);
    accEmpty = struct('visible', false(Ngrid, 0, Nt), ...
        'elevation', nan(Ngrid, 0, Nt, 'single'), 't_arr', t_arr, ...
        'meta', struct('sat_ecef', zeros(3, 0, Nt, 'single')));
    dopBdsOpts = struct('system_id_GNSS', repmat("BDS", numel(alm), 1), ...
        'clock_per_system', true, 'frame', "ENU", 'use_parallel', false);
    dopBDS = navperf.dop_timeseries(accEmpty, visBDS, grid, t_arr, dopBdsOpts);
    bdsStats = local_pdopStats(double(dopBDS.PDOP));

    fprintf('  [6/11] RNFC Ns=%d candidate ...\n', Ns);
    pRnfc = local_pickRnfcParams(Ns, Np, Nd, quick);
    cRnfc = rnfc.params_to_constellation(pRnfc, orbitCommon);
    cRnfc.epoch_utc = refTime;
    [accRnfc, ~] = coverage.compute_access(cRnfc, grid, t_arr, accOpts);
    rnfcVis = squeeze(sum(accRnfc.visible, 2));
    fprintf('    RNFC LEO vis mean=%.2f (Walker mean=%.2f)\n', mean(rnfcVis(:)), visDiag.leo_vis_count_mean);

    fprintf('  [7/11] hybrid dop_timeseries Walker / RNFC ...\n');
    dopW = local_hybridDop(accWalker, visBDS, grid, t_arr, Ns, numel(alm));
    dopR = local_hybridDop(accRnfc, visBDS, grid, t_arr, Ns, numel(alm));
    wStats = local_pdopStats(double(dopW.PDOP));
    rStats = local_pdopStats(double(dopR.PDOP));

    fprintf('  [8/11] assert_fairness (Walker vs RNFC, independent configs) ...\n');
    dopHybridOpts = struct( ...
        'system_id_LEO', repmat("LEO", Ns, 1), ...
        'system_id_GNSS', repmat("BDS", numel(alm), 1), ...
        'clock_per_system', true, 'frame', "ENU", 'use_parallel', false);
    [fairWalker, fairRnfc] = build_fairness_config_pair(dataAssetId, evalVer, ...
        dopHybridOpts, grid, accWalker.t_arr, accRnfc.t_arr);
    fOut = assert_fairness(fairWalker, fairRnfc);
    fairnessDoc.entries = struct('pair', "walker_vs_rnfc", 'type', "fairness", ...
        'all_pass', fOut.all_pass, 'walker_arm', fairWalker.arm, 'rnfc_arm', fairRnfc.arm);
    fairnessDoc.all_pass = fOut.all_pass;

    impW = 100 * (bdsStats.mean - wStats.mean) / max(bdsStats.mean, eps);
    impR = 100 * (bdsStats.mean - rStats.mean) / max(bdsStats.mean, eps);

    comparison.bds_only_pdop = bdsStats;
    comparison.walker24_hybrid_pdop = wStats;
    comparison.rnfc24_hybrid_pdop = rStats;
    comparison.pdop_improvement_walker_pct = impW;
    comparison.pdop_improvement_rnfc_pct = impR;
    comparison.leo_epochs_with_gain_walker_pct = local_pctEpochsImproved(double(dopBDS.PDOP), double(dopW.PDOP));
    comparison.leo_epochs_with_gain_rnfc_pct = local_pctEpochsImproved(double(dopBDS.PDOP), double(dopR.PDOP));

    fprintf('    BDS mean=%.3f | Walker hybrid=%.3f (Δ%%=%.2f) | RNFC hybrid=%.3f (Δ%%=%.2f)\n', ...
        bdsStats.mean, wStats.mean, impW, rStats.mean, impR);

    metrics = struct( ...
        'Ns', Ns, 'Nt', Nt, 'dt_min', dtMin, 'h_km', hLeo, ...
        'bds_pdop_mean', bdsStats.mean, ...
        'walker_pdop_mean', wStats.mean, ...
        'rnfc_pdop_mean', rStats.mean, ...
        'pdop_improvement_walker_pct', impW, ...
        'pdop_improvement_rnfc_pct', impR, ...
        'visibility_mean', visDiag.leo_vis_count_mean, ...
        'fairness_all_pass', fOut.all_pass);
else
    metrics = struct('Ns', Ns, 'visibility_mean', visDiag.leo_vis_count_mean, ...
        'hybrid_dop_skipped', true, 'visibility_gate_pass', visGate);
end

fprintf('  [9/11] write comparison + fairness ...\n');
local_writeJson(fullfile(runRoot, 'comparison_summary.json'), comparison);
local_writeJson(fullfile(runRoot, 'fairness_check.json'), fairnessDoc);

fprintf('  [10/11] result_manifest ...\n');
manifestIn = struct( ...
    'run_id', char(runId), ...
    'result_level', 'pilot_diagnostic', ...
    'data_asset_id', char(dataAssetId), ...
    'evaluator_version', evalVer, ...
    'clock_model', clockModel, ...
    'constellation_type', 'BDS_LEO_signal_pilot', ...
    'metrics', metrics, ...
    'pipeline_entry', 'scripts_paper/S04_paper_leo_signal.m', ...
    'forbidden_inputs_used', {{}}, ...
    'legacy_inputs_used', {{}}, ...
    'authorization_status', 'Round07B_AUTHORIZED', ...
    'official', false, ...
    'publication_grade', false, ...
    'notes', 'Phase 4 LEO visibility + optional hybrid DOP; not conclusion');
write_result_manifest(manifestIn, root);

fprintf('S04_paper_leo_signal: complete\n');
fprintf('  run_root: %s\n', runRoot);
fprintf('  visibility_gate=%d hybrid_dop_ran=%d\n', visGate, runDop);
end

function pct = local_pctEpochsImproved(pdopBds, pdopHyb)
% Fraction of (grid,epoch) where hybrid finite and strictly lower than BDS-only.
ok = isfinite(pdopBds) & isfinite(pdopHyb);
if ~any(ok(:))
    pct = 0;
    return
end
pct = 100 * mean(pdopHyb(ok) < pdopBds(ok));
end

function p = local_pickRnfcParams(Ns, Np, Nd, quick)
enumTic = tic;
maxSec = 300;
if quick
    maxSec = 60;
end
fprintf('    enumerate_all(%d, [%d,%d]) ...\n', Ns, Np, Nd);
constSet = rnfc.enumerate_all(Ns, [Np, Nd], 'deduplicate', true, 'verbose', false);
if ~isempty(constSet) && toc(enumTic) <= maxSec
    p = constSet(1);
    fprintf('    using enumerate candidate 1 (%.1f s, %d total)\n', toc(enumTic), numel(constSet));
    return
end
fprintf('    enumerate slow/empty (%.1f s) — retry minimal dedupe\n', toc(enumTic));
constSet = rnfc.enumerate_all(Ns, [Np, Nd], 'deduplicate', false, 'verbose', false);
if isempty(constSet)
    error('TWRNFC:paper:S04NoRnfc', 'No RNFC params for Ns=%d Np=%d Nd=%d.', Ns, Np, Nd);
end
p = constSet(1);
end

function dopTab = local_hybridDop(accLEO, visBDS, grid, t_arr, Ns, nBds)
dopHybridOpts = struct( ...
    'system_id_LEO', repmat("LEO", Ns, 1), ...
    'system_id_GNSS', repmat("BDS", nBds, 1), ...
    'clock_per_system', true, 'frame', "ENU", 'use_parallel', false);
dopTab = navperf.dop_timeseries(accLEO, visBDS, grid, t_arr, dopHybridOpts);
end

function stats = local_pdopStats(pdop)
valid = isfinite(pdop) & pdop >= 1 & pdop <= 100;
stats = struct( ...
    'min', min(pdop(valid), [], 'omitnan'), ...
    'max', max(pdop(valid), [], 'omitnan'), ...
    'mean', mean(pdop(valid), 'omitnan'), ...
    'pct_valid', 100 * sum(valid(:)) / numel(pdop));
end

function local_writeJson(path, s)
fid = fopen(path, 'w');
if fid < 0
    error('TWRNFC:paper:JsonWriteFail', 'Could not write %s.', path);
end
c = onCleanup(@() fclose(fid));
fprintf(fid, '%s', jsonencode(s));
end

function v = local_envScalar(name, defaultVal)
raw = strtrim(getenv(name));
if strlength(raw) == 0
    v = defaultVal;
else
    v = str2double(raw);
end
end

function s = ternary(cond, a, b)
if cond, s = a; else, s = b; end
end

function tf = local_envFlag(name)
tf = strcmpi(strtrim(getenv(name)), '1') || strcmpi(strtrim(getenv(name)), 'true');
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
