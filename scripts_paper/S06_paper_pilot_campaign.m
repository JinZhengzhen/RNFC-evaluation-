%% S06_paper_pilot_campaign.m
%S06_PAPER_PILOT_CAMPAIGN  Round 07B Phase 6: integrated pilot_diagnostic campaign.
%
%   7x7 grid, 288x5min epochs, 5 Walker + up to 5 RNFC. Structured JSON + README.
%   result_level = pilot_diagnostic; descriptive numbers only; no conclusions.

function S06_paper_pilot_campaign %#ok<DEFNU>
root = fileparts(fileparts(mfilename('fullpath')));
paperDir = fullfile(root, 'scripts_paper');
utilsDir = fullfile(paperDir, 'paper_utils');
addpath(utilsDir); %#ok<ADDPATH>
cPath = onCleanup(@() rmpath(utilsDir));

quick = local_envFlag('PAPER_S06_QUICK');
fprintf('S06_paper_pilot_campaign: Phase 6 pilot campaign (%s)\n', ternary(quick, 'quick', 'full'));

fprintf('  [1/10] S00_validate_paper_contracts ...\n');
cd(paperDir);
S00_validate_paper_contracts;

cd(root);
setup_paths();
evalVer = navperf.dop_evaluator_version();
RE = 6378137.0;
Ns = 24;
Np = 14;
Nd = 1;
iRad55 = deg2rad(55);
aRgt = orbit.rgt_semi_major_axis(Np, Nd, iRad55, 'eccentricity', 0);
hKm = (aRgt - RE) / 1000;
orbitCommon = struct('a', aRgt, 'e', 0, 'i', iRad55, 'argp', 0);

if quick
    latDeg = linspace(22, 45, 3);
    lonDeg = linspace(98, 122, 3);
    dtMin = 10;
    Nt = 12;
else
    latDeg = linspace(18, 50, 7);
    lonDeg = linspace(95, 125, 7);
    dtMin = 5;
    Nt = 288;
end

runId = string(strtrim(getenv('PAPER_RUN_ID')));
if strlength(runId) == 0
    ts = datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd''T''HHmmss''Z');
    runId = string(ts) + "_pilot_campaign";
    runId = replace(runId, ":", "");
end
dataAssetId = string(strtrim(getenv('PAPER_DATA_ASSET_ID')));
if strlength(dataAssetId) == 0
    dataAssetId = "gnss_brdm_2025_125_01d_single_day";
end

fprintf('  [2/10] BDS + grid (%d pts) + t_fine (%d x %d min) ...\n', ...
    numel(latDeg) * numel(lonDeg), Nt, dtMin);
ticCamp = tic;
bdsFile = local_find_bds_file(root);
almRaw = navperf.load_gnss_almanac(string(bdsFile), "BDS");
epochsRaw = [almRaw.epoch_utc];
epochsRaw = epochsRaw(isfinite(epochsRaw));
refTime = dateshift(min(epochsRaw), 'start', 'hour');
refTime.TimeZone = 'UTC';
almUnique = navperf.select_unique_almanac_records(almRaw, refTime);
alm = navperf.filter_healthy_almanac(navperf.filter_bds3_prn(almUnique));
if isempty(alm)
    error('TWRNFC:paper:S06NoAlm', 'No healthy BDS after filter.');
end

