classdef paper_multiday_data_test < matlab.unittest.TestCase

    properties
        Root
        TempDir
        BaselinePath
    end

    methods (TestMethodSetup)
        function setup(testCase)
            testCase.Root = fileparts(fileparts(mfilename('fullpath')));
            testCase.TempDir = tempname;
            mkdir(testCase.TempDir);
            fixDir = fullfile(testCase.Root, 'tests', 'fixtures');
            if ~isfolder(fixDir)
                mkdir(fixDir);
            end
            testCase.BaselinePath = fullfile(fixDir, 'gnss_single_vis_baseline.mat');
            cd(testCase.Root);
            setup_paths();
        end
    end

    methods (TestMethodTeardown)
        function teardown(testCase)
            if isfolder(testCase.TempDir)
                rmdir(testCase.TempDir, 's');
            end
        end
    end

    methods (Test)

        function test_load_multiday_merges_records(testCase)
            files = dir(fullfile(testCase.Root, 'data', 'gnss_almanac', 'BRDM*.rnx'));
            testCase.assumeFalse(isempty(files), 'BRDM fixture required');
            src = fullfile(files(1).folder, files(1).name);
            f1 = fullfile(testCase.TempDir, 'brdm_copy_a.rnx');
            f2 = fullfile(testCase.TempDir, 'brdm_copy_b.rnx');
            copyfile(src, f1);
            copyfile(src, f2);

            nOne = numel(navperf.load_gnss_almanac(src, "BDS"));
            [almRaw, info] = navperf.load_multiday_brdm({f1, f2}, "BDS");
            testCase.verifyEqual(numel(almRaw), 2 * nOne);
            testCase.verifyEqual(numel(info), 2);
            testCase.verifyGreaterThan(info(1).n_bds_records, 0);
            testCase.verifyGreaterThan(info(2).n_bds_records, 0);
        end

        function test_select_ephemeris_nearest_toe(testCase)
            almRaw = local_synthetic_alm_three_toe();
            t_arr = datetime(2025, 5, 5, 1, 30, 0, 'TimeZone', 'UTC');
            [eph_index, valid, prn_list] = navperf.select_ephemeris_by_toe(almRaw, t_arr, 2.0);

            testCase.verifyEqual(numel(prn_list), 1);
            testCase.verifyTrue(valid(1));
            toe_sel = almRaw(eph_index(1)).toe_utc;
            testCase.verifyEqual(hour(toe_sel), 2);
        end

        function test_select_ephemeris_cross_day_boundary(testCase)
            almRaw = local_synthetic_alm_cross_day();
            t_arr = datetime(2025, 5, 5, 23, 50, 0, 'TimeZone', 'UTC');
            [eph_index, valid, ~] = navperf.select_ephemeris_by_toe(almRaw, t_arr, 2.0);

            testCase.verifyTrue(valid(1));
            toe_sel = almRaw(eph_index(1)).toe_utc;
            testCase.verifyEqual(day(toe_sel), 6);
            testCase.verifyEqual(hour(toe_sel), 0);
            testCase.verifyEqual(minute(toe_sel), 20);
        end

        function test_select_ephemeris_beyond_validity(testCase)
            almRaw = local_synthetic_alm_single_toe();
            t_arr = datetime(2025, 5, 5, 6, 0, 0, 'TimeZone', 'UTC');
            [eph_index, valid, ~] = navperf.select_ephemeris_by_toe(almRaw, t_arr, 2.0);

            testCase.verifyFalse(valid(1));
            testCase.verifyEqual(eph_index(1), 0);
        end

        function test_gnss_visibility_multiday_mode_exists(testCase)
            almRaw = local_synthetic_alm_three_toe();
            grid = struct('lat', deg2rad(30), 'lon', deg2rad(110), 'alt', 0);
            t_arr = datetime(2025, 5, 5, 0, 0, 0, 'TimeZone', 'UTC') + hours(0:2:4);
            opts = struct('min_elevation_deg', 10, 'precision', 'single', ...
                'store_sat_ecef', true, 'ephemeris_mode', 'multiday', ...
                'max_toe_age_hours', 2.0);
            vis = navperf.gnss_visibility(almRaw, grid, t_arr, opts);
            testCase.verifyEqual(size(vis.visible), [1, 1, numel(t_arr)]);
            testCase.verifyEqual(vis.meta.ephemeris_mode, 'multiday');
        end

        function test_gnss_visibility_single_mode_unchanged(testCase)
            files = dir(fullfile(testCase.Root, 'data', 'gnss_almanac', 'BRDM*.rnx'));
            testCase.assumeFalse(isempty(files), 'BRDM fixture required');

            brdm_path = fullfile(files(1).folder, files(1).name);
            almRaw = navperf.load_gnss_almanac(brdm_path, "BDS");
            epochs = [almRaw.epoch_utc];
            refTime = dateshift(min(epochs(isfinite(epochs))), 'start', 'hour');
            refTime.TimeZone = 'UTC';
            alm = navperf.filter_healthy_almanac(navperf.filter_bds3_prn( ...
                navperf.select_unique_almanac_records(almRaw, refTime)));

            latDeg = [25, 35, 45];
            lonDeg = [100, 110, 120];
            [LonG, LatG] = meshgrid(lonDeg, latDeg);
            grid = struct('lat', deg2rad(LatG(:)), 'lon', deg2rad(LonG(:)), ...
                'alt', zeros(numel(LatG), 1));
            t_arr = refTime + hours(0:23);
            opts = struct('min_elevation_deg', 10, 'precision', 'single', ...
                'store_sat_ecef', true);

            vis = navperf.gnss_visibility(alm, grid, t_arr, opts);

            if ~isfile(testCase.BaselinePath)
                baseline = struct( ...
                    'n_visible', sum(vis.visible(:)), ...
                    'sz', size(vis.visible), ...
                    'mean_el', mean(vis.elevation(isfinite(vis.elevation))), ...
                    'nsat', size(vis.visible, 2));
                save(testCase.BaselinePath, 'baseline');
            else
                S = load(testCase.BaselinePath, 'baseline');
                baseline = S.baseline;
            end

            testCase.verifyEqual(size(vis.visible), baseline.sz);
            testCase.verifyEqual(sum(vis.visible(:)), baseline.n_visible);
            testCase.verifyEqual(mean(vis.elevation(isfinite(vis.elevation))), ...
                baseline.mean_el, 'AbsTol', 1e-5);
            testCase.verifyEqual(size(vis.visible, 2), baseline.nsat);
        end

        function test_s08a_detects_missing_file(testCase)
            f1 = fullfile(testCase.TempDir, 'ok_day.rnx');
            local_write_mock_brdm(f1, local_mock_entries_day1());
            missing = fullfile(testCase.TempDir, 'missing_day.rnx');

            report = local_s08a_readiness_check({f1, missing}, struct('year', 2025, 'doys', [125, 126]));
            testCase.verifyEqual(report.verdict, "NOT READY");
            testCase.verifyTrue(any(contains(string(report.issues), "Missing")));
        end
    end
