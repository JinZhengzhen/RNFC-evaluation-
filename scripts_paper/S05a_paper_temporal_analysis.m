%% S05a_paper_temporal_analysis.m
%S05A_PAPER_TEMPORAL_ANALYSIS  Round 07B Phase 5a: temporal/spatial PDOP gain from Phase 4 parity run.
%
%   Recomputes Ns=24, 3x3, 144x10min (same as S04 full); writes JSON analyses only.
%   result_level = pilot_diagnostic; no scientific conclusions.

function S05a_paper_temporal_analysis %#ok<DEFNU>
root = fileparts(fileparts(mfilename('fullpath')));
paperDir = fullfile(root, 'scripts_paper');
utilsDir = fullfile(paperDir, 'paper_utils');
addpath(utilsDir); %#ok<ADDPATH>
cPath = onCleanup(@() rmpath(utilsDir));

quick = local_envFlag('PAPER_S05A_QUICK');
fprintf('S05a_paper_temporal_analysis: Phase 5a (%s)\n', ternary(quick, 'quick', 'full'));

fprintf('  [1/8] S00_validate_paper_contracts ...\n');
cd(paperDir);
S00_validate_paper_contracts;

cd(root);
setup_paths();
evalVer = navperf.dop_evaluator_version();

runId = string(strtrim(getenv('PAPER_RUN_ID')));
if strlength(runId) == 0
    ts = datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd''T''HHmmss''Z');
    runId = string(ts) + "_temporal_analysis";
    runId = replace(runId, ":", "");
end
dataAssetId = string(strtrim(getenv('PAPER_DATA_ASSET_ID')));
if strlength(dataAssetId) == 0
    dataAssetId = "gnss_brdm_2025_125_01d_single_day";
end
phase4Ref = string(strtrim(getenv('PAPER_S05A_PHASE4_RUN_ID')));
if strlength(phase4Ref) == 0
    phase4Ref = "20260517T145809Z_leo_signal";
end

if quick
    Ns = 12;
    Nt = 12;
    dtMin = 10;
    nGridSide = 2;
else
    Ns = 24;
    Nt = 144;
    dtMin = 10;
    nGridSide = 3;
end

fprintf('  [2/8] hybrid PDOP matrices (Phase 4 parity, ref run %s) ...\n', phase4Ref);
M = local_computePhase4Matrices(root, Ns, Nt, dtMin, nGridSide, quick);

fprintf('  [3/8] temporal_analysis.json ...\n');
temporalDoc = local_buildTemporalAnalysis(M);

fprintf('  [4/8] spatial_analysis.json ...\n');
spatialDoc = local_buildSpatialAnalysis(M);

fprintf('  [5/8] visibility_comparison.json ...\n');
visDoc = local_buildVisibilityComparison(M);

runRoot = fullfile(root, 'data', 'paper_results', char(runId));
if ~isfolder(runRoot)
    mkdir(runRoot);
end

fprintf('  [6/8] write JSON + optional intermediate save ...\n');
local_writeJson(fullfile(runRoot, 'temporal_analysis.json'), temporalDoc);
local_writeJson(fullfile(runRoot, 'spatial_analysis.json'), spatialDoc);
local_writeJson(fullfile(runRoot, 'visibility_comparison.json'), visDoc);

if local_envFlag('PAPER_S05A_SAVE_INTERMEDIATE')
    save(fullfile(runRoot, 'analysis_intermediate.mat'), '-struct', 'M', ...
        'pdop_bds', 'pdop_walker', 'pdop_rnfc', 'vis_walker', 'vis_rnfc', ...
        't_arr', 'grid', 'Ns', 'Nt', 'dt_min', 'Np', 'Nd', 'h_km', '-v7');
end

clockModel = struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true);
metrics = struct( ...
    'Ns', M.Ns, 'Nt', M.Nt, 'n_grid', numel(M.grid.lat), ...
    'phase4_reference_run_id', char(phase4Ref), ...
    'full_day_walker_mean_gain', temporalDoc.full_day.walker.mean_gain, ...
    'full_day_rnfc_mean_gain', temporalDoc.full_day.rnfc.mean_gain, ...
    'walker_vis_mean', visDoc.walker_leo.vis_mean, ...
    'rnfc_vis_mean', visDoc.rnfc_leo.vis_mean);

