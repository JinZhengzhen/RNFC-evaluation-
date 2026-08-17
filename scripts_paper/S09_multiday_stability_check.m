%% S09_multiday_stability_check.m
% Phase 8-VERIFY: minimal stability check — RNFC R1 vs Walker W3.
%
% Answers one question: does R1 beat W3 on independent time segments?
% When DOY126 BRDM is unavailable, uses DOY125 split-half (AM/PM).

function S09_multiday_stability_check %#ok<DEFNU>

clc;
root = fileparts(fileparts(mfilename('fullpath')));
cd(root);
restoredefaultpath;
setup_paths();

fprintf('S09_multiday_stability_check: Phase 8-VERIFY\n');

%% ===== Configuration (aligned with S06 full campaign) =====
brdm125 = fullfile(root, 'data', 'gnss_almanac', 'BRDM00DLR_S_20251250000_01D_MN.rnx');
brdm126 = fullfile(root, 'data', 'gnss_almanac', 'BRDM00DLR_S_20251260000_01D_MN.rnx');

RE = 6378137.0;
Ns = 24;
Np = 14;
Nd = 1;
iRad55 = deg2rad(55);
aRgt = orbit.rgt_semi_major_axis(Np, Nd, iRad55, 'eccentricity', 0);
orbitCommon = struct('a', aRgt, 'e', 0, 'i', iRad55, 'argp', 0);

latDeg = linspace(18, 50, 7);
lonDeg = linspace(95, 125, 7);
dtMin = 5;
NtDay = 288;
NtHalf = NtDay / 2;

[LonG, LatG] = meshgrid(lonDeg, latDeg);
grid = struct('lat', deg2rad(LatG(:)), 'lon', deg2rad(LonG(:)), ...
    'alt', zeros(numel(LatG), 1), 'weights', ones(numel(LatG), 1), ...
    'name', "s09_" + string(1:numel(LatG)));

walkerW3 = struct('P', 3, 'S', 8, 'F', 1);
rnfcSet = rnfc.enumerate_all(Ns, [Np, Nd], 'deduplicate', true, 'verbose', false);
if isempty(rnfcSet)
    error('TWRNFC:paper:S09NoRnfc', 'No RNFC candidates for Ns=%d Np=%d.', Ns, Np);
end
r1Params = rnfcSet(1);

visOpts = struct('min_elevation_deg', 10, 'precision', 'single', 'store_sat_ecef', true);
accOpts = struct('min_elevation_deg', 10, 'sensor_half_angle_deg', 60, ...
    'use_RGT_periodicity', true, 'Np', Np, 'Nd', Nd, ...
    'precision', 'single', 'store_sat_ecef', true);

if isfile(brdm126)
    brdm_files = {brdm125; brdm126};
    day_labels = {'DOY125 (2025-05-05)', 'DOY126 (2025-05-06)'};
    modeTag = 'two_day';
    fprintf('  Mode: two-day (DOY125 + DOY126)\n');
else
    brdm_files = {brdm125};
    day_labels = {'DOY125 AM (00:00-11:55)', 'DOY125 PM (12:00-23:55)'};
    modeTag = 'split_half';
    fprintf('  Mode: split-half (DOY126 BRDM not found)\n');
    fprintf('  Download: BRDM00DLR_S_20251260000_01D_MN.rnx from CDDIS brdc/2025/\n');
end

nSeg = numel(day_labels);
results = repmat(local_blank_result(), nSeg, 1);