t_fine = refTime + minutes((0:Nt - 1).' * dtMin);
t_fine.TimeZone = 'UTC';

[LonG, LatG] = meshgrid(lonDeg, latDeg);
grid = struct('lat', deg2rad(LatG(:)), 'lon', deg2rad(LonG(:)), ...
    'alt', zeros(numel(LatG), 1), 'weights', ones(numel(LatG), 1), ...
    'name', "s06_" + string(1:numel(LatG)));
latDegGrid = rad2deg(grid.lat(:));
lonDegGrid = rad2deg(grid.lon(:));
Ngrid = numel(grid.lat);

visOpts = struct('min_elevation_deg', 10, 'precision', 'single', 'store_sat_ecef', true);
visBDS = navperf.gnss_visibility(alm, grid, t_fine, visOpts);
accEmpty = struct('visible', false(Ngrid, 0, Nt), ...
    'elevation', nan(Ngrid, 0, Nt, 'single'), 't_arr', t_fine, ...
    'meta', struct('sat_ecef', zeros(3, 0, Nt, 'single')));
dopBdsOpts = struct('system_id_GNSS', repmat("BDS", numel(alm), 1), ...
    'clock_per_system', true, 'frame', "ENU", 'use_parallel', false);
dopBDS = navperf.dop_timeseries(accEmpty, visBDS, grid, t_fine, dopBdsOpts);
pdopBds = double(dopBDS.PDOP);
bdsGlobal = local_globalStats(pdopBds);

accOpts = struct('min_elevation_deg', 10, 'sensor_half_angle_deg', 60, ...
    'use_RGT_periodicity', true, 'Np', Np, 'Nd', Nd, ...
    'precision', 'single', 'store_sat_ecef', true);

walkerSpecs = local_walkerCampaignSpecs();
rnfcSet = local_resolveRnfcCampaign(Ns, quick);
nWalker = numel(walkerSpecs);
nRnfc = numel(rnfcSet);
nCand = nWalker + nRnfc;

clockModel = struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true);
dopHybridOpts = struct( ...
    'system_id_LEO', repmat("LEO", Ns, 1), ...
    'system_id_GNSS', repmat("BDS", numel(alm), 1), ...
    'clock_per_system', true, 'frame', "ENU", 'use_parallel', false);
fairBaseline = struct('data_asset_id', char(dataAssetId), 'evaluator_version', evalVer, ...
    'clock_model', clockModel, 'grid_lat', grid.lat, 'grid_lon', grid.lon, ...
    'grid_alt', grid.alt, 't_arr', t_fine);

nPairs = min(5, min(nWalker, nRnfc));
fprintf('  [3/10] assert_fairness BEFORE DOP (%d pairs) ...\n', nPairs);
fairnessEntries(nPairs) = struct('pair', '', 'walker_id', '', 'rnfc_id', '', ...
    'all_pass', false, 'walker_arm', '', 'rnfc_arm', '');
for k = 1:nPairs
    [cfgWalker, cfgRnfc] = build_fairness_config_pair(dataAssetId, evalVer, ...
        dopHybridOpts, grid, t_fine, t_fine);
    fOut = assert_fairness(cfgWalker, cfgRnfc);
    fairnessEntries(k) = struct('pair', sprintf('W%d_R%d', k, k), ...
        'walker_id', char(walkerSpecs(k).id), 'rnfc_id', char("R" + k), ...
        'all_pass', fOut.all_pass, 'walker_arm', cfgWalker.arm, 'rnfc_arm', cfgRnfc.arm);
end
allFairPass = all([fairnessEntries.all_pass]);

fprintf('  [4/10] evaluate %d candidates (%d Walker + %d RNFC) ...\n', nCand, nWalker, nRnfc);
timeSlots = local_timeSlotDefs();
slotNames = {timeSlots.name};

candCell = cell(nCand, 1);
detTempCell = cell(nCand, 1);
detSpatCell = cell(nCand, 1);
visCell = cell(nCand, 1);
pdopArchive = struct();

candIx = 0;
for w = 1:nWalker
    sp = walkerSpecs(w);
    candIx = candIx + 1;
    fprintf('    %s Walker %s ...\n', sp.id, sp.label);
    walker = validate.build_walker_delta(Ns, sp.P, sp.S, sp.F, ...
        orbitCommon.a, orbitCommon.e, orbitCommon.i, orbitCommon.argp, refTime);
    [accK, ~] = coverage.compute_access(walker, grid, t_fine, accOpts);
    dopK = local_hybridDop(accK, visBDS, grid, t_fine, Ns, numel(alm));
    pdopK = double(dopK.PDOP);
    pdopArchive.(matlab.lang.makeValidName(char(sp.id))) = pdopK;
    visCount = local_visCountMatrix(accK.visible, Nt);
    [candCell{candIx}, detTempCell{candIx}, detSpatCell{candIx}, visCell{candIx}] = ...
        local_analyzeCandidate(char(sp.id), 'walker', local_walkerParamsUnified(Ns, sp, Np, Nd, hKm), ...
        pdopBds, pdopK, visCount, t_fine, latDegGrid, lonDegGrid, timeSlots);