end

%% --- Mock RINEX writer ---

function local_write_mock_brdm(path, entries)
header = [ ...
    "     3.04           NAVIGATION DATA     M                   RINEX VERSION / TYPE"
    "mock                test                20260518 000000 UTC PGM / RUN BY / DATE "
    "                                                            END OF HEADER       "];
fid = fopen(path, 'w');
assert(fid > 0);
c = onCleanup(@() fclose(fid));
for k = 1:numel(header)
    fprintf(fid, '%s\n', header(k));
end
for e = 1:numel(entries)
    local_write_rinex_block(fid, entries(e));
end
end

function local_write_rinex_block(fid, e)
fprintf(fid, 'C%02d %04d %02d %02d %02d %02d %02d %12.12E %12.12E %12.12E\n', ...
    e.prn, e.y, e.mo, e.d, e.h, e.mi, e.s, e.af0, 4.164668609974e-12, 0);
fprintf(fid, '%s\n', local_pad80('     1.000000000000e+00 2.285000000000e+02-1.061115628297e-09 6.675615677160e-01'));
fprintf(fid, '%s\n', local_pad80('     7.328111678362e-06 4.749534418806e-04-7.829628884792e-06 6.493465936661e+03'));
fprintf(fid, '%s\n', local_pad80(sprintf('     %.6e 4.745293408632e-04-9.973067790270e-06 6.493463907242e+03', e.toa_sec)));
fprintf(fid, '%s\n', local_pad80('    -9.778887033463e-08-2.792786990811e+00-1.145526766777e-07'));
fprintf(fid, '%s\n', local_pad80('     1.137510224381e-01 3.003281250000e+02-1.619759195735e+00 2.071514858337e-09'));
fprintf(fid, '%s\n', local_pad80('     3.232277494475e-10 0.000000000000e+00 1.009000000000e+03 0.000000000000e+00'));
fprintf(fid, '%s\n', local_pad80('     2.000000000000e+00 0.000000000000e+00-5.200000000000e-09-9.700000000000e-09'));
fprintf(fid, '%s\n', local_pad80(sprintf('     %.6e 0.000000000000e+00', e.toa_sec)));
end