fprintf('  [7/8] result_manifest ...\n');
manifestIn = struct( ...
    'run_id', char(runId), ...
    'result_level', 'pilot_diagnostic', ...
    'data_asset_id', char(dataAssetId), ...
    'evaluator_version', evalVer, ...
    'clock_model', clockModel, ...
    'constellation_type', 'BDS_LEO_temporal_spatial_pilot', ...
    'metrics', metrics, ...
    'pipeline_entry', 'scripts_paper/S05a_paper_temporal_analysis.m', ...
    'forbidden_inputs_used', {{}}, ...
    'legacy_inputs_used', {{}}, ...
    'authorization_status', 'Round07B_AUTHORIZED', ...
    'official', false, ...
    'publication_grade', false, ...
    'notes', sprintf('Phase 5a analysis; parity recompute; Phase4 ref=%s; not conclusion', phase4Ref));
write_result_manifest(manifestIn, root);

fprintf('S05a_paper_temporal_analysis: complete\n');
fprintf('  run_root: %s\n', runRoot);
fprintf('  full_day gain: Walker=%.4f RNFC=%.4f | vis mean W=%.2f R=%.2f\n', ...
    temporalDoc.full_day.walker.mean_gain, temporalDoc.full_day.rnfc.mean_gain, ...
    visDoc.walker_leo.vis_mean, visDoc.rnfc_leo.vis_mean);
end

function M = local_computePhase4Matrices(root, Ns, Nt, dtMin, nGridSide, quick)
RE = 6378137.0;
Np = 14;
Nd = 1;
iRad = deg2rad(55);
aLeo = orbit.rgt_semi_major_axis(Np, Nd, iRad, 'eccentricity', 0);
hLeo = (aLeo - RE) / 1000;
orbitCommon = struct('a', aLeo, 'e', 0, 'i', iRad, 'argp', 0);

bdsFile = local_find_bds_file(root);
almRaw = navperf.load_gnss_almanac(string(bdsFile), "BDS");
epochsRaw = [almRaw.epoch_utc];
epochsRaw = epochsRaw(isfinite(epochsRaw));
refTime = dateshift(min(epochsRaw), 'start', 'hour');
refTime.TimeZone = 'UTC';
almUnique = navperf.select_unique_almanac_records(almRaw, refTime);
alm = navperf.filter_healthy_almanac(navperf.filter_bds3_prn(almUnique));
if isempty(alm)
    error('TWRNFC:paper:S05aNoAlm', 'No healthy BDS after filter.');
end

