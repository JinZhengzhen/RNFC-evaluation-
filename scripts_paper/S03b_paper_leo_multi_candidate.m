%% S03b_paper_leo_multi_candidate.m
%S03B_PAPER_LEO_MULTI_CANDIDATE  Round 07B Phase 3: LEO RGT (Np~14) + multi Walker/RNFC.
%
%   Corrects Phase 2 GEO (Np=1) to LEO RGT. Up to 3 Walker + 3 RNFC candidates.
%   result_level = pilot_diagnostic; no scientific conclusions.

function S03b_paper_leo_multi_candidate %#ok<DEFNU>
root = fileparts(fileparts(mfilename('fullpath')));
paperDir = fullfile(root, 'scripts_paper');
utilsDir = fullfile(paperDir, 'paper_utils');
addpath(utilsDir); %#ok<ADDPATH>
cPath = onCleanup(@() rmpath(utilsDir));

quick = local_envFlag('PAPER_S03B_QUICK');
fprintf('S03b_paper_leo_multi_candidate: Phase 3 LEO RGT (%s)\n', ternary(quick, 'quick', 'full'));

fprintf('  [1/10] S00_validate_paper_contracts ...\n');
cd(paperDir);
S00_validate_paper_contracts;

cd(root);
setup_paths();
evalVer = navperf.dop_evaluator_version();
RE = 6378137.0;

runId = string(strtrim(getenv('PAPER_RUN_ID')));
if strlength(runId) == 0
    ts = datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd''T''HHmmss''Z');
    runId = string(ts) + "_leo_multi_candidate";
    runId = replace(runId, ":", "");
end
dataAssetId = string(strtrim(getenv('PAPER_DATA_ASSET_ID')));
if strlength(dataAssetId) == 0
    dataAssetId = "gnss_brdm_2025_125_01d_single_day";
end

%% Task 1: LEO RGT altitude scan
fprintf('  [2/10] RGT altitude scan (Np=13,14,15; Nd=1) ...\n');
iRad = deg2rad(55);
Nd = 1;
[rgtRows, Np] = local_rgtAltitudeScan(iRad, Nd, RE);
for k = 1:numel(rgtRows)
    fprintf('    Np=%d Nd=%d → a=%.1f km h=%.1f km is_LEO=%d\n', ...
        rgtRows(k).Np, rgtRows(k).Nd, rgtRows(k).a_km, rgtRows(k).h_km, rgtRows(k).is_LEO);
end
ixRgt = find([rgtRows.Np] == Np, 1, 'first');
aLeo = rgtRows(ixRgt).a_m;
hLeo = rgtRows(ixRgt).h_km;
rgtCheck = struct( ...
    'selected_Np', Np, ...
    'selected_Nd', Nd, ...
    'a_km', aLeo / 1000, ...
    'h_km', hLeo, ...
    'is_LEO', logical(rgtRows(ixRgt).is_LEO), ...
    'scan', rgtRows, ...
    'phase2_geo_note', 'Phase 2 used Np=1 Nd=1 (~42164 km, GEO); Phase 3 uses LEO RGT.');

orbitCommon = struct('a', aLeo, 'e', 0, 'i', iRad, 'argp', 0);

%% BDS + grid + time (Phase 1 parity)
fprintf('  [3/10] BDS + grid + t_arr ...\n');
bdsFile = local_find_bds_file(root);
almRaw = navperf.load_gnss_almanac(string(bdsFile), "BDS");
epochsRaw = [almRaw.epoch_utc];
epochsRaw = epochsRaw(isfinite(epochsRaw));
refTime = dateshift(min(epochsRaw), 'start', 'hour');
refTime.TimeZone = 'UTC';
almUnique = navperf.select_unique_almanac_records(almRaw, refTime);
alm = navperf.filter_healthy_almanac(navperf.filter_bds3_prn(almUnique));
if isempty(alm)
    error('TWRNFC:paper:S03bNoAlm', 'No healthy BDS after filter.');
end

Nt = 24;
if quick
    Nt = 2;
end
t_arr = refTime + hours(0:Nt - 1)';
t_arr.TimeZone = 'UTC';

if quick
    latDeg = [30, 40];
    lonDeg = [105, 115];
else
    latDeg = [25, 35, 45];
    lonDeg = [100, 110, 120];