end

for r = 1:nRnfc
    p = rnfcSet(r);
    candIx = candIx + 1;
    rid = sprintf('R%d', r);
    fprintf('    %s RNFC (Np=%d NOmega=%d) ...\n', rid, p.Np, p.NOmega);
    oc = orbitCommon;
    cR = rnfc.params_to_constellation(p, oc);
    cR.epoch_utc = refTime;
    [accK, ~] = coverage.compute_access(cR, grid, t_fine, accOpts);
    dopK = local_hybridDop(accK, visBDS, grid, t_fine, Ns, numel(alm));
    pdopK = double(dopK.PDOP);
    pdopArchive.(matlab.lang.makeValidName(rid)) = pdopK;
    visCount = local_visCountMatrix(accK.visible, Nt);
    [candCell{candIx}, detTempCell{candIx}, detSpatCell{candIx}, visCell{candIx}] = ...
        local_analyzeCandidate(rid, 'rnfc', local_rnfcParamsUnified(p, hKm), ...
        pdopBds, pdopK, visCount, t_fine, latDegGrid, lonDegGrid, timeSlots);
end

candidates = local_cellToStructArray(candCell);
detTemporal = local_cellToStructArray(detTempCell);
detSpatial = local_cellToStructArray(detSpatCell);
visStruct = local_cellToStructArray(visCell);

fprintf('    compute wall time: %.1f s\n', toc(ticCamp));

fprintf('  [5/10] assemble JSON documents ...\n');
runRoot = fullfile(root, 'data', 'paper_results', char(runId));
if ~isfolder(runRoot)
    mkdir(runRoot);
end

campaign = struct( ...
    'campaign_id', char(runId), ...
    'result_level', 'pilot_diagnostic', ...
    'parameters', struct( ...
    'Ns', Ns, 'Np', Np, 'Nd', Nd, 'h_km', hKm, ...
    'grid_size', Ngrid, 'n_grid_side_lat', numel(latDeg), 'n_grid_side_lon', numel(lonDeg), ...
    'lat_range', [min(latDeg), max(latDeg)], 'lon_range', [min(lonDeg), max(lonDeg)], ...
    'n_epochs', Nt, 'dt_min', dtMin, 'n_walker', nWalker, 'n_rnfc', nRnfc, ...
    'quick_mode', quick), ...
    'bds_baseline', bdsGlobal, ...
    'candidates', candidates, ...
    'note', 'pilot_diagnostic campaign; descriptive metrics only; not a paper conclusion');

detailedTemporal = struct('time_slot_names', {slotNames}, 'candidates', detTemporal);
gridPoints(Ngrid) = struct('lat', [], 'lon', []);
for k = 1:Ngrid
    gridPoints(k) = struct('lat', latDegGrid(k), 'lon', lonDegGrid(k));
end
detailedSpatial = struct('grid_points', gridPoints, 'candidates', detSpatial);
visibilityStructure = struct('candidates', visStruct, ...
    'note', 'Walker vs RNFC visibility structure comparison');

fairnessDoc = struct('baseline', fairBaseline, 'entries', fairnessEntries, ...
    'all_pass', allFairPass, 'n_pairs', nPairs);

fprintf('  [6/10] write JSON ...\n');
local_writeJson(fullfile(runRoot, 'campaign_summary.json'), campaign);
local_writeJson(fullfile(runRoot, 'detailed_temporal.json'), detailedTemporal);
local_writeJson(fullfile(runRoot, 'detailed_spatial.json'), detailedSpatial);
local_writeJson(fullfile(runRoot, 'visibility_structure.json'), visibilityStructure);
local_writeJson(fullfile(runRoot, 'fairness_check.json'), fairnessDoc);

fprintf('  [6b/10] save full PDOP matrices ...\n');
pdop = pdopArchive;
save(fullfile(runRoot, 'pdop_full_matrix.mat'), 'pdop', '-v7.3');

fprintf('  [7/10] PILOT_DIAGNOSIS_README.md ...\n');
local_writePilotReadme(runRoot, campaign, char(datetime('now', 'TimeZone', 'UTC')));

