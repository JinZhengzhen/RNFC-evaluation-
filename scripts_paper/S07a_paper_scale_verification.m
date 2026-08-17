%% S07a_paper_scale_verification.m
%S07A_PAPER_SCALE_VERIFICATION  Round 07B Phase 7a: Ns=24 vs Ns=48 scale pilot.
%
%   Recomputes S06 W1/R1 at Ns=24; evaluates 3 Walker + 3 RNFC at Ns=48.
%   result_level = pilot_diagnostic; descriptive metrics only; no conclusions.

function S07a_paper_scale_verification %#ok<DEFNU>
root = fileparts(fileparts(mfilename('fullpath')));
paperDir = fullfile(root, 'scripts_paper');
utilsDir = fullfile(paperDir, 'paper_utils');
addpath(utilsDir); %#ok<ADDPATH>
cPath = onCleanup(@() rmpath(utilsDir));

quick = local_envFlag('PAPER_S07A_QUICK');
fprintf('S07a_paper_scale_verification: Phase 7a scale (%s)\n', ternary(quick, 'quick', 'full'));

fprintf('  [1/8] S00_validate_paper_contracts ...\n');
cd(paperDir);
S00_validate_paper_contracts;

cd(root);
setup_paths();
evalVer = navperf.dop_evaluator_version();
RE = 6378137.0;
Np = 14;
Nd = 1;
incDeg = 55;
iRad = deg2rad(incDeg);
aRgt = orbit.rgt_semi_major_axis(Np, Nd, iRad, 'eccentricity', 0);
hKm = (aRgt - RE) / 1000;
orbitCommon = struct('a', aRgt, 'e', 0, 'i', iRad, 'argp', 0);

if quick
    latDeg = linspace(22, 45, 3);
    lonDeg = linspace(98, 122, 3);
    dtMin = 10;
    Nt = 12;
    nWalker48 = 1;
    nRnfc48 = 1;
else
    latDeg = linspace(18, 50, 7);
    lonDeg = linspace(95, 125, 7);
    dtMin = 5;
    Nt = 288;
    nWalker48 = 3;
    nRnfc48 = 3;
end

runId = string(strtrim(getenv('PAPER_RUN_ID')));
if strlength(runId) == 0
    ts = datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd''T''HHmmss''Z');
    runId = string(ts) + "_scale_verification";
    runId = replace(runId, ":", "");
end
dataAssetId = string(strtrim(getenv('PAPER_DATA_ASSET_ID')));
if strlength(dataAssetId) == 0
    dataAssetId = "gnss_brdm_2025_125_01d_single_day";
end

fprintf('  [2/8] BDS + grid (%d pts) + t_arr (%d x %d min) ...\n', ...
    numel(latDeg) * numel(lonDeg), Nt, dtMin);
ticAll = tic;
bdsFile = local_find_bds_file(root);
almRaw = navperf.load_gnss_almanac(string(bdsFile), "BDS");
epochsRaw = [almRaw.epoch_utc];
epochsRaw = epochsRaw(isfinite(epochsRaw));
refTime = dateshift(min(epochsRaw), 'start', 'hour');
refTime.TimeZone = 'UTC';
almUnique = navperf.select_unique_almanac_records(almRaw, refTime);
alm = navperf.filter_healthy_almanac(navperf.filter_bds3_prn(almUnique));
if isempty(alm)
    error('TWRNFC:paper:S07aNoAlm', 'No healthy BDS after filter.');
end

