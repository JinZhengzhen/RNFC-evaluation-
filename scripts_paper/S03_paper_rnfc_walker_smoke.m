%% S03_paper_rnfc_walker_smoke.m
%S03_PAPER_RNFC_WALKER_SMOKE  Round 07B Phase 2: minimal RNFC vs Walker fairness loop.
%
%   BDS access shared; same grid/t_arr/evaluator; assert_fairness between arms.
%   result_level = pilot_diagnostic (no scientific conclusions).

function S03_paper_rnfc_walker_smoke %#ok<DEFNU>
root = fileparts(fileparts(mfilename('fullpath')));
paperDir = fullfile(root, 'scripts_paper');
utilsDir = fullfile(paperDir, 'paper_utils');
addpath(utilsDir); %#ok<ADDPATH>
cPath = onCleanup(@() rmpath(utilsDir));

quick = local_envFlag('PAPER_S03_QUICK');
fprintf('S03_paper_rnfc_walker_smoke: Phase 2 RNFC vs Walker (%s)\n', ...
    ternary(quick, 'quick', 'full'));

fprintf('  [1/9] S00_validate_paper_contracts ...\n');
cd(paperDir);
S00_validate_paper_contracts;

cd(root);
setup_paths();
evalVer = navperf.dop_evaluator_version();

runId = string(strtrim(getenv('PAPER_RUN_ID')));
if strlength(runId) == 0
    ts = datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd''T''HHmmss''Z');
    runId = string(ts) + "_rnfc_walker_smoke";
    runId = replace(runId, ":", "");
end
dataAssetId = string(strtrim(getenv('PAPER_DATA_ASSET_ID')));
if strlength(dataAssetId) == 0
    dataAssetId = "gnss_brdm_2025_125_01d_single_day";
end

%% BDS + grid + time (Phase 1 parity)
fprintf('  [2/9] BDS almanac + grid + t_arr ...\n');
bdsFile = local_find_bds_file(root);
almRaw = navperf.load_gnss_almanac(string(bdsFile), "BDS");
epochsRaw = [almRaw.epoch_utc];
epochsRaw = epochsRaw(isfinite(epochsRaw));
refTime = dateshift(min(epochsRaw), 'start', 'hour');
refTime.TimeZone = 'UTC';
almUnique = navperf.select_unique_almanac_records(almRaw, refTime);
alm = navperf.filter_healthy_almanac(navperf.filter_bds3_prn(almUnique));
if isempty(alm)
    error('TWRNFC:paper:S03NoAlm', 'No healthy BDS almanac after filter.');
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
    'name', "s03_" + string(1:numel(LatG))');

visOpts = struct('min_elevation_deg', 10, 'precision', 'single', 'store_sat_ecef', true);
visBDS = navperf.gnss_visibility(alm, grid, t_arr, visOpts);
Ngrid = numel(grid.lat);
accEmptyLEO = struct('visible', false(Ngrid, 0, Nt), ...
    'elevation', nan(Ngrid, 0, Nt, 'single'), 't_arr', t_arr, ...
    'meta', struct('sat_ecef', zeros(3, 0, Nt, 'single')));

dopBdsOpts = struct('system_id_GNSS', repmat("BDS", numel(alm), 1), ...
    'clock_per_system', true, 'frame', "ENU", 'use_parallel', false);
dopBDS = navperf.dop_timeseries(accEmptyLEO, visBDS, grid, t_arr, dopBdsOpts);
bdsPdopStats = local_pdopStats(double(dopBDS.PDOP));

%% Shared orbit (RGT); RNFC enumerate then Walker matched Ns
fprintf('  [3/9] RNFC candidate (enumerate) ...\n');
Np = 1;
Nd = 1;
iRad = deg2rad(55);
orbitCommon = struct();
try
    orbitCommon.a = orbit.rgt_semi_major_axis(Np, Nd, iRad, 'eccentricity', 0);
catch me
    warning('TWRNFC:paper:S03RgtFallback', '%s — using a=7378 km.', me.message);
    orbitCommon.a = 7378e3;
end
orbitCommon.e = 0;
orbitCommon.i = iRad;
orbitCommon.argp = 0;

NsTarget = 6;
constSet = rnfc.enumerate_all(NsTarget, [Np, Nd], 'deduplicate', true, 'verbose', false);
if isempty(constSet)
    for tryNs = [8, 10]
        constSet = rnfc.enumerate_all(tryNs, [Np, Nd], 'deduplicate', true, 'verbose', false);
        if ~isempty(constSet)
            NsTarget = tryNs;
            break
        end
    end
end
if isempty(constSet)
    error('TWRNFC:paper:S03NoRnfc', 'rnfc.enumerate_all returned no candidate for Ns in {6,8,10}.');
end
p = constSet(1);
Ns = double(p.Ns);

fprintf('  [4/9] Walker constellation (Ns=%d) ...\n', Ns);
P = 2;
if mod(Ns, P) ~= 0
    P = local_bestDivisorNearSqrt(Ns);
end
S = Ns / P;
F = 1;
walker = validate.build_walker_delta(Ns, P, S, F, orbitCommon.a, orbitCommon.e, ...
    orbitCommon.i, orbitCommon.argp, refTime);
walker_config = struct('Ns', Ns, 'P', P, 'S', S, 'F', F, 'a_m', orbitCommon.a, ...
    'e', orbitCommon.e, 'i_deg', rad2deg(orbitCommon.i), 'Np', Np, 'Nd', Nd, ...
    'epoch_utc', char(refTime));