for d = 1:nSeg
    fprintf('\n===== %s =====\n', day_labels{d});

    if strcmp(modeTag, 'two_day')
        assert(isfile(brdm_files{d}), 'BRDM missing: %s', brdm_files{d});
        almRaw = navperf.load_gnss_almanac(brdm_files{d}, 'BDS');
        epochsRaw = [almRaw.epoch_utc];
        epochsRaw = epochsRaw(isfinite(epochsRaw));
        refTime = dateshift(min(epochsRaw), 'start', 'hour');
        refTime.TimeZone = 'UTC';
        t_arr = refTime + minutes((0:NtDay - 1).' * dtMin);
        t_arr.TimeZone = 'UTC';
    else
        assert(isfile(brdm_files{1}), 'BRDM missing: %s', brdm_files{1});
        almRaw = navperf.load_gnss_almanac(brdm_files{1}, 'BDS');
        epochsRaw = [almRaw.epoch_utc];
        epochsRaw = epochsRaw(isfinite(epochsRaw));
        refTime = dateshift(min(epochsRaw), 'start', 'hour');
        refTime.TimeZone = 'UTC';
        if d == 1
            t_arr = refTime + minutes((0:NtHalf - 1).' * dtMin);
        else
            t_arr = refTime + minutes((NtHalf:NtDay - 1).' * dtMin);
        end
        t_arr.TimeZone = 'UTC';
    end

    Nt = numel(t_arr);
    fprintf('  Time: %s -> %s, Nt=%d (dt=%d min)\n', ...
        char(string(t_arr(1), 'yyyy-MM-dd HH:mm:ss')), ...
        char(string(t_arr(end), 'yyyy-MM-dd HH:mm:ss')), Nt, dtMin);

    almUnique = navperf.select_unique_almanac_records(almRaw, refTime);
    alm = navperf.filter_healthy_almanac(navperf.filter_bds3_prn(almUnique));
    if isempty(alm)
        error('TWRNFC:paper:S09NoAlm', 'No healthy BDS after filter for segment %d.', d);
    end
    fprintf('  BDS satellites: %d\n', numel(alm));

    visBDS = navperf.gnss_visibility(alm, grid, t_arr, visOpts);
    accEmpty = struct('visible', false(numel(grid.lat), 0, Nt), ...
        'elevation', nan(numel(grid.lat), 0, Nt, 'single'), 't_arr', t_arr, ...
        'meta', struct('sat_ecef', zeros(3, 0, Nt, 'single')));
    dopBdsOpts = struct('system_id_GNSS', repmat("BDS", numel(alm), 1), ...
        'clock_per_system', true, 'frame', "ENU", 'use_parallel', false);
    dopBDS = navperf.dop_timeseries(accEmpty, visBDS, grid, t_arr, dopBdsOpts);
    pdopBds = double(dopBDS.PDOP);
    results(d).pdop_bds_mean = mean(pdopBds(isfinite(pdopBds)), 'omitnan');
    fprintf('  BDS-only mean PDOP: %.4f\n', results(d).pdop_bds_mean);

    walker = validate.build_walker_delta(Ns, walkerW3.P, walkerW3.S, walkerW3.F, ...
        orbitCommon.a, orbitCommon.e, orbitCommon.i, orbitCommon.argp, refTime);
    [accW3, ~] = coverage.compute_access(walker, grid, t_arr, accOpts);
    dopW3 = local_hybrid_dop(accW3, visBDS, grid, t_arr, Ns, numel(alm));
    pdopW3 = double(dopW3.PDOP);
    results(d).pdop_w3_mean = mean(pdopW3(isfinite(pdopW3)), 'omitnan');
    fprintf('  W3 hybrid mean PDOP: %.4f\n', results(d).pdop_w3_mean);

    cR = rnfc.params_to_constellation(r1Params, orbitCommon);
    cR.epoch_utc = refTime;
    [accR1, ~] = coverage.compute_access(cR, grid, t_arr, accOpts);
    dopR1 = local_hybrid_dop(accR1, visBDS, grid, t_arr, Ns, numel(alm));
    pdopR1 = double(dopR1.PDOP);
    results(d).pdop_r1_mean = mean(pdopR1(isfinite(pdopR1)), 'omitnan');
    fprintf('  R1 hybrid mean PDOP: %.4f\n', results(d).pdop_r1_mean);

    results(d).r1_wins = results(d).pdop_r1_mean < results(d).pdop_w3_mean;
    results(d).gain_abs = results(d).pdop_w3_mean - results(d).pdop_r1_mean;
    results(d).gain_pct = 100 * results(d).gain_abs / max(results(d).pdop_w3_mean, eps);
    fprintf('  R1 wins? %s  (gain %.4f / %.2f%%)\n', ...
        string(results(d).r1_wins), results(d).gain_abs, results(d).gain_pct);
end

%% ===== Summary table =====
fprintf('\n\n========== 多日稳定性验证结果 ==========\n');
fprintf('Mode: %s\n', modeTag);
colW = 26;
fprintf('%-25s | %*s | %*s\n', '', colW, day_labels{1}, colW, day_labels{2});
fprintf('%s\n', repmat('-', 1, 25 + 2 + colW + 3 + colW));
fprintf('%-25s | %*.*f | %*.*f\n', 'BDS-only mean PDOP', colW, 4, results(1).pdop_bds_mean, colW, 4, results(2).pdop_bds_mean);
fprintf('%-25s | %*.*f | %*.*f\n', 'W3 hybrid mean PDOP', colW, 4, results(1).pdop_w3_mean, colW, 4, results(2).pdop_w3_mean);
fprintf('%-25s | %*.*f | %*.*f\n', 'R1 hybrid mean PDOP', colW, 4, results(1).pdop_r1_mean, colW, 4, results(2).pdop_r1_mean);
fprintf('%-25s | %*.*f | %*.*f\n', 'R1 gain (abs)', colW, 4, results(1).gain_abs, colW, 4, results(2).gain_abs);
fprintf('%-25s | %*.*f%% | %*.*f%%\n', 'R1 gain (%)', colW, 2, results(1).gain_pct, colW, 2, results(2).gain_pct);
fprintf('%-25s | %*s | %*s\n', 'R1 wins?', colW, string(results(1).r1_wins), colW, string(results(2).r1_wins));

fprintf('\n');
if all([results.r1_wins])
    fprintf('结论: RNFC R1 在两段数据中均优于 Walker W3 — 信号稳定\n');
    verdict = "STABLE";
elseif any([results.r1_wins])
    fprintf('结论: RNFC R1 仅在一段时间段优于 Walker W3 — 信号不稳定，需调查\n');
    verdict = "MIXED";
else
    fprintf('结论: RNFC R1 在两段数据中均未优于 Walker W3 — 信号可能是假象\n');
    verdict = "UNSTABLE";
end

%% ===== Save =====
ts = datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd''T''HHmmss''Z');
ts = replace(string(ts), ":", "");
outDir = fullfile(root, 'data', 'paper_results');
if ~isfolder(outDir)
    mkdir(outDir);
end
matPath = fullfile(outDir, char(ts + "_multiday_stability.mat"));
meta = struct('mode', modeTag, 'day_labels', {day_labels}, ...
    'orbitCommon', orbitCommon, 'walkerW3', walkerW3, 'r1Params', r1Params, ...
    'grid_size', numel(grid.lat), 'dt_min', dtMin, 'verdict', verdict);
save(matPath, 'results', 'meta', 'day_labels', 'orbitCommon', 'walkerW3', 'r1Params');
fprintf('\n结果已保存: %s\n', matPath);

end

function dopTab = local_hybrid_dop(accLEO, visBDS, grid, t_arr, Ns, nBds)
dopHybridOpts = struct( ...
    'system_id_LEO', repmat("LEO", Ns, 1), ...
    'system_id_GNSS', repmat("BDS", nBds, 1), ...
    'clock_per_system', true, 'frame', "ENU", 'use_parallel', false);
dopTab = navperf.dop_timeseries(accLEO, visBDS, grid, t_arr, dopHybridOpts);
end

function s = local_blank_result()
s = struct('pdop_bds_mean', NaN, 'pdop_w3_mean', NaN, 'pdop_r1_mean', NaN, ...
    'r1_wins', false, 'gain_abs', NaN, 'gain_pct', NaN);
end