t_arr = refTime + minutes((0:Nt - 1).' * dtMin);
t_arr.TimeZone = 'UTC';

[LonG, LatG] = meshgrid(lonDeg, latDeg);
grid = struct('lat', deg2rad(LatG(:)), 'lon', deg2rad(LonG(:)), ...
    'alt', zeros(numel(LatG), 1), 'weights', ones(numel(LatG), 1), ...
    'name', "s07a_" + string(1:numel(LatG)));
latDegGrid = rad2deg(grid.lat(:));
lonDegGrid = rad2deg(grid.lon(:));
Ngrid = numel(grid.lat);

visOpts = struct('min_elevation_deg', 10, 'precision', 'single', 'store_sat_ecef', true);
visBDS = navperf.gnss_visibility(alm, grid, t_arr, visOpts);
accEmpty = struct('visible', false(Ngrid, 0, Nt), ...
    'elevation', nan(Ngrid, 0, Nt, 'single'), 't_arr', t_arr, ...
    'meta', struct('sat_ecef', zeros(3, 0, Nt, 'single')));
dopBdsOpts = struct('system_id_GNSS', repmat("BDS", numel(alm), 1), ...
    'clock_per_system', true, 'frame', "ENU", 'use_parallel', false);
dopBDS = navperf.dop_timeseries(accEmpty, visBDS, grid, t_arr, dopBdsOpts);
pdopBds = double(dopBDS.PDOP);
bdsGlobal = local_globalStats(pdopBds);

accOpts = struct('min_elevation_deg', 10, 'sensor_half_angle_deg', 60, ...
    'use_RGT_periodicity', true, 'Np', Np, 'Nd', Nd, ...
    'precision', 'single', 'store_sat_ecef', true);

timeSlots = local_timeSlotDefs();
slotNames = {timeSlots.name};

Ns24 = 24;
walker24 = local_walkerSpec24();
rnfc24 = local_resolveRnfcSet(Ns24, 1);
Ns48 = 48;
walker48Specs = local_walkerSpecs48();
walker48Specs = walker48Specs(1:min(nWalker48, numel(walker48Specs)));
rnfc48Set = local_resolveRnfcSet(Ns48, nRnfc48);
nPairs48 = min(numel(walker48Specs), numel(rnfc48Set));

candCell = {};
fairEntries = struct('pair', {}, 'ns', {}, 'walker_id', {}, 'rnfc_id', {}, ...
    'all_pass', {}, 'walker_arm', {}, 'rnfc_arm', {});

fprintf('  [3/8] assert_fairness BEFORE DOP (Ns=24 + %d Ns=48 pairs) ...\n', nPairs48);
[cfgW24, cfgR24] = build_fairness_config_pair(dataAssetId, evalVer, ...
    local_hybridOpts(Ns24, numel(alm)), grid, t_arr, t_arr);
f24 = assert_fairness(cfgW24, cfgR24);
fairEntries(end + 1) = struct('pair', "W1_R1", 'ns', 24, 'walker_id', "W1", ...
    'rnfc_id', "R1", 'all_pass', f24.all_pass, 'walker_arm', cfgW24.arm, 'rnfc_arm', cfgR24.arm); %#ok<AGROW>

for k = 1:nPairs48
    [cfgW, cfgR] = build_fairness_config_pair(dataAssetId, evalVer, ...
        local_hybridOpts(Ns48, numel(alm)), grid, t_arr, t_arr);
    fOut = assert_fairness(cfgW, cfgR);
    fairEntries(end + 1) = struct('pair', sprintf('W48_%d_R48_%d', k, k), ...
        'ns', 48, 'walker_id', char(walker48Specs(k).id), ...
        'rnfc_id', sprintf('R48_%d', k), 'all_pass', fOut.all_pass, ...
        'walker_arm', cfgW.arm, 'rnfc_arm', cfgR.arm); %#ok<AGROW>
end

fprintf('  [4/8] Ns=24 — W1 + R1 (S06 parity) ...\n');
candCell{end + 1} = local_evalCandidate('W1', 'walker', Ns24, walker24, ...
    orbitCommon, refTime, grid, t_arr, accOpts, visBDS, pdopBds, alm, ...
    latDegGrid, lonDegGrid, timeSlots, Np, Nd, hKm); %#ok<AGROW>

candCell{end + 1} = local_evalCandidate('R1', 'rnfc', Ns24, rnfc24, ...
    orbitCommon, refTime, grid, t_arr, accOpts, visBDS, pdopBds, alm, ...
    latDegGrid, lonDegGrid, timeSlots, Np, Nd, hKm); %#ok<AGROW>

fprintf('  [5/8] Ns=48 — %d Walker + %d RNFC ...\n', numel(walker48Specs), numel(rnfc48Set));
for w = 1:numel(walker48Specs)
    sp = walker48Specs(w);
    candCell{end + 1} = local_evalCandidate(char(sp.id), 'walker', Ns48, sp, ...
        orbitCommon, refTime, grid, t_arr, accOpts, visBDS, pdopBds, alm, ...
        latDegGrid, lonDegGrid, timeSlots, Np, Nd, hKm); %#ok<AGROW>
end

for r = 1:numel(rnfc48Set)
    rid = sprintf('R48_%d', r);
    candCell{end + 1} = local_evalCandidate(rid, 'rnfc', Ns48, rnfc48Set(r), ...
        orbitCommon, refTime, grid, t_arr, accOpts, visBDS, pdopBds, alm, ...
        latDegGrid, lonDegGrid, timeSlots, Np, Nd, hKm); %#ok<AGROW>
end

candidates = local_cellToStructArray(candCell);
allFairPass = all([fairEntries.all_pass]);

fprintf('  [6/8] scale comparison + conditional gain by scale ...\n');
scaleComparison = local_buildScaleComparison(candidates, bdsGlobal.pdop_mean);
condByScale = local_buildConditionalGainByScale(candidates);

scaleSummary = struct( ...
    'run_id', char(runId), ...
    'result_level', 'pilot_diagnostic', ...
    'parameters', struct( ...
    'Ns_list', [24, 48], 'Np', Np, 'Nd', Nd, 'inc_deg', incDeg, 'h_km', hKm, ...
    'grid_size', Ngrid, 'lat_range', [min(latDeg), max(latDeg)], ...
    'lon_range', [min(lonDeg), max(lonDeg)], 'n_epochs', Nt, 'dt_min', dtMin, ...
    'time_slot_names', {slotNames}, 'quick_mode', quick, ...
    's06_reference_note', 'Ns=24 W1/R1 use same Walker/RNFC params as S06 W1/R1'), ...
    'bds_baseline', bdsGlobal, ...
    'candidates', candidates, ...
    'research_questions', struct( ...
    'Q1_improvement_48_gt_24', scaleComparison.Q1_improvement_48_gt_24, ...
    'Q2_pct_ge3_48_gt_24', scaleComparison.Q2_pct_ge3_48_gt_24, ...
    'Q3_rnfc_best_gt_walker_best', scaleComparison.Q3_rnfc_best_gt_walker_best, ...
    'Q4_cond_gain_vis_ge3_48_gt_24', scaleComparison.Q4_cond_gain_vis_ge3_48_gt_24, ...
    'Q5_scale_ratio_improvement', scaleComparison.Q5_scale_ratio_improvement), ...
    'note', 'pilot_diagnostic scale study; not a paper conclusion');

fairnessDoc = struct('entries', fairEntries, 'all_pass', allFairPass, ...
    'n_pairs', numel(fairEntries));

runRoot = fullfile(root, 'data', 'paper_results', char(runId));
if ~isfolder(runRoot)
    mkdir(runRoot);
end

fprintf('  [7/8] write JSON ...\n');
local_writeJson(fullfile(runRoot, 'scale_summary.json'), scaleSummary);
local_writeJson(fullfile(runRoot, 'scale_comparison.json'), scaleComparison);
local_writeJson(fullfile(runRoot, 'conditional_gain_by_scale.json'), condByScale);
local_writeJson(fullfile(runRoot, 'fairness_check.json'), fairnessDoc);

fprintf('  [8/8] result_manifest ...\n');
clockModel = struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true);
manifestIn = struct( ...
    'run_id', char(runId), ...
    'result_level', 'pilot_diagnostic', ...
    'data_asset_id', char(dataAssetId), ...
    'evaluator_version', evalVer, ...
    'clock_model', clockModel, ...
    'constellation_type', 'BDS_LEO_scale_verification', ...
    'metrics', struct( ...
    'n_candidates', numel(candidates), 'bds_pdop_mean', bdsGlobal.pdop_mean, ...
    'fairness_all_pass', allFairPass, 'compute_seconds', toc(ticAll)), ...
    'pipeline_entry', 'scripts_paper/S07a_paper_scale_verification.m', ...
    'forbidden_inputs_used', {{}}, ...
    'legacy_inputs_used', {{}}, ...
    'authorization_status', 'Round07B_AUTHORIZED', ...
    'official', false, ...
    'publication_grade', false, ...
    'notes', 'Phase 7a Ns=24/48 scale verification; not conclusion');
