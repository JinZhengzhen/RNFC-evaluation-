%% S05b_paper_expanded_candidates.m
%S05B_PAPER_EXPANDED_CANDIDATES  Round 07B Phase 5b: 5x5 grid, 3 Walker + 3 RNFC (Ns=24).
%
%   result_level = pilot_diagnostic; numeric comparison only; no conclusions.

function S05b_paper_expanded_candidates %#ok<DEFNU>
root = fileparts(fileparts(mfilename('fullpath')));
paperDir = fullfile(root, 'scripts_paper');
utilsDir = fullfile(paperDir, 'paper_utils');
addpath(utilsDir); %#ok<ADDPATH>
cPath = onCleanup(@() rmpath(utilsDir));

quick = local_envFlag('PAPER_S05B_QUICK');
fprintf('S05b_paper_expanded_candidates: Phase 5b (%s)\n', ternary(quick, 'quick', 'full'));

fprintf('  [1/9] S00_validate_paper_contracts ...\n');
cd(paperDir);
S00_validate_paper_contracts;

cd(root);
setup_paths();
evalVer = navperf.dop_evaluator_version();
RE = 6378137.0;
Ns = 24;
Np = 14;
Nd = 1;
iRadBase = deg2rad(55);
aLeo = orbit.rgt_semi_major_axis(Np, Nd, iRadBase, 'eccentricity', 0);
hLeo = (aLeo - RE) / 1000;
orbitCommon = struct('a', aLeo, 'e', 0, 'i', iRadBase, 'argp', 0);

if quick
    Nt = 12;
    dtMin = 10;
    latDeg = linspace(22, 45, 3);
    lonDeg = linspace(98, 122, 3);
else
    Nt = 144;
    dtMin = 10;
    latDeg = linspace(22, 45, 5);
    lonDeg = linspace(98, 122, 5);
end

runId = string(strtrim(getenv('PAPER_RUN_ID')));
if strlength(runId) == 0
    ts = datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd''T''HHmmss''Z');
    runId = string(ts) + "_expanded_candidates";
    runId = replace(runId, ":", "");
end
dataAssetId = string(strtrim(getenv('PAPER_DATA_ASSET_ID')));
if strlength(dataAssetId) == 0
    dataAssetId = "gnss_brdm_2025_125_01d_single_day";
end

fprintf('  [2/9] BDS + grid (%d pts) + t_arr (%d x %d min) ...\n', ...
    numel(latDeg) * numel(lonDeg), Nt, dtMin);
bdsFile = local_find_bds_file(root);
almRaw = navperf.load_gnss_almanac(string(bdsFile), "BDS");
epochsRaw = [almRaw.epoch_utc];
epochsRaw = epochsRaw(isfinite(epochsRaw));
refTime = dateshift(min(epochsRaw), 'start', 'hour');
refTime.TimeZone = 'UTC';
almUnique = navperf.select_unique_almanac_records(almRaw, refTime);
alm = navperf.filter_healthy_almanac(navperf.filter_bds3_prn(almUnique));
if isempty(alm)
    error('TWRNFC:paper:S05bNoAlm', 'No healthy BDS after filter.');
end

