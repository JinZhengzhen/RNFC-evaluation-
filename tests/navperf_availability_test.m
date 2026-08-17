classdef navperf_availability_test < matlab.unittest.TestCase
    %NAVPERF_AVAILABILITY_TEST  PDOP threshold availability.

    methods (Test)
        function test_all_below_threshold_full_mask(testCase)
            Ngrid = 5;
            Nt = 12;
            dopTab = struct();
            dopTab.PDOP = 2 * ones(Ngrid, Nt);
            mask = true(Nt, 1);
            a = navperf.availability(dopTab, 4.0, mask);
            testCase.verifySize(a, [Ngrid, 1]);
            testCase.verifyEqual(a, ones(Ngrid, 1));
        end

        function test_shape_matches_PDOP_rows(testCase)
            dopTab = struct('PDOP', rand(7, 20));
            mask = true(20, 1);
            a = navperf.availability(dopTab, 10, mask);
            testCase.verifySize(a, [7, 1]);
        end
    end
end