write_result_manifest(manifestIn, root);

fprintf('S07a_paper_scale_verification: complete\n');
fprintf('  run_root: %s\n', runRoot);
fprintf('  BDS mean=%.3f | candidates=%d | fairness=%d | %.1f s\n', ...
    bdsGlobal.pdop_mean, numel(candidates), allFairPass, toc(ticAll));
local_printScaleHints(scaleComparison);
end

%% ── Evaluation ─────────────────────────────────────────────────────────────

function cand = local_evalCandidate(id, typ, Ns, spec, orbitCommon, refTime, ...
    grid, t_arr, accOpts, visBDS, pdopBds, alm, latDeg, lonDeg, timeSlots, Np, Nd, hKm)

if strcmp(typ, 'walker')
    sp = spec;
    walker = validate.build_walker_delta(Ns, sp.P, sp.S, sp.F, orbitCommon.a, ...
        orbitCommon.e, orbitCommon.i, orbitCommon.argp, refTime);
    params = local_walkerParams(Ns, sp, Np, Nd, hKm);
    [accK, ~] = coverage.compute_access(walker, grid, t_arr, accOpts);
else
    p = spec;
    cR = rnfc.params_to_constellation(p, orbitCommon);
    cR.epoch_utc = refTime;
    params = local_rnfcParams(p, hKm);
    [accK, ~] = coverage.compute_access(cR, grid, t_arr, accOpts);