t_arr = refTime + minutes((0:Nt - 1).' * dtMin);
t_arr.TimeZone = 'UTC';

[LonG, LatG] = meshgrid(lonDeg, latDeg);
grid = struct('lat', deg2rad(LatG(:)), 'lon', deg2rad(LonG(:)), ...
    'alt', zeros(numel(LatG), 1), 'weights', ones(numel(LatG), 1), ...
    'name', "s05b_" + string(1:numel(LatG))');
Ngrid = numel(grid.lat);

visOpts = struct('min_elevation_deg', 10, 'precision', 'single', 'store_sat_ecef', true);
visBDS = navperf.gnss_visibility(alm, grid, t_arr, visOpts);
accEmpty = struct('visible', false(Ngrid, 0, Nt), ...
    'elevation', nan(Ngrid, 0, Nt, 'single'), 't_arr', t_arr, ...
    'meta', struct('sat_ecef', zeros(3, 0, Nt, 'single')));
dopBdsOpts = struct('system_id_GNSS', repmat("BDS", numel(alm), 1), ...
    'clock_per_system', true, 'frame', "ENU", 'use_parallel', false);
dopBDS = navperf.dop_timeseries(accEmpty, visBDS, grid, t_arr, dopBdsOpts);
bdsStats = local_pdopStats(double(dopBDS.PDOP));
pdopBdsMat = double(dopBDS.PDOP);

clockModel = struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true);
fairBaseline = struct('data_asset_id', char(dataAssetId), 'evaluator_version', evalVer, ...
    'clock_model', clockModel, 'grid_lat', grid.lat, 'grid_lon', grid.lon, ...
    'grid_alt', grid.alt, 't_arr', t_arr);

accOpts = struct('min_elevation_deg', 10, 'sensor_half_angle_deg', 60, ...
    'use_RGT_periodicity', true, 'Np', Np, 'Nd', Nd, ...
    'precision', 'single', 'store_sat_ecef', true);

walkerSpecs = local_walkerSpecs();
rnfcSet = local_resolveRnfcSet(Ns, Np, Nd, quick);
nWalker = numel(walkerSpecs);
nRnfc = min(3, numel(rnfcSet));

fprintf('  [3/9] evaluate %d Walker + %d RNFC on shared BDS ...\n', nWalker, nRnfc);
nCand = nWalker + nRnfc;
candidates(nCand) = struct('id', '', 'type', '', 'params', struct(), 'pdop', struct(), ...
    'improvement_pct', 0, 'pct_epochs_with_gain', 0, 'hybrid_worse_than_bds', false, ...
    'leo_visibility', struct());
visPer(nCand) = struct('id', '', 'type', '', 'leo_visibility', struct());
candIx = 0;

ticTotal = tic;
for w = 1:nWalker
    sp = walkerSpecs(w);
    iRad = deg2rad(sp.i_deg);
    fprintf('    Walker %s (P=%d S=%d i=%d°) ...\n', sp.id, sp.P, sp.S, sp.i_deg);
    walker = validate.build_walker_delta(Ns, sp.P, sp.S, sp.F, aLeo, 0, iRad, 0, refTime);
    [accW, ~] = coverage.compute_access(walker, grid, t_arr, accOpts);
    dopW = local_hybridDop(accW, visBDS, grid, t_arr, Ns, numel(alm));
    st = local_pdopStats(double(dopW.PDOP));
    visSt = local_visStats(accW.visible);
    imp = 100 * (bdsStats.mean - st.mean) / max(bdsStats.mean, eps);
    pctGain = local_pctEpochsImproved(pdopBdsMat, double(dopW.PDOP));
    candIx = candIx + 1;
    candidates(candIx) = struct( ...
        'id', char(sp.id), 'type', "walker", ...
        'params', local_walkerParamsUnified(Ns, sp, Np, Nd, aLeo / 1000, hLeo), ...
        'pdop', st, 'improvement_pct', imp, 'pct_epochs_with_gain', pctGain, ...
        'hybrid_worse_than_bds', st.mean > bdsStats.mean + 1e-6, ...
        'leo_visibility', visSt);
    visPer(candIx) = struct('id', sp.id, 'type', "walker", 'leo_visibility', visSt);
end

for r = 1:nRnfc
    p = rnfcSet(r);
    fprintf('    RNFC R%d (Np=%d enumerate idx %d) ...\n', r, p.Np, r);
    oc = orbitCommon;
    oc.i = iRadBase;
    cR = rnfc.params_to_constellation(p, oc);
    cR.epoch_utc = refTime;
    [accR, ~] = coverage.compute_access(cR, grid, t_arr, accOpts);
    dopR = local_hybridDop(accR, visBDS, grid, t_arr, Ns, numel(alm));
    st = local_pdopStats(double(dopR.PDOP));
    visSt = local_visStats(accR.visible);
    imp = 100 * (bdsStats.mean - st.mean) / max(bdsStats.mean, eps);
    pctGain = local_pctEpochsImproved(pdopBdsMat, double(dopR.PDOP));
    rid = "R" + r;
    candIx = candIx + 1;
    candidates(candIx) = struct( ...
        'id', char(rid), 'type', "rnfc", ...
        'params', local_rnfcParamsUnified(p, aLeo / 1000, hLeo), ...
        'pdop', st, 'improvement_pct', imp, 'pct_epochs_with_gain', pctGain, ...
        'hybrid_worse_than_bds', st.mean > bdsStats.mean + 1e-6, ...
        'leo_visibility', visSt);
    visPer(candIx) = struct('id', char(rid), 'type', "rnfc", 'leo_visibility', visSt);
end
fprintf('    evaluation wall time: %.1f s\n', toc(ticTotal));
candidates = candidates(1:candIx);
visPer = visPer(1:candIx);

fprintf('  [4/9] assert_fairness W1-R1, W2-R2, W3-R3 (independent configs) ...\n');
dopHybridOpts = struct( ...
    'system_id_LEO', repmat("LEO", Ns, 1), ...
    'system_id_GNSS', repmat("BDS", numel(alm), 1), ...
    'clock_per_system', true, 'frame', "ENU", 'use_parallel', false);
nPairs = min(3, min(nWalker, nRnfc));
fairnessEntries(nPairs) = struct('pair', '', 'walker_id', '', 'rnfc_id', '', ...
    'all_pass', false, 'walker_arm', '', 'rnfc_arm', '');
pairIds = ["W1_R1", "W2_R2", "W3_R3"];
for k = 1:nPairs
    [fairWalker, fairRnfc] = build_fairness_config_pair(dataAssetId, evalVer, ...
        dopHybridOpts, grid, t_arr, t_arr);
    fOut = assert_fairness(fairWalker, fairRnfc);
    fairnessEntries(k) = struct('pair', char(pairIds(k)), ...
        'walker_id', char(walkerSpecs(k).id), 'rnfc_id', char("R" + k), ...
        'all_pass', fOut.all_pass, 'walker_arm', fairWalker.arm, 'rnfc_arm', fairRnfc.arm);
end
allFairPass = all([fairnessEntries.all_pass]);

fprintf('  [5/9] write JSON outputs ...\n');
runRoot = fullfile(root, 'data', 'paper_results', char(runId));
if ~isfolder(runRoot)
    mkdir(runRoot);
end

expanded = struct( ...
    'grid', struct('lat_range', [22, 45], 'lon_range', [98, 122], ...
    'n_points', Ngrid, 'n_side', round(sqrt(Ngrid))), ...
    'time', struct('n_epochs', Nt, 'dt_min', dtMin), ...
    'bds_only', bdsStats, ...
    'candidates', candidates, ...
    'note', 'pilot_diagnostic, not conclusion');

fairnessDoc = struct('baseline', fairBaseline, 'entries', fairnessEntries, ...
    'all_pass', allFairPass);

local_writeJson(fullfile(runRoot, 'expanded_comparison_summary.json'), expanded);
local_writeJson(fullfile(runRoot, 'fairness_check.json'), fairnessDoc);
local_writeJson(fullfile(runRoot, 'visibility_per_candidate.json'), struct( ...
    'candidates', visPer, 'note', 'Per-candidate LEO visibility on shared grid/time'));

metrics = struct( ...
    'Ns', Ns, 'h_km', hLeo, 'n_grid', Ngrid, 'n_epochs', Nt, ...
    'n_candidates', numel(candidates), 'bds_pdop_mean', bdsStats.mean, ...
    'fairness_all_pass', allFairPass, ...
    'any_hybrid_worse_than_bds', any([candidates.hybrid_worse_than_bds]));

fprintf('  [6/9] result_manifest ...\n');
manifestIn = struct( ...
    'run_id', char(runId), ...
    'result_level', 'pilot_diagnostic', ...
    'data_asset_id', char(dataAssetId), ...
    'evaluator_version', evalVer, ...
    'clock_model', clockModel, ...
    'constellation_type', 'BDS_LEO_expanded_candidates_pilot', ...
    'metrics', metrics, ...
    'pipeline_entry', 'scripts_paper/S05b_paper_expanded_candidates.m', ...
    'forbidden_inputs_used', {{}}, ...
    'legacy_inputs_used', {{}}, ...
    'authorization_status', 'Round07B_AUTHORIZED', ...
    'official', false, ...
    'publication_grade', false, ...
    'notes', 'Phase 5b 5x5 grid multi Walker/RNFC; not conclusion');
write_result_manifest(manifestIn, root);

fprintf('S05b_paper_expanded_candidates: complete\n');
fprintf('  run_root: %s\n', runRoot);
fprintf('  BDS mean=%.3f | candidates=%d | fairness all_pass=%d\n', ...
    bdsStats.mean, numel(candidates), allFairPass);
for k = 1:numel(candidates)
    c = candidates(k);
    fprintf('    %s %s: PDOP mean=%.3f imp=%.2f%% gain_epochs=%.1f%% vis_mean=%.2f\n', ...
        c.id, c.type, c.pdop.mean, c.improvement_pct, c.pct_epochs_with_gain, ...
        c.leo_visibility.mean);
end
end

function p = local_walkerParamsUnified(Ns, sp, Np, Nd, aKm, hKm)
p = struct('Ns', Ns, 'P', sp.P, 'S', sp.S, 'F', sp.F, 'i_deg', sp.i_deg, ...
    'Np', Np, 'Nd', Nd, 'a_km', aKm, 'h_km', hKm, ...
    'NOmega', NaN, 'Fn', NaN, 'Fd', NaN, 'Fh', NaN, 'eta', NaN, 'k_shift', NaN);
end

function p = local_rnfcParamsUnified(rnfcP, aKm, hKm)
p = struct('Ns', rnfcP.Ns, 'P', NaN, 'S', NaN, 'F', NaN, 'i_deg', NaN, ...
    'Np', rnfcP.Np, 'Nd', rnfcP.Nd, 'a_km', aKm, 'h_km', hKm, ...
    'NOmega', rnfcP.NOmega, 'Fn', rnfcP.Fn, 'Fd', rnfcP.Fd, ...
    'Fh', rnfcP.Fh, 'eta', rnfcP.eta, 'k_shift', rnfcP.k_shift);
end

function specs = local_walkerSpecs()
specs(1) = struct('id', "W1", 'P', 4, 'S', 6, 'F', 1, 'i_deg', 55);
specs(2) = struct('id', "W2", 'P', 6, 'S', 4, 'F', 1, 'i_deg', 55);
specs(3) = struct('id', "W3", 'P', 4, 'S', 6, 'F', 1, 'i_deg', 75);
end

function constSet = local_resolveRnfcSet(Ns, Np, Nd, quick)
maxSec = 300;
if quick
    maxSec = 90;
end
ticEnum = tic;
constSet = rnfc.enumerate_all(Ns, [Np, Nd], 'deduplicate', true, 'verbose', false);
if isempty(constSet)
    for NpTry = [15, 13]
        trial = rnfc.enumerate_all(Ns, [NpTry, Nd], 'deduplicate', true, 'verbose', false);
        if ~isempty(trial)
            constSet = trial;
            fprintf('    RNFC fallback Np=%d (%d candidates)\n', NpTry, numel(trial));
            break
        end
    end
end
if isempty(constSet)
    error('TWRNFC:paper:S05bNoRnfc', 'No RNFC candidates for Ns=%d.', Ns);
end
if toc(ticEnum) > maxSec
    fprintf('    enumerate_all took %.1f s (limit %.0f s)\n', toc(ticEnum), maxSec);
end
if numel(constSet) < 3
    fprintf('    only %d enumerate candidate(s); padding with shifted k_shift variants\n', numel(constSet));
    constSet = local_padRnfcCandidates(constSet, Ns, Np, Nd, 3);
end
constSet = constSet(1:min(3, numel(constSet)));
end

function out = local_padRnfcCandidates(constSet, Ns, Np, Nd, nNeed)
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

function visSt = local_visStats(visible)
visCount = squeeze(sum(visible, 2));
visSt = struct( ...
    'mean', mean(visCount(:)), ...
    'max', max(visCount(:)), ...
    'pct_ge1', 100 * nnz(visCount >= 1) / numel(visCount), ...
    'pct_ge2', 100 * nnz(visCount >= 2) / numel(visCount));
end

function pct = local_pctEpochsImproved(pdopBds, pdopHyb)
ok = isfinite(pdopBds) & isfinite(pdopHyb);
if ~any(ok(:))
    pct = 0;
    return
end
pct = 100 * mean(pdopHyb(ok) < pdopBds(ok));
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