t_arr = refTime + minutes((0:Nt - 1).' * dtMin);
t_arr.TimeZone = 'UTC';

latDeg = linspace(25, 45, nGridSide);
lonDeg = linspace(100, 120, nGridSide);
[LonG, LatG] = meshgrid(lonDeg, latDeg);
grid = struct('lat', deg2rad(LatG(:)), 'lon', deg2rad(LonG(:)), ...
    'alt', zeros(numel(LatG), 1), 'weights', ones(numel(LatG), 1), ...
    'name', "s05a_" + string(1:numel(LatG))');
Ngrid = numel(grid.lat);

accOpts = struct('min_elevation_deg', 10, 'sensor_half_angle_deg', 60, ...
    'use_RGT_periodicity', true, 'Np', Np, 'Nd', Nd, ...
    'precision', 'single', 'store_sat_ecef', true);

P = 4;
S = round(Ns / P);
F = 1;
walker = validate.build_walker_delta(Ns, P, S, F, aLeo, 0, iRad, 0, refTime);
[accWalker, ~] = coverage.compute_access(walker, grid, t_arr, accOpts);

pRnfc = local_pickRnfcParams(Ns, Np, Nd, quick);
cRnfc = rnfc.params_to_constellation(pRnfc, orbitCommon);
cRnfc.epoch_utc = refTime;
[accRnfc, ~] = coverage.compute_access(cRnfc, grid, t_arr, accOpts);

visOpts = struct('min_elevation_deg', 10, 'precision', 'single', 'store_sat_ecef', true);
visBDS = navperf.gnss_visibility(alm, grid, t_arr, visOpts);
accEmpty = struct('visible', false(Ngrid, 0, Nt), ...
    'elevation', nan(Ngrid, 0, Nt, 'single'), 't_arr', t_arr, ...
    'meta', struct('sat_ecef', zeros(3, 0, Nt, 'single')));
dopBdsOpts = struct('system_id_GNSS', repmat("BDS", numel(alm), 1), ...
    'clock_per_system', true, 'frame', "ENU", 'use_parallel', false);
dopBDS = navperf.dop_timeseries(accEmpty, visBDS, grid, t_arr, dopBdsOpts);
dopW = local_hybridDop(accWalker, visBDS, grid, t_arr, Ns, numel(alm));
dopR = local_hybridDop(accRnfc, visBDS, grid, t_arr, Ns, numel(alm));

M = struct();
M.pdop_bds = double(dopBDS.PDOP);
M.pdop_walker = double(dopW.PDOP);
M.pdop_rnfc = double(dopR.PDOP);
M.vis_walker = accWalker.visible;
M.vis_rnfc = accRnfc.visible;
M.t_arr = t_arr;
M.grid = grid;
M.Ns = Ns;
M.Nt = Nt;
M.dt_min = dtMin;
M.Np = Np;
M.Nd = Nd;
M.h_km = hLeo;
M.n_grid_side = nGridSide;
end

function doc = local_buildTemporalAnalysis(M)
gainW = local_validGain(M.pdop_bds, M.pdop_walker);
gainR = local_validGain(M.pdop_bds, M.pdop_rnfc);
gEpochW = mean(gainW, 1, 'omitnan');
gEpochR = mean(gainR, 1, 'omitnan');

tLocal = M.t_arr + hours(8);
hLoc = hour(tLocal);
maskMorning = hLoc >= 7 & hLoc < 9;
maskEvening = hLoc >= 17 & hLoc < 19;
maskNon = ~(maskMorning | maskEvening);
maskFull = true(size(hLoc));

doc = struct();
doc.phase4_parity = struct('Ns', M.Ns, 'Nt', M.Nt, 'n_grid', numel(M.grid.lat), ...
    'dt_min', M.dt_min, 'commute_timezone', 'UTC+8');
doc.full_day = local_segmentBlock(gEpochW, gEpochR, maskFull);
doc.morning_commute_utc8_0700_0900 = local_segmentBlock(gEpochW, gEpochR, maskMorning);
doc.evening_commute_utc8_1700_1900 = local_segmentBlock(gEpochW, gEpochR, maskEvening);
doc.non_commute = local_segmentBlock(gEpochW, gEpochR, maskNon);
doc.note = 'Gain = BDS-only PDOP minus hybrid PDOP; positive mean_gain indicates lower hybrid PDOP.';
end

function blk = local_segmentBlock(gEpochW, gEpochR, mask)
if ~any(mask)
    blk = struct('walker', local_emptyArmStats(), 'rnfc', local_emptyArmStats(), ...
        'n_epochs_in_segment', 0);
    return
end
gw = gEpochW(mask);
gr = gEpochR(mask);
blk = struct( ...
    'walker', local_armStats(gw), ...
    'rnfc', local_armStats(gr), ...
    'n_epochs_in_segment', sum(mask));
end

function s = local_armStats(gEpoch)
g = gEpoch(isfinite(gEpoch));
if isempty(g)
    s = local_emptyArmStats();
    return
end
s = struct( ...
    'mean_gain', mean(g), ...
    'max_gain', max(g), ...
    'pct_epochs_positive', 100 * mean(g > 0));
end

function s = local_emptyArmStats()
s = struct('mean_gain', 0, 'max_gain', 0, 'pct_epochs_positive', 0);
end

function doc = local_buildSpatialAnalysis(M)
gainW = local_validGain(M.pdop_bds, M.pdop_walker);
gainR = local_validGain(M.pdop_bds, M.pdop_rnfc);
gGridW = mean(gainW, 2, 'omitnan');
gGridR = mean(gainR, 2, 'omitnan');
Ngrid = numel(M.grid.lat);
pts(Ngrid) = struct('lat', [], 'lon', [], 'walker_mean_gain', [], ...
    'rnfc_mean_gain', [], 'walker_pct_positive', [], 'rnfc_pct_positive', []);
for k = 1:Ngrid
    pts(k).lat = rad2deg(M.grid.lat(k));
    pts(k).lon = rad2deg(M.grid.lon(k));
    pts(k).walker_mean_gain = gGridW(k);
    pts(k).rnfc_mean_gain = gGridR(k);
    pts(k).walker_pct_positive = 100 * mean(gainW(k, :) > 0, 'omitnan');
    pts(k).rnfc_pct_positive = 100 * mean(gainR(k, :) > 0, 'omitnan');
end
[bestW, ixWb] = max(gGridW);
[worstW, ixWw] = min(gGridW);
[bestR, ixRb] = max(gGridR);
[worstR, ixRw] = min(gGridR);
doc = struct( ...
    'per_grid_point', pts, ...
    'best_grid_walker', local_gridRef(M.grid, ixWb, bestW), ...
    'worst_grid_walker', local_gridRef(M.grid, ixWw, worstW), ...
    'best_grid_rnfc', local_gridRef(M.grid, ixRb, bestR), ...
    'worst_grid_rnfc', local_gridRef(M.grid, ixRw, worstR));
end

function r = local_gridRef(grid, ix, gain)
r = struct('lat', rad2deg(grid.lat(ix)), 'lon', rad2deg(grid.lon(ix)), 'mean_gain', gain);
end

function doc = local_buildVisibilityComparison(M)
visW = squeeze(sum(M.vis_walker, 2));
visR = squeeze(sum(M.vis_rnfc, 2));
if isvector(visW) && size(visW, 2) == M.Nt
    visW = reshape(visW, [], M.Nt);
    visR = reshape(visR, [], M.Nt);
end
doc = struct( ...
    'walker_leo', local_visArm(M.Ns, visW), ...
    'rnfc_leo', local_visArm(M.Ns, visR), ...
    'note', 'RNFC and Walker have different phase distributions affecting regional visibility');
end

function arm = local_visArm(Ns, visCount)
arm = struct( ...
    'Ns', Ns, ...
    'vis_mean', mean(visCount(:)), ...
    'vis_max', max(visCount(:)), ...
    'pct_ge1', 100 * nnz(visCount >= 1) / numel(visCount), ...
    'pct_ge2', 100 * nnz(visCount >= 2) / numel(visCount));
end

function gain = local_validGain(pdopBds, pdopHyb)
gain = pdopBds - pdopHyb;
ok = isfinite(pdopBds) & isfinite(pdopHyb) & pdopBds >= 1 & pdopBds <= 100 ...
    & pdopHyb >= 1 & pdopHyb <= 100;
gain(~ok) = NaN;
end

function p = local_pickRnfcParams(Ns, Np, Nd, quick)
enumTic = tic;
maxSec = 300;
if quick
    maxSec = 60;
end
constSet = rnfc.enumerate_all(Ns, [Np, Nd], 'deduplicate', true, 'verbose', false);
if isempty(constSet)
    for NpTry = [15, 13]
        constSet = rnfc.enumerate_all(Ns, [NpTry, Nd], 'deduplicate', true, 'verbose', false);
        if ~isempty(constSet)
            break
        end
    end
end
if isempty(constSet)
    error('TWRNFC:paper:S05aNoRnfc', 'No RNFC params for Ns=%d.', Ns);
end
if toc(enumTic) > maxSec
    fprintf('    enumerate exceeded %.0f s — using candidate 1\n', maxSec);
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

function local_writeJson(path, s)
fid = fopen(path, 'w');
if fid < 0
    error('TWRNFC:paper:JsonWriteFail', 'Could not write %s.', path);
end
c = onCleanup(@() fclose(fid));
fprintf(fid, '%s', jsonencode(s));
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
