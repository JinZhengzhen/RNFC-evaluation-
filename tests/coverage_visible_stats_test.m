classdef coverage_visible_stats_test < matlab.unittest.TestCase
    %COVERAGE_VISIBLE_STATS_TEST  Aggregated visibility counts and availability.

    methods (Test)
        function test_single_sat_all_visible(testCase)
            vis = true(1, 1, 15);
            acc = struct('visible', vis, 't_arr', [], 'meta', struct());
            s = coverage.visible_stats(acc);
            testCase.verifyEqual(s.mean_visible_per_point, 1, 'AbsTol', 0);
            testCase.verifyEqual(s.availability_k1_per_point, 1, 'AbsTol', 0);
            testCase.verifyEqual(s.availability_k4_per_point, 0, 'AbsTol', 0);
            testCase.verifySize(s.timeseries_visible_count, [1, 15]);
        end

        function test_four_sats_all_visible(testCase)
            vis = true(1, 4, 10);
            acc = struct('visible', vis, 'meta', struct());
            s = coverage.visible_stats(acc);
            testCase.verifyEqual(s.mean_visible_per_point, 4, 'AbsTol', 0);
            testCase.verifyEqual(s.availability_k4_per_point, 1, 'AbsTol', 0);
            testCase.verifyEqual(s.min_visible_per_point, 4, 'AbsTol', 0);
            testCase.verifyEqual(s.max_visible_per_point, 4, 'AbsTol', 0);
        end

        function test_shapes_Ngrid_Nsat(testCase)
            vis = rand(7, 3, 12) > 0.5;
            acc = struct('visible', vis, 'meta', struct());
            s = coverage.visible_stats(acc);
            testCase.verifySize(s.mean_visible_per_point, [7, 1]);
            testCase.verifySize(s.timeseries_visible_count, [7, 12]);
            testCase.verifySize(s.availability_k1_per_point, [7, 1]);
        end
    end
end