fprintf('  [8/10] result_manifest ...\n');
metrics = struct( ...
    'n_candidates', nCand, 'bds_pdop_mean', bdsGlobal.pdop_mean, ...
    'fairness_all_pass', allFairPass, 'compute_seconds', toc(ticCamp));
manifestIn = struct( ...
    'run_id', char(runId), ...
    'result_level', 'pilot_diagnostic', ...
    'data_asset_id', char(dataAssetId), ...
    'evaluator_version', evalVer, ...
    'clock_model', clockModel, ...
    'constellation_type', 'BDS_LEO_pilot_campaign', ...
    'metrics', metrics, ...
    'pipeline_entry', 'scripts_paper/S06_paper_pilot_campaign.m', ...
    'forbidden_inputs_used', {{}}, ...
    'legacy_inputs_used', {{}}, ...
    'authorization_status', 'Round07B_AUTHORIZED', ...
    'official', false, ...
    'publication_grade', false, ...
    'notes', 'Phase 6 integrated pilot campaign; not conclusion');
write_result_manifest(manifestIn, root);

fprintf('S06_paper_pilot_campaign: complete\n');
fprintf('  run_root: %s\n', runRoot);
fprintf('  BDS mean=%.3f | candidates=%d | fairness=%d | %.1f s\n', ...
    bdsGlobal.pdop_mean, nCand, allFairPass, toc(ticCamp));
end

%% ── Candidate analysis ─────────────────────────────────────────────────────

function [cand, detT, detS, visOut] = local_analyzeCandidate(id, typ, params, pdopBds, pdopHyb, visCount, t_arr, latDeg, lonDeg, timeSlots)
id = char(id);
typ = char(typ);
gain = local_validGain(pdopBds, pdopHyb);
gEpoch = mean(gain, 1, 'omitnan');
gGrid = mean(gain, 2, 'omitnan');

glob = local_globalStats(pdopHyb);
validBds = isfinite(pdopBds) & pdopBds >= 1 & pdopBds <= 100;
bdsMean = mean(pdopBds(validBds), 'omitnan');
glob.improvement_pct = 100 * (bdsMean - glob.pdop_mean) / max(bdsMean, eps);
glob.pct_gain_epochs = local_pctGainEpochs(gain);

temporal = struct();
detSlots = struct();
for s = 1:numel(timeSlots)
    mask = local_slotMask(t_arr, timeSlots(s));
    temporal.(timeSlots(s).name) = local_slotStats(gEpoch, mask);
    detSlots.(timeSlots(s).name) = temporal.(timeSlots(s).name);
end

spatial = struct( ...
    'lat_band_18_30', local_latBandStats(gain, latDeg, 18, 30), ...
    'lat_band_30_40', local_latBandStats(gain, latDeg, 30, 40), ...
    'lat_band_40_50', local_latBandStats(gain, latDeg, 40, 50));

nPt = numel(latDeg);
perGrid(nPt) = struct('lat', [], 'lon', [], 'mean_gain', [], 'pct_positive', []);
for k = 1:nPt
    perGrid(k) = struct('lat', latDeg(k), 'lon', lonDeg(k), ...
        'mean_gain', gGrid(k), 'pct_positive', 100 * mean(gain(k, :) > 0, 'omitnan'));
end

visOut = local_visStructureStats(visCount, params.Ns);
cond = local_conditionalGain(gain, visCount);

cand = struct('id', id, 'type', typ, 'params', params, ...
    'global', glob, 'temporal', temporal, 'spatial', spatial, ...
    'visibility', visOut, 'conditional_gain', cond);
detT = struct('id', id, 'type', typ, 'slots', detSlots);
detS = struct('id', char(id), 'type', char(typ), 'per_grid', perGrid);
end

function sa = local_cellToStructArray(c)
if isempty(c)
    sa = struct([]);
    return
end
sa = c{1};
for k = 2:numel(c)
    sa(k) = c{k};
end
end