end

dopK = local_hybridDop(accK, visBDS, grid, t_arr, Ns, numel(alm));
pdopK = double(dopK.PDOP);
visCount = local_visCountMatrix(accK.visible, numel(t_arr));
cand = local_analyzeCandidate(char(id), char(typ), Ns, params, pdopBds, pdopK, ...
    visCount, t_arr, latDeg, lonDeg, timeSlots);
fprintf('    %s Ns=%d PDOP mean=%.3f imp=%.2f%% pct_ge3=%.1f%% gain_vis>=3=%.4f\n', ...
    id, Ns, cand.global.pdop_mean, cand.global.improvement_pct, ...
    cand.visibility.pct_ge3, cand.conditional_gain.vis_ge3);
end

function cand = local_analyzeCandidate(id, typ, Ns, params, pdopBds, pdopHyb, visCount, t_arr, latDeg, lonDeg, timeSlots)
gain = local_validGain(pdopBds, pdopHyb);
gEpoch = mean(gain, 1, 'omitnan');

glob = local_globalStats(pdopHyb);
validBds = isfinite(pdopBds) & pdopBds >= 1 & pdopBds <= 100;
bdsMean = mean(pdopBds(validBds), 'omitnan');
glob.improvement_pct = 100 * (bdsMean - glob.pdop_mean) / max(bdsMean, eps);
glob.pct_gain_epochs = local_pctGainEpochs(gain);

temporal = struct();
for s = 1:numel(timeSlots)
    mask = local_slotMask(t_arr, timeSlots(s));
    temporal.(timeSlots(s).name) = local_slotStats(gEpoch, mask);
end

visOut = local_visStructureStats(visCount, Ns);
cond = local_conditionalGain(gain, visCount);

cand = struct('id', id, 'type', typ, 'Ns', Ns, 'params', params, ...
    'global', glob, 'temporal', temporal, 'visibility', visOut, ...
    'conditional_gain', cond);
end

function cmp = local_buildScaleComparison(candidates, bdsMean)
cmp = struct('bds_pdop_mean', bdsMean, 'by_scale', struct(), ...
    'best_per_scale', struct(), 'note', 'descriptive comparison only');

for Ns = [24, 48]
    ix = [candidates.Ns] == Ns;
    sub = candidates(ix);
    wIx = strcmp({sub.type}, 'walker');
    rIx = strcmp({sub.type}, 'rnfc');
    wSub = sub(wIx);
    rSub = sub(rIx);

    [~, iW] = max(arrayfun(@(c) c.global.improvement_pct, wSub));
    [~, iR] = max(arrayfun(@(c) c.global.improvement_pct, rSub));
    bestW = wSub(iW);
    bestR = rSub(iR);

    cmp.by_scale.(sprintf('Ns_%d', Ns)) = struct( ...
        'n_walker', sum(wIx), 'n_rnfc', sum(rIx), ...
        'walker_improvement_pct_mean', mean(arrayfun(@(c) c.global.improvement_pct, wSub)), ...
        'rnfc_improvement_pct_mean', mean(arrayfun(@(c) c.global.improvement_pct, rSub)), ...
        'walker_pct_ge1_mean', mean(arrayfun(@(c) c.visibility.pct_ge1, wSub)), ...
        'rnfc_pct_ge1_mean', mean(arrayfun(@(c) c.visibility.pct_ge1, rSub)), ...
        'walker_pct_ge3_mean', mean(arrayfun(@(c) c.visibility.pct_ge3, wSub)), ...
        'rnfc_pct_ge3_mean', mean(arrayfun(@(c) c.visibility.pct_ge3, rSub)));

    cmp.best_per_scale.(sprintf('Ns_%d', Ns)) = struct( ...
        'walker', local_bestSnapshot(bestW), 'rnfc', local_bestSnapshot(bestR));