end
[LonG, LatG] = meshgrid(lonDeg, latDeg);
grid = struct('lat', deg2rad(LatG(:)), 'lon', deg2rad(LonG(:)), ...
    'alt', zeros(numel(LatG), 1), 'weights', ones(numel(LatG), 1), ...
    'name', "s03b_" + string(1:numel(LatG))');
Ngrid = numel(grid.lat);

visOpts = struct('min_elevation_deg', 10, 'precision', 'single', 'store_sat_ecef', true);
visBDS = navperf.gnss_visibility(alm, grid, t_arr, visOpts);
accEmptyLEO = struct('visible', false(Ngrid, 0, Nt), ...
    'elevation', nan(Ngrid, 0, Nt, 'single'), 't_arr', t_arr, ...
    'meta', struct('sat_ecef', zeros(3, 0, Nt, 'single')));
dopBdsOpts = struct('system_id_GNSS', repmat("BDS", numel(alm), 1), ...
    'clock_per_system', true, 'frame', "ENU", 'use_parallel', false);
dopBDS = navperf.dop_timeseries(accEmptyLEO, visBDS, grid, t_arr, dopBdsOpts);
bdsPdopStats = local_pdopStats(double(dopBDS.PDOP));

clockModel = struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true);

accOpts = struct('min_elevation_deg', 10, 'sensor_half_angle_deg', 60, ...
    'use_RGT_periodicity', true, 'Np', Np, 'Nd', Nd, ...
    'precision', 'single', 'store_sat_ecef', true);

%% RNFC candidates
fprintf('  [4/10] RNFC enumerate_all (Ns=6, [%d,%d]) ...\n', Np, Nd);
Ns = 6;
[constSet, Np, ixRgt, aLeo, hLeo] = local_resolveRnfcCandidates(Ns, Np, Nd, rgtRows);
orbitCommon.a = aLeo;
accOpts.Np = Np;
accOpts.Nd = Nd;
rgtCheck.selected_Np = Np;
rgtCheck.a_km = aLeo / 1000;
rgtCheck.h_km = hLeo;
rgtCheck.is_LEO = logical(rgtRows(ixRgt).is_LEO);
if isempty(constSet)
    error('TWRNFC:paper:S03bNoRnfc', 'No RNFC candidates for Ns=%d after Np fallback.', Ns);
end
dopHybridOpts = struct( ...
    'system_id_LEO', repmat("LEO", Ns, 1), ...
    'system_id_GNSS', repmat("BDS", numel(alm), 1), ...
    'clock_per_system', true, 'frame', "ENU", 'use_parallel', false);
nRnfc = min(3, numel(constSet));
if quick
    nRnfc = min(1, nRnfc);
end

%% Walker candidate table
walkerSpecs = local_walkerSpecs(Ns, quick);
nWalker = numel(walkerSpecs);

fprintf('  [5/10] evaluate %d Walker + %d RNFC candidates ...\n', nWalker, nRnfc);
walkerResults(nWalker) = struct('id', "", 'config', struct(), 'pdop', struct());
rnfcResults(nRnfc) = struct('id', "", 'config', struct(), 'pdop', struct());
fairnessEntries = struct('pair', {}, 'type', {}, 'all_pass', {});
accW1 = [];
accR1 = [];

for w = 1:nWalker
    sp = walkerSpecs(w);
    walker = validate.build_walker_delta(Ns, sp.P, sp.S, sp.F, orbitCommon.a, ...
        orbitCommon.e, orbitCommon.i, orbitCommon.argp, refTime);
    [accW, ~] = coverage.compute_access(walker, grid, t_arr, accOpts);
    dopW = local_hybridDop(accW, visBDS, grid, t_arr, Ns, numel(alm));
    st = local_pdopStats(double(dopW.PDOP));
    walkerResults(w).id = sp.id;
    walkerResults(w).config = struct('Ns', Ns, 'P', sp.P, 'S', sp.S, 'F', sp.F, ...
        'Np', Np, 'Nd', Nd, 'a_km', aLeo / 1000, 'h_km', hLeo, 'i_deg', 55);
    walkerResults(w).pdop = st;
    if w == 1
        accW1 = accW;
    end
end

for r = 1:nRnfc
    p = constSet(r);
    cR = rnfc.params_to_constellation(p, orbitCommon);
    cR.epoch_utc = refTime;
    [accR, ~] = coverage.compute_access(cR, grid, t_arr, accOpts);
    dopR = local_hybridDop(accR, visBDS, grid, t_arr, Ns, numel(alm));
    st = local_pdopStats(double(dopR.PDOP));
    rnfcResults(r).id = "R" + r;
    rnfcResults(r).config = struct('Ns', p.Ns, 'Np', p.Np, 'Nd', p.Nd, ...
        'NOmega', p.NOmega, 'Fn', p.Fn, 'Fd', p.Fd, 'Fh', p.Fh, 'eta', p.eta, ...
        'k_shift', p.k_shift, 'a_km', aLeo / 1000, 'h_km', hLeo);
    rnfcResults(r).pdop = st;
    if r == 1
        accR1 = accR;
    end