function s = local_pad80(line)
s = char(line);
if numel(s) < 80
    s = [s, repmat(' ', 1, 80 - numel(s))];
else
    s = s(1:80);
end
end

function entries = local_mock_entries_day1()
entries = repmat(struct('prn', 1, 'y', 2025, 'mo', 5, 'd', 5, 'h', 0, 'mi', 0, 's', 0, ...
    'af0', -3.159272018820e-04, 'toa_sec', 86400), 3, 1);
entries(2).h = 2; entries(2).toa_sec = 93600;
entries(3).h = 23; entries(3).toa_sec = 82800;
end

function entries = local_mock_entries_day2()
entries = repmat(struct('prn', 1, 'y', 2025, 'mo', 5, 'd', 6, 'h', 0, 'mi', 0, 's', 0, ...
    'af0', -3.159272018820e-04, 'toa_sec', 86400), 3, 1);
entries(2).h = 2; entries(2).toa_sec = 93600;
entries(3).h = 4; entries(3).toa_sec = 100800;
end

%% --- Synthetic almanac (select_ephemeris) ---

function almRaw = local_clone_row(template, toe_utc)
almRaw = template;
almRaw.toe_utc = toe_utc;
almRaw.epoch_utc = toe_utc;
almRaw.toa = seconds(toe_utc - datetime(2006, 1, 1, 'TimeZone', 'UTC'));
if almRaw.toa < 0
    almRaw.toa = mod(almRaw.toa, 604800);
end
almRaw.gps_week = floor(days(toe_utc - datetime(2006, 1, 1, 'TimeZone', 'UTC')) / 7);
end

function almRaw = local_synthetic_alm_three_toe()
template = local_template_from_repo();
almRaw = [ ...
    local_clone_row(template, datetime(2025, 5, 5, 0, 0, 0, 'TimeZone', 'UTC')); ...
    local_clone_row(template, datetime(2025, 5, 5, 2, 0, 0, 'TimeZone', 'UTC')); ...
    local_clone_row(template, datetime(2025, 5, 5, 4, 0, 0, 'TimeZone', 'UTC'))];
end

function almRaw = local_synthetic_alm_cross_day()
template = local_template_from_repo();
almRaw = [ ...
    local_clone_row(template, datetime(2025, 5, 5, 23, 0, 0, 'TimeZone', 'UTC')); ...
    local_clone_row(template, datetime(2025, 5, 6, 0, 20, 0, 'TimeZone', 'UTC'))];
end

function almRaw = local_synthetic_alm_single_toe()
template = local_template_from_repo();
almRaw = local_clone_row(template, datetime(2025, 5, 5, 0, 0, 0, 'TimeZone', 'UTC'));
end

function template = local_template_from_repo()
root = fileparts(fileparts(mfilename('fullpath')));
files = dir(fullfile(root, 'data', 'gnss_almanac', 'BRDM*.rnx'));
assert(~isempty(files), 'Need BRDM for synthetic template');
alm = navperf.load_gnss_almanac(fullfile(files(1).folder, files(1).name), "BDS");
ix = find([alm.prn] == 1, 1, 'first');
assert(~isempty(ix));
template = alm(ix);
template.sys = "BDS";
template.toe_utc = template.epoch_utc;
template.system = 'BDS';
end

%% --- S08a readiness (missing-file path for tests) ---

function report = local_s08a_readiness_check(file_list, cfg)
report = struct();
report.verdict = "READY";
report.issues = strings(0, 1);
report.data_asset_id = "gnss_brdm_2025_125to131_07d_multiday";
report.n_days = numel(file_list);
report.brdm_files = [];

for k = 1:numel(file_list)
    f = char(file_list{k});
    row = struct('filename', '', 'doy', NaN, 'exists', isfile(f));
    [~, fn] = fileparts(f);
    row.filename = fn;
    if isfield(cfg, 'doys') && numel(cfg.doys) >= k
        row.doy = cfg.doys(k);
    end
    if ~row.exists
        report.verdict = "NOT READY";
        report.issues(end + 1) = "Missing BRDM file: " + string(f); %#ok<AGROW>
    end
    report.brdm_files = [report.brdm_files; row]; %#ok<AGROW>
end

if strcmp(report.verdict, "READY")
    try
        navperf.load_multiday_brdm(file_list, "BDS");
    catch ME
        report.verdict = "NOT READY";
        report.issues(end + 1) = string(ME.message); %#ok<AGROW>
    end
end
end