function slots = local_timeSlotDefs()
slots = struct('name', {}, 'hStart', {}, 'hEnd', {});
defs = { ...
    'night_0000_0600', 0, 6; ...
    'morning_comm_0700_0900', 7, 9; ...
    'daytime_0900_1700', 9, 17; ...
    'evening_comm_1700_1900', 17, 19; ...
    'evening_1900_2200', 19, 22; ...
    'late_night_2200_2400', 22, 24};
for k = 1:size(defs, 1)
    slots(k).name = defs{k, 1};
    slots(k).hStart = defs{k, 2};
    slots(k).hEnd = defs{k, 3};
end
end

function mask = local_slotMask(t_arr, slot)
hLoc = hour(t_arr + hours(8));
if slot.hEnd > slot.hStart
    mask = hLoc >= slot.hStart & hLoc < slot.hEnd;
else
    mask = hLoc >= slot.hStart | hLoc < slot.hEnd;
end
end

function st = local_slotStats(gEpoch, mask)
if ~any(mask)
    st = struct('mean_gain', 0, 'pct_positive', 0, 'n_epochs', 0);
    return
end
g = gEpoch(mask);
g = g(isfinite(g));
if isempty(g)
    st = struct('mean_gain', 0, 'pct_positive', 0, 'n_epochs', sum(mask));
    return
end
st = struct('mean_gain', mean(g), 'pct_positive', 100 * mean(g > 0), 'n_epochs', sum(mask));
end

function st = local_latBandStats(gain, latDeg, lo, hi)
if hi < lo
    tmp = lo; lo = hi; hi = tmp;
end
if hi == 50
    ix = latDeg >= lo & latDeg <= hi;
else
    ix = latDeg >= lo & latDeg < hi;
end
g = gain(ix, :);
g = g(isfinite(g));
if isempty(g)
    st = struct('mean_gain', 0, 'pct_positive', 0, 'n_grid_points', sum(ix));
    return
end
st = struct('mean_gain', mean(g), 'pct_positive', 100 * mean(g > 0), 'n_grid_points', sum(ix));
end

function cond = local_conditionalGain(gain, visCount)
cond = struct();
for nVis = 0:3
    if nVis < 3
        mask = visCount == nVis;
        key = sprintf('vis_%d', nVis);
    else
        mask = visCount >= 3;
        key = 'vis_ge3';
    end
    g = gain(mask);
    g = g(isfinite(g));
    if isempty(g)
        cond.(key) = NaN;
        cond.([key '_n']) = 0;
    else
        cond.(key) = mean(g);
        cond.([key '_n']) = numel(g);
    end
end
end

function vis = local_visStructureStats(visCount, Ns)
vis = struct('Ns', Ns, 'vis_mean', mean(visCount(:)), 'vis_max', max(visCount(:)), ...
    'pct_ge1', 100 * nnz(visCount >= 1) / numel(visCount), ...
    'pct_ge2', 100 * nnz(visCount >= 2) / numel(visCount), ...
    'pct_ge3', 100 * nnz(visCount >= 3) / numel(visCount));
end

function glob = local_globalStats(pdop)
valid = isfinite(pdop) & pdop >= 1 & pdop <= 100;
v = pdop(valid);
glob = struct( ...
    'pdop_mean', mean(v, 'omitnan'), ...
    'pdop_min', min(v, [], 'omitnan'), ...
    'pdop_max', max(v, [], 'omitnan'), ...
    'pdop_std', std(v, 0, 'omitnan'), ...
    'pct_valid', 100 * sum(valid(:)) / numel(pdop));
end

function pct = local_pctGainEpochs(gain)
ok = isfinite(gain);
if ~any(ok(:))
    pct = 0;
    return
end
pct = 100 * mean(gain(ok) > 0);
end

function gain = local_validGain(pdopBds, pdopHyb)
gain = pdopBds - pdopHyb;
ok = isfinite(pdopBds) & isfinite(pdopHyb) & pdopBds >= 1 & pdopBds <= 100 ...
    & pdopHyb >= 1 & pdopHyb <= 100;
gain(~ok) = NaN;
end

function visCount = local_visCountMatrix(visible, Nt)
visCount = squeeze(sum(visible, 2));
if isvector(visCount) && size(visCount, 2) == Nt
    visCount = reshape(visCount, [], Nt);