fprintf('  [5/9] RNFC constellation (Ns=%d) ...\n', Ns);
cRnfc = rnfc.params_to_constellation(p, orbitCommon);
cRnfc.epoch_utc = refTime;
rnfc_config = struct('Ns', Ns, 'Np', p.Np, 'Nd', p.Nd, 'NOmega', p.NOmega, ...
    'Fn', p.Fn, 'Fd', p.Fd, 'Fh', p.Fh, 'eta', p.eta, 'k_shift', p.k_shift, ...
    'a_m', orbitCommon.a, 'i_deg', rad2deg(orbitCommon.i), 'epoch_utc', char(refTime));

accOpts = struct('min_elevation_deg', 10, 'sensor_half_angle_deg', 60, ...
    'use_RGT_periodicity', true, 'Np', Np, 'Nd', Nd, ...
    'precision', 'single', 'store_sat_ecef', true);

fprintf('  [6/9] compute_access (Walker + RNFC) ...\n');
[accWalker, ~] = coverage.compute_access(walker, grid, t_arr, accOpts);
[accRnfc, ~] = coverage.compute_access(cRnfc, grid, t_arr, accOpts);

dopHybridOpts = struct( ...
    'system_id_LEO', repmat("LEO", Ns, 1), ...
    'system_id_GNSS', repmat("BDS", numel(alm), 1), ...
    'clock_per_system', true, 'frame', "ENU", 'use_parallel', false);

fprintf('  [7/9] dop_timeseries (Walker / RNFC hybrid) ...\n');
dopWalker = navperf.dop_timeseries(accWalker, visBDS, grid, t_arr, dopHybridOpts);
dopRnfc = navperf.dop_timeseries(accRnfc, visBDS, grid, t_arr, dopHybridOpts);

walkerPdopStats = local_pdopStats(double(dopWalker.PDOP));
rnfcPdopStats = local_pdopStats(double(dopRnfc.PDOP));

fprintf('  [8/9] assert_fairness (Walker vs RNFC, independent configs) ...\n');
[fairWalker, fairRnfc] = build_fairness_config_pair(dataAssetId, evalVer, ...
    dopHybridOpts, grid, accWalker.t_arr, accRnfc.t_arr);
fairness = assert_fairness(fairWalker, fairRnfc);

fprintf('  [9/9] write manifests + summaries ...\n');
runRoot = fullfile(root, 'data', 'paper_results', char(runId));
if ~isfolder(runRoot)
    mkdir(runRoot);
end

comparison = struct( ...
    'walker_pdop', walkerPdopStats, ...
    'rnfc_pdop', rnfcPdopStats, ...
    'bds_only_pdop', bdsPdopStats, ...
    'Ns_walker', Ns, ...
    'Ns_rnfc', double(p.Ns), ...
    'walker_config', walker_config, ...
    'rnfc_config', rnfc_config, ...
    'n_grid', Ngrid, ...
    'n_epochs', Nt, ...
    'note', 'Numeric comparison only; no winner/loser conclusion.');

local_writeJson(fullfile(runRoot, 'comparison_summary.json'), comparison);
local_writeJson(fullfile(runRoot, 'fairness_check.json'), fairness);

metrics = struct( ...
    'n_alm_healthy', numel(alm), ...
    'Ns_walker', Ns, ...
    'Ns_rnfc', double(p.Ns), ...
    'walker_pdop_mean', walkerPdopStats.mean, ...
    'rnfc_pdop_mean', rnfcPdopStats.mean, ...
    'bds_only_pdop_mean', bdsPdopStats.mean, ...
    'fairness_all_pass', fairness.all_pass);

manifestIn = struct( ...
    'run_id', char(runId), ...
    'result_level', 'pilot_diagnostic', ...
    'data_asset_id', char(dataAssetId), ...
    'evaluator_version', evalVer, ...
    'clock_model', struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true), ...
    'constellation_types', ["walker", "rnfc"], ...
    'constellation_type', 'BDS_Walker_RNFC_pilot_smoke', ...
    'metrics', metrics, ...
    'pipeline_entry', 'scripts_paper/S03_paper_rnfc_walker_smoke.m', ...
    'forbidden_inputs_used', {{}}, ...
    'legacy_inputs_used', {{}}, ...
    'authorization_status', 'Round07B_AUTHORIZED', ...
    'official', false, ...
    'publication_grade', false, ...
    'notes', 'Phase 2 minimal fairness loop; Ns matched; not conclusion');
manifestPath = write_result_manifest(manifestIn, root);

fprintf('S03_paper_rnfc_walker_smoke: complete\n');
fprintf('  run_root: %s\n', runRoot);
fprintf('  manifest: %s\n', manifestPath);
fprintf('  Walker PDOP mean=%.3f | RNFC mean=%.3f | BDS-only mean=%.3f\n', ...
    walkerPdopStats.mean, rnfcPdopStats.mean, bdsPdopStats.mean);
fprintf('  assert_fairness all_pass=%d Ns_walker=%d Ns_rnfc=%d\n', ...
    fairness.all_pass, Ns, double(p.Ns));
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

function P = local_bestDivisorNearSqrt(Ns)
divs = 1:Ns;
motion = divs(mod(Ns, divs) == 0);
[~, ix] = min(abs(motion - sqrt(Ns)));
P = motion(ix);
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
