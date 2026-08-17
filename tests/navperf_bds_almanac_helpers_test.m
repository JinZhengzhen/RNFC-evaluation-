classdef navperf_bds_almanac_helpers_test < matlab.unittest.TestCase
    %NAVPERF_BDS_ALMANAC_HELPERS_TEST  BDS-3 health and orbit sanity helpers.

    methods (Test)
        function test_orbit_classification_thresholds(testCase)
            alm = repmat(blank(), 4, 1);
            alm(1).sqrtA = sqrt(42164e3); alm(1).i = deg2rad(0.5);
            alm(2).sqrtA = sqrt(42164e3); alm(2).i = deg2rad(55);
            alm(3).sqrtA = sqrt(27900e3); alm(3).i = deg2rad(55);
            alm(4).sqrtA = sqrt(10000e3); alm(4).i = deg2rad(10);
            got = navperf.classify_bds_orbits(alm);
            testCase.verifyEqual(got, ["GEO"; "IGSO"; "MEO"; "UNKNOWN"]);
        end

        function test_health_filter_keeps_zero_and_rinex(testCase)
            alm = repmat(blank(), 5, 1);
            alm(1).health = "";
            alm(2).health = "000";
            alm(3).health = "RINEX";
            alm(4).health = "1";
            alm(5).health = "unhealthy";
            [out, keep] = navperf.filter_healthy_almanac(alm);
            testCase.verifyEqual(keep, [true; true; true; false; false]);
            testCase.verifyNumElements(out, 3);
        end

        function test_select_unique_records_chooses_nearest_epoch(testCase)
            alm = repmat(blank(), 4, 1);
            prns = [19, 19, 20, 20];
            for k = 1:4
                alm(k).prn = prns(k);
                alm(k).epoch_utc = datetime(2025, 5, 5, k - 1, 0, 0, 'TimeZone', 'UTC');
            end
            [out, audit] = navperf.select_unique_almanac_records(alm, datetime(2025, 5, 5, 1, 20, 0, 'TimeZone', 'UTC'));
            testCase.verifyEqual([out.prn].', [19; 20]);
            testCase.verifyEqual([out(1).epoch_utc; out(2).epoch_utc], ...
                [alm(2).epoch_utc; alm(3).epoch_utc]);
            testCase.verifyEqual(audit.records_for_prn, [2; 2]);
        end

        function test_filter_bds3_prn_keeps_main_range(testCase)
            alm = repmat(blank(), 4, 1);
            prns = [18, 19, 60, 63];
            for k = 1:4
                alm(k).prn = prns(k);
            end
            [out, keep] = navperf.filter_bds3_prn(alm);
            testCase.verifyEqual(keep, [false; true; true; false]);
            testCase.verifyEqual([out.prn].', [19; 60]);
        end
    end
end

function s = blank()
s = struct('sqrtA', NaN, 'i', NaN, 'health', "", 'prn', NaN, ...
    'epoch_utc', NaT('TimeZone', 'UTC'));
end