end
end

%% ── Config builders ────────────────────────────────────────────────────────

function specs = local_walkerCampaignSpecs()
% All Walker arms share orbitCommon inclination (55 deg); vary P/S/F only.
specs(1) = struct('id', "W1", 'label', "W1_P4_i55", 'P', 4, 'S', 6, 'F', 1, 'i_deg', 55);
specs(2) = struct('id', "W2", 'label', "W2_P6_i55", 'P', 6, 'S', 4, 'F', 1, 'i_deg', 55);
specs(3) = struct('id', "W3", 'label', "W3_P3_i55", 'P', 3, 'S', 8, 'F', 1, 'i_deg', 55);
specs(4) = struct('id', "W4", 'label', "W4_P4F0_i55", 'P', 4, 'S', 6, 'F', 0, 'i_deg', 55);
specs(5) = struct('id', "W5", 'label', "W5_P8_i55", 'P', 8, 'S', 3, 'F', 1, 'i_deg', 55);
end

function rnfcSet = local_resolveRnfcCampaign(Ns, quick)
targetN = 5;
if quick
    targetN = 3;
end
rnfcSet = rnfc.enumerate_all(Ns, [14, 1], 'deduplicate', true, 'verbose', false);
for NpTry = [15, 13]
    if numel(rnfcSet) >= targetN
        break
    end
    extra = rnfc.enumerate_all(Ns, [NpTry, 1], 'deduplicate', true, 'verbose', false);
    if ~isempty(extra)
        rnfcSet = [rnfcSet(:); extra(:)]; %#ok<AGROW>
    end
end
if isempty(rnfcSet)
    error('TWRNFC:paper:S06NoRnfc', 'No RNFC candidates for campaign.');
end
rnfcSet = local_dedupeRnfcParams(rnfcSet);
if numel(rnfcSet) < targetN
    fprintf('    RNFC: %d unique candidate(s) available (target %d)\n', numel(rnfcSet), targetN);
    rnfcSet = local_padRnfcCandidates(rnfcSet, targetN);
end
rnfcSet = rnfcSet(1:min(targetN, numel(rnfcSet)));
end

function out = local_dedupeRnfcParams(constSet)
keys = strings(numel(constSet), 1);
for k = 1:numel(constSet)
    p = constSet(k);
    keys(k) = sprintf('%d_%d_%d_%d_%d_%d', p.Np, p.Nd, p.NOmega, p.Fn, p.Fd, p.k_shift);
end
[~, ix] = unique(keys, 'stable');
out = constSet(ix);
end

function out = local_padRnfcCandidates(constSet, nNeed)
out = constSet(:);
k = numel(out);
while numel(out) < nNeed
    k = k + 1;
    base = out(min(k - 1, numel(constSet)));
    p = base;
    p.k_shift = mod(base.k_shift + k, max(base.NOmega, 1));
    out(end + 1) = p; %#ok<AGROW>
end
end

function p = local_walkerParamsUnified(Ns, sp, Np, Nd, hKm)
p = struct('Ns', Ns, 'P', sp.P, 'S', sp.S, 'F', sp.F, 'i_deg', 55, ...
    'label', char(sp.label), 'Np', Np, 'Nd', Nd, 'h_km', hKm, ...
    'NOmega', NaN, 'Fn', NaN, 'Fd', NaN, 'Fh', NaN, 'eta', NaN, 'k_shift', NaN);
end

function p = local_rnfcParamsUnified(rnfcP, hKm)
p = struct('Ns', rnfcP.Ns, 'P', NaN, 'S', NaN, 'F', NaN, 'i_deg', 55, ...
    'label', sprintf('R_Np%d_NO%d', rnfcP.Np, rnfcP.NOmega), ...
    'Np', rnfcP.Np, 'Nd', rnfcP.Nd, 'h_km', hKm, ...
    'NOmega', rnfcP.NOmega, 'Fn', rnfcP.Fn, 'Fd', rnfcP.Fd, ...
    'Fh', rnfcP.Fh, 'eta', rnfcP.eta, 'k_shift', rnfcP.k_shift);
end

%% ── README ─────────────────────────────────────────────────────────────────