end

fPair = struct('all_pass', true);
if ~isempty(accW1) && ~isempty(accR1)
    fprintf('  [6/10] assert_fairness W1 vs R1 (independent configs) ...\n');
    [fairWalker, fairRnfc] = build_fairness_config_pair(dataAssetId, evalVer, ...
        dopHybridOpts, grid, accW1.t_arr, accR1.t_arr);
    fPair = assert_fairness(fairWalker, fairRnfc);
    fairnessEntries(end + 1) = struct('pair', "W1_vs_R1", 'type', "cross", ...
        'all_pass', fPair.all_pass); %#ok<AGROW>
end

allFairPass = fPair.all_pass;
if ~isempty(fairnessEntries)
    allFairPass = all([fairnessEntries.all_pass]);
end
fairnessDoc = struct('entries', fairnessEntries, 'all_pass', allFairPass, ...
    'w1_r1_pair', fPair, 'timestamp', char(datetime('now', 'TimeZone', 'UTC', ...
    'Format', "yyyy-MM-dd'T'HH:mm:ss'Z'")));

fprintf('  [7/10] write JSON outputs ...\n');
runRoot = fullfile(root, 'data', 'paper_results', char(runId));
if ~isfolder(runRoot)
    mkdir(runRoot);
end

phase2Geo = struct('Np', 1, 'Nd', 1, 'a_km', 42163.9, 'h_km', 35785.7, ...
    'pdop_mean_reference', 1.695, 'note', 'Phase 2 GEO run 20260517T143542Z');

comparison = struct( ...
    'phase2_geo_reference', phase2Geo, ...
    'phase3_leo_rgt', struct('Np', Np, 'Nd', Nd, 'a_km', aLeo / 1000, 'h_km', hLeo), ...
    'bds_only_pdop', bdsPdopStats, ...
    'walker_candidates', walkerResults, ...
    'rnfc_candidates', rnfcResults, ...
    'pair_w1_r1', struct( ...
        'walker_pdop', walkerResults(1).pdop, ...
        'rnfc_pdop', rnfcResults(1).pdop), ...
    'n_grid', Ngrid, ...
    'n_epochs', Nt, ...
    'note', 'Numeric only; no winner/loser; LEO intermittent coverage expected.');

local_writeJson(fullfile(runRoot, 'rgt_altitude_check.json'), rgtCheck);
local_writeJson(fullfile(runRoot, 'fairness_check.json'), fairnessDoc);
local_writeJson(fullfile(runRoot, 'comparison_summary.json'), comparison);

metrics = struct( ...
    'n_alm_healthy', numel(alm), ...
    'Np', Np, 'Nd', Nd, 'h_km', hLeo, 'a_km', aLeo / 1000, ...
    'n_walker_candidates', nWalker, 'n_rnfc_candidates', nRnfc, ...
    'walker_w1_pdop_mean', walkerResults(1).pdop.mean, ...
    'rnfc_r1_pdop_mean', rnfcResults(1).pdop.mean, ...
    'bds_only_pdop_mean', bdsPdopStats.mean, ...
    'fairness_all_pass', allFairPass);

manifestIn = struct( ...
    'run_id', char(runId), ...
    'result_level', 'pilot_diagnostic', ...
    'data_asset_id', char(dataAssetId), ...
    'evaluator_version', evalVer, ...
    'clock_model', clockModel, ...
    'constellation_types', ["walker", "rnfc"], ...
    'constellation_type', 'BDS_LEO_Walker_RNFC_multi_pilot', ...
    'metrics', metrics, ...
    'pipeline_entry', 'scripts_paper/S03b_paper_leo_multi_candidate.m', ...
    'forbidden_inputs_used', {{}}, ...
    'legacy_inputs_used', {{}}, ...
    'authorization_status', 'Round07B_AUTHORIZED', ...
    'official', false, ...
    'publication_grade', false, ...
    'notes', 'Phase 3 LEO RGT multi-candidate; not conclusion');
manifestPath = write_result_manifest(manifestIn, root);