end

b24 = cmp.best_per_scale.Ns_24;
b48 = cmp.best_per_scale.Ns_48;

cmp.Q1_improvement_48_gt_24 = struct( ...
    'walker', b48.walker.improvement_pct > b24.walker.improvement_pct, ...
    'rnfc', b48.rnfc.improvement_pct > b24.rnfc.improvement_pct);
cmp.Q2_pct_ge3_48_gt_24 = struct( ...
    'walker', b48.walker.pct_ge3 > b24.walker.pct_ge3, ...
    'rnfc', b48.rnfc.pct_ge3 > b24.rnfc.pct_ge3);
cmp.Q3_rnfc_best_gt_walker_best = struct( ...
    'Ns_24', b24.rnfc.improvement_pct > b24.walker.improvement_pct, ...
    'Ns_48', b48.rnfc.improvement_pct > b48.walker.improvement_pct);
cmp.Q4_cond_gain_vis_ge3_48_gt_24 = struct( ...
    'walker', b48.walker.gain_vis_ge3 > b24.walker.gain_vis_ge3, ...
    'rnfc', b48.rnfc.gain_vis_ge3 > b24.rnfc.gain_vis_ge3);

imp24 = max(b24.walker.improvement_pct, b24.rnfc.improvement_pct);
imp48 = max(b48.walker.improvement_pct, b48.rnfc.improvement_pct);
cmp.Q5_scale_ratio_improvement = struct( ...
    'ratio_best_48_over_24', imp48 / max(imp24, eps), ...
    'linear_if_ratio_near_2', abs(imp48 / max(imp24, eps) - 2) < 0.5, ...
    'sublinear_if_ratio_lt_1p5', imp48 / max(imp24, eps) < 1.5);
end

function snap = local_bestSnapshot(c)
snap = struct('id', c.id, 'pdop_mean', c.global.pdop_mean, ...
    'improvement_pct', c.global.improvement_pct, 'pct_gain_epochs', c.global.pct_gain_epochs, ...
    'vis_mean', c.visibility.vis_mean, 'pct_ge1', c.visibility.pct_ge1, ...
    'pct_ge2', c.visibility.pct_ge2, 'pct_ge3', c.visibility.pct_ge3, ...
    'pct_ge4', c.visibility.pct_ge4, ...
    'gain_vis_0', c.conditional_gain.vis_0, 'gain_vis_ge1', c.conditional_gain.vis_ge1, ...
    'gain_vis_ge2', c.conditional_gain.vis_ge2, 'gain_vis_ge3', c.conditional_gain.vis_ge3, ...
    'gain_vis_ge4', c.conditional_gain.vis_ge4);
end

function out = local_buildConditionalGainByScale(candidates)
out = struct('Ns_24', struct(), 'Ns_48', struct());
for k = 1:numel(candidates)
    c = candidates(k);
    key = sprintf('Ns_%d', c.Ns);
    out.(key).(matlab.lang.makeValidName(c.id)) = c.conditional_gain;
end
end

function local_printScaleHints(cmp)
fprintf('  Phase 7a hints (not conclusions):\n');
fprintf('    Q1 walker 48>24: %d | Q1 rnfc 48>24: %d\n', ...
    cmp.Q1_improvement_48_gt_24.walker, cmp.Q1_improvement_48_gt_24.rnfc);
fprintf('    Q2 pct_ge3 walker 48>24: %d | rnfc: %d\n', ...
    cmp.Q2_pct_ge3_48_gt_24.walker, cmp.Q2_pct_ge3_48_gt_24.rnfc);
fprintf('    Q5 improvement ratio 48/24: %.3f\n', cmp.Q5_scale_ratio_improvement.ratio_best_48_over_24);
end