function local_writePilotReadme(runRoot, campaign, dateUtc)
cands = campaign.candidates;
bdsMean = campaign.bds_baseline.pdop_mean;

walkerIx = strcmp({cands.type}, 'walker');
rnfcIx = strcmp({cands.type}, 'rnfc');
wC = cands(walkerIx);
rC = cands(rnfcIx);

[~, ixW] = max(arrayfun(@(c) c.global.improvement_pct, wC));
[~, ixR] = max(arrayfun(@(c) c.global.improvement_pct, rC));
bestW = wC(ixW);
bestR = rC(ixR);

wVis1 = mean(arrayfun(@(c) c.visibility.pct_ge1, wC));
wVis2 = mean(arrayfun(@(c) c.visibility.pct_ge2, wC));
rVis1 = mean(arrayfun(@(c) c.visibility.pct_ge1, rC));
rVis2 = mean(arrayfun(@(c) c.visibility.pct_ge2, rC));

maxSlotGain = -Inf;
maxSlotName = "";
for k = 1:numel(cands)
    tnames = fieldnames(cands(k).temporal);
    for j = 1:numel(tnames)
        g = cands(k).temporal.(tnames{j}).mean_gain;
        if g > maxSlotGain
            maxSlotGain = g;
            maxSlotName = tnames{j};
        end
    end
end

bands = {'lat_band_18_30', 'lat_band_30_40', 'lat_band_40_50'};
bandGain = zeros(1, 3);
for b = 1:3
    bandGain(b) = mean(arrayfun(@(c) c.spatial.(bands{b}).mean_gain, cands));
end
[~, ixBand] = max(bandGain);

p = campaign.parameters;
lines = [ ...
    "# Pilot Diagnostic Campaign — Round 07B Phase 6"
    ""
    "## 概要"
    sprintf("- 日期：%s (UTC)", dateUtc)
    "- result_level：pilot_diagnostic（非论文结论）"
    sprintf("- 参数：Ns=%d, h=%.0f km, %d×%d=%d 格点, %d 历元×%d min, %d Walker + %d RNFC", ...
    p.Ns, p.h_km, p.n_grid_side_lat, p.n_grid_side_lon, p.grid_size, p.n_epochs, p.dt_min, p.n_walker, p.n_rnfc)
    ""
    "## 关键数值（描述性，非结论）"
    sprintf("- BDS-only baseline：PDOP mean = %.4f", bdsMean)
    sprintf("- 最高改善%% Walker 候选：%s (改善 %.2f%%)", bestW.id, bestW.global.improvement_pct)
    sprintf("- 最高改善%% RNFC 候选：%s (改善 %.2f%%)", bestR.id, bestR.global.improvement_pct)
    sprintf("- RNFC 可见性（类平均）：pct_ge1=%.1f%%, pct_ge2=%.1f%%", rVis1, rVis2)
    sprintf("- Walker 可见性（类平均）：pct_ge1=%.1f%%, pct_ge2=%.1f%%", wVis1, wVis2)
    sprintf("- 分时段最大平均增益时段：%s (mean_gain≈%.4f)", maxSlotName, maxSlotGain)
    sprintf("- 分空间最大增益纬度带：%s (类平均 mean_gain≈%.4f)", bands{ixBand}, bandGain(ixBand))
    ""
    "## 限制"
    "- 单日 BRDM 数据"
    "- Ns=24（论文可能需要更大规模）"
    "- 未做 14d 稳定性"
    "- 未做 SSO/drift 诊断"
    "- 不构成论文结论"
    ""
    "## 下一步建议"
    "- engineering 级需要 7d+ 数据"
    "- 更大 Ns 规模（48–100）"
    "- 混合倾角设计空间"
    ""];

fid = fopen(fullfile(runRoot, 'PILOT_DIAGNOSIS_README.md'), 'w');
if fid < 0
    error('TWRNFC:paper:ReadmeWriteFail', 'Could not write PILOT_DIAGNOSIS_README.md');
end
c = onCleanup(@() fclose(fid));
for k = 1:numel(lines)
    fprintf(fid, '%s\n', lines(k));
end
end

%% ── Shared utilities ───────────────────────────────────────────────────────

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
