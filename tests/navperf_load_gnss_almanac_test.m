classdef navperf_load_gnss_almanac_test < matlab.unittest.TestCase
    %NAVPERF_LOAD_GNSS_ALMANAC_TEST  YUMA loader regressions.

    methods (Test)
        function test_file_missing_errors(testCase)
            testCase.verifyError( ...
                @() navperf.load_gnss_almanac("_no_such_almanac_.yuma", "GPS"), ...
                'TWRNFC:navperf:FileNotFound');
        end

        function test_valid_yuma_fields_and_count(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            f = fullfile(root, 'data', 'gnss_almanac', 'gps_yuma_sample.yuma');
            alm = navperf.load_gnss_almanac(string(f), "GPS");
            testCase.verifyGreaterThanOrEqual(numel(alm), 24);
            req = {'prn', 'health', 'e', 'i', 'OmegaDot', 'sqrtA', 'Omega0', 'omega', 'M0', 'toa'};
            for k = 1:numel(req)
                testCase.verifyTrue(isfield(alm, req{k}), req{k});
            end
            testCase.verifyTrue(all(isfinite([alm.sqrtA]) & [alm.sqrtA] > 0));
            testCase.verifyTrue(all([alm.e] >= 0 & [alm.e] < 1));
        end

        function test_empty_file_returns_empty(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            f = fullfile(root, 'data', 'gnss_almanac', 'empty.yuma');
            alm = navperf.load_gnss_almanac(string(f), "GPS");
            testCase.verifyEmpty(alm);
        end

        function test_minimal_bds_rinex_nav_maps_to_almanac_fields(testCase)
            f = fullfile(tempdir, "minimal_bds_nav.rnx");
            txt = [
                "     3.05           NAVIGATION DATA     M                   RINEX VERSION / TYPE"
                "                                                            END OF HEADER"
                "C19 2026 04 26 00 00 00  0.000000000000E+00 0.000000000000E+00 0.000000000000E+00"
                "     0.000000000000E+00 0.000000000000E+00 0.000000000000E+00 1.000000000000E+00"
                "     0.000000000000E+00 1.000000000000E-03 0.000000000000E+00 5.282000000000E+03"
                "     0.000000000000E+00 0.000000000000E+00 1.000000000000E+00 0.000000000000E+00"
                "     9.599310885969E-01 0.000000000000E+00 2.000000000000E+00-1.000000000000E-09"
                "     0.000000000000E+00 0.000000000000E+00 1.060000000000E+03 0.000000000000E+00"
                "     0.000000000000E+00 0.000000000000E+00 0.000000000000E+00 0.000000000000E+00"
                "     0.000000000000E+00 0.000000000000E+00 0.000000000000E+00 0.000000000000E+00"
                ];
            fid = fopen(f, 'w');
            c = onCleanup(@() fclose(fid));
            fprintf(fid, '%s\n', txt);
            clear c
            alm = navperf.load_gnss_almanac(string(f), "BDS");
            testCase.verifyNumElements(alm, 1);
            testCase.verifyEqual(alm.prn, 19);
            testCase.verifyEqual(alm.sys, "BDS");
            testCase.verifyEqual(alm.health, "RINEX");
            testCase.verifyGreaterThan(alm.sqrtA, 5000);
            testCase.verifyTrue(isfinite(alm.epoch_utc));
        end
    end
end