fprintf('S03b_paper_leo_multi_candidate: complete\n');
fprintf('  run_root: %s\n', runRoot);
fprintf('  Np=%d Nd=%d a=%.1f km h=%.1f km is_LEO=%d\n', Np, Nd, aLeo / 1e3, hLeo, rgtCheck.is_LEO);
if ~isempty(walkerResults)
    fprintf('  W1 PDOP mean=%.3f pct_valid=%.1f%%\n', ...
        walkerResults(1).pdop.mean, walkerResults(1).pdop.pct_valid);
end
if ~isempty(rnfcResults)
    fprintf('  R1 PDOP mean=%.3f pct_valid=%.1f%%\n', ...
        rnfcResults(1).pdop.mean, rnfcResults(1).pdop.pct_valid);
end
fprintf('  BDS-only mean=%.3f | fairness all_pass=%d\n', bdsPdopStats.mean, allFairPass);
end

function dopTab = local_hybridDop(accLEO, visBDS, grid, t_arr, Ns, nBds)
dopHybridOpts = struct( ...
    'system_id_LEO', repmat("LEO", Ns, 1), ...
    'system_id_GNSS', repmat("BDS", nBds, 1), ...
    'clock_per_system', true, 'frame', "ENU", 'use_parallel', false);
dopTab = navperf.dop_timeseries(accLEO, visBDS, grid, t_arr, dopHybridOpts);
end

function specs = local_walkerSpecs(Ns, quick)
if quick
    specs = struct('id', "W1", 'P', 2, 'S', Ns / 2, 'F', 1);
    return
end
specs(1) = struct('id', "W1", 'P', 2, 'S', Ns / 2, 'F', 1);
specs(2) = struct('id', "W2", 'P', 3, 'S', Ns / 3, 'F', 1);
specs(3) = struct('id', "W3", 'P', 2, 'S', Ns / 2, 'F', 0);
end

function [constSet, NpOut, ixRgt, aLeo, hLeo] = local_resolveRnfcCandidates(Ns, NpIn, Nd, rgtRows)
NpOut = NpIn;
constSet = rnfc.enumerate_all(Ns, [NpOut, Nd], 'deduplicate', true, 'verbose', false);
if isempty(constSet)
    for NpTry = [15, 13]
        if NpTry == NpOut
            continue
        end
        trial = rnfc.enumerate_all(Ns, [NpTry, Nd], 'deduplicate', true, 'verbose', false);
        if ~isempty(trial)
            constSet = trial;
            NpOut = NpTry;
            break
        end
    end
end
ixRgt = find([rgtRows.Np] == NpOut, 1, 'first');
if isempty(ixRgt)
    error('TWRNFC:paper:S03bRgtNp', 'No RGT scan row for selected Np=%d.', NpOut);
end
aLeo = rgtRows(ixRgt).a_m;
hLeo = rgtRows(ixRgt).h_km;
end

function [rows, NpSel] = local_rgtAltitudeScan(iRad, Nd, RE)
npList = [13, 14, 15];
rows = struct('Np', {}, 'Nd', {}, 'a_m', {}, 'a_km', {}, 'h_km', {}, 'is_LEO', {}, 'ok', {});
NpSel = 14;
for k = 1:numel(npList)
    NpTry = npList(k);
    ok = true;
    try
        a = orbit.rgt_semi_major_axis(NpTry, Nd, iRad, 'eccentricity', 0);
    catch
        a = NaN;
        ok = false;
    end
    h_km = (a - RE) / 1000;
    a_km = a / 1000;
    isLeo = ok && h_km >= 400 && h_km <= 2000;
    rows(k) = struct('Np', NpTry, 'Nd', Nd, 'a_m', a, 'a_km', a_km, ...
        'h_km', h_km, 'is_LEO', isLeo, 'ok', ok);
end
ix = find([rows.Np] == 14 & [rows.is_LEO], 1);
if isempty(ix)
    ix = find([rows.is_LEO], 1, 'first');
end
if isempty(ix)
    NpSel = 14;
    if ~rows(2).ok
        error('TWRNFC:paper:S03bRgtFail', 'RGT failed for Np=14; see rgt_altitude_check.');
    end
else
    NpSel = rows(ix).Np;
end
end

function s = ternary(cond, a, b)
if cond, s = a; else, s = b; end
end

function tf = local_envFlag(name)
tf = strcmpi(strtrim(getenv(name)), '1') || strcmpi(strtrim(getenv(name)), 'true');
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