%% ── Specs / RNFC ───────────────────────────────────────────────────────────

function sp = local_walkerSpec24()
sp = struct('id', "W1", 'P', 4, 'S', 6, 'F', 1, 'i_deg', 55);
end

function specs = local_walkerSpecs48()
specs(1) = struct('id', "W48_1", 'P', 6, 'S', 8, 'F', 1, 'i_deg', 55);
specs(2) = struct('id', "W48_2", 'P', 4, 'S', 12, 'F', 1, 'i_deg', 55);
specs(3) = struct('id', "W48_3", 'P', 8, 'S', 6, 'F', 1, 'i_deg', 55);
end

function rnfcSet = local_resolveRnfcSet(Ns, nNeed)
rnfcSet = rnfc.enumerate_all(Ns, [14, 1], 'deduplicate', true, 'verbose', false);
for NpTry = [15, 13]
    if numel(rnfcSet) >= nNeed
        break
    end
    extra = rnfc.enumerate_all(Ns, [NpTry, 1], 'deduplicate', true, 'verbose', false);
    if ~isempty(extra)
        rnfcSet = [rnfcSet(:); extra(:)]; %#ok<AGROW>
    end
end
if isempty(rnfcSet)
    error('TWRNFC:paper:S07aNoRnfc', 'No RNFC for Ns=%d.', Ns);
end
rnfcSet = local_dedupeRnfcParams(rnfcSet);
rnfcSet = rnfcSet(1:min(nNeed, numel(rnfcSet)));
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

function p = local_walkerParams(Ns, sp, Np, Nd, hKm)
p = struct('Ns', Ns, 'P', sp.P, 'S', sp.S, 'F', sp.F, 'i_deg', 55, ...
    'Np', Np, 'Nd', Nd, 'h_km', hKm);
end

function p = local_rnfcParams(rnfcP, hKm)
p = struct('Ns', rnfcP.Ns, 'Np', rnfcP.Np, 'Nd', rnfcP.Nd, ...
    'NOmega', rnfcP.NOmega, 'Fn', rnfcP.Fn, 'Fd', rnfcP.Fd, ...
    'Fh', rnfcP.Fh, 'eta', rnfcP.eta, 'k_shift', rnfcP.k_shift, 'h_km', hKm);
end

function opts = local_hybridOpts(Ns, nBds)
opts = struct( ...
    'system_id_LEO', repmat("LEO", Ns, 1), ...
    'system_id_GNSS', repmat("BDS", nBds, 1), ...
    'clock_per_system', true, 'frame', "ENU", 'use_parallel', false);
end

%% ── Metrics (aligned with S06 + pct_ge4) ───────────────────────────────────

function cond = local_conditionalGain(gain, visCount)
cond = struct();
for nVis = 0:4
    if nVis < 4
        mask = visCount == nVis;
        key = sprintf('vis_%d', nVis);
    else
        mask = visCount >= 4;
        key = 'vis_ge4';
    end
    g = gain(mask);
    g = g(isfinite(g));
    if isempty(g)
        cond.(key) = 0;
    else
        cond.(key) = mean(g);
    end
end
cond.vis_ge1 = local_meanGainMask(gain, visCount >= 1);
cond.vis_ge2 = local_meanGainMask(gain, visCount >= 2);
cond.vis_ge3 = local_meanGainMask(gain, visCount >= 3);
end

function m = local_meanGainMask(gain, mask)
g = gain(mask);
g = g(isfinite(g));
if isempty(g)
    m = 0;
else
    m = mean(g);
end
end

function vis = local_visStructureStats(visCount, Ns)
n = numel(visCount);
vis = struct('Ns', Ns, 'vis_mean', mean(visCount(:)), 'vis_max', max(visCount(:)), ...
    'pct_ge1', 100 * nnz(visCount >= 1) / n, ...
    'pct_ge2', 100 * nnz(visCount >= 2) / n, ...
    'pct_ge3', 100 * nnz(visCount >= 3) / n, ...
    'pct_ge4', 100 * nnz(visCount >= 4) / n);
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

function dopTab = local_hybridDop(accLEO, visBDS, grid, t_arr, Ns, nBds)
dopTab = navperf.dop_timeseries(accLEO, visBDS, grid, t_arr, local_hybridOpts(Ns, nBds));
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
