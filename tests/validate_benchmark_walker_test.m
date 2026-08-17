classdef validate_benchmark_walker_test < matlab.unittest.TestCase
    %VALIDATE_BENCHMARK_WALKER_TEST  MRT/ART RNFC vs Walker (§IV-B).

    methods (Test)
        function test_anchor_latency_band(testCase)
            opts = struct( ...
                'N_Omega_candidates', [8, 45, 89], ...
                't_span_days', 0.5, ...
                'dt_min', 10, ...
                'grid_dlat', 8, ...
                'grid_dlon', 8, ...
                'alpha_deg', 60);
            [result, tableOut] = validate.benchmark_walker(20, 89, 6, 80, 'lat_band:0_50', opts);
            testCase.verifyTrue(isfinite(result.best_RNFC_MRT));
            testCase.verifyLessThan(result.best_RNFC_MRT, 24);
            testCase.verifyGreaterThanOrEqual(result.superiority_count, 0);
            testCase.verifyGreaterThan(height(tableOut), 0);
        end
    end

end
