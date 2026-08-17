classdef navperf_gnss_visibility_test < matlab.unittest.TestCase
    %NAVPERF_GNSS_VISIBILITY_TEST  Almanac visibility AccessTable protocol.

    methods (Test)
        function test_single_sat_shape_beijing(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            alm = navperf.load_gnss_almanac( ...
                string(fullfile(root, 'data', 'gnss_almanac', 'gps_yuma_sample.yuma')), "GPS");
            alm = alm(1);
            lat0 = deg2rad(39.9);
            lon0 = deg2rad(116.4);
            grid = struct('lat', lat0, 'lon', lon0, 'alt', 0, 'weights', 1, 'name', "bj");
            t0 = datetime(2024, 6, 1, 0, 0, 0, 'TimeZone', 'UTC');
            t_arr = t0 + seconds([0; 60]);
            opts = struct('min_elevation_deg', 10, 'precision', "double", 'store_sat_ecef', true);
            acc = navperf.gnss_visibility(alm, grid, t_arr, opts);
            testCase.verifySize(acc.visible, [1, 1, 2]);
            testCase.verifySize(acc.elevation, [1, 1, 2]);
            testCase.verifyTrue(isdatetime(acc.t_arr));
            testCase.verifyTrue(isfield(acc.meta, 'sat_ecef'));
            testCase.verifySize(acc.meta.sat_ecef, [3, 1, 2]);
        end

        function test_access_protocol_matches_compute_access(testCase)
            req = {'visible', 'elevation', 't_arr', 'meta'};
            root = fileparts(fileparts(mfilename('fullpath')));
            alm = navperf.load_gnss_almanac( ...
                string(fullfile(root, 'data', 'gnss_almanac', 'gps_yuma_sample.yuma')), "GPS");
            grid = struct('lat', 0, 'lon', 0, 'alt', 0, 'weights', 1, 'name', "o");
            t_arr = datetime(2024, 1, 1, 12, 0, (0:2)', 'TimeZone', 'UTC');
            acc = navperf.gnss_visibility(alm(1:3), grid, t_arr, struct());
            for k = 1:numel(req)
                testCase.verifyTrue(isfield(acc, req{k}), req{k});
            end
            meta = acc.meta;
            testCase.verifyTrue(isfield(meta, 'min_elevation_deg'));
            testCase.verifyTrue(isfield(meta, 'precision'));
        end
    end
end
