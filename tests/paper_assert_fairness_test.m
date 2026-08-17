classdef paper_assert_fairness_test < matlab.unittest.TestCase

    properties
        ProjRoot
    end

    methods (TestMethodSetup)
        function setup(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            addpath(fullfile(testCase.ProjRoot, 'scripts_paper', 'paper_utils'));
        end
    end

    methods (TestMethodTeardown)
        function teardown(testCase)
            rmpath(fullfile(testCase.ProjRoot, 'scripts_paper', 'paper_utils'));
        end
    end

    methods (Test)
        function test_matching_configs_pass(testCase)
            cfg = local_baseConfig();
            f = assert_fairness(cfg, cfg);
            testCase.verifyTrue(f.all_pass);
        end

        function test_mismatched_data_asset_id_errors(testCase)
            a = local_baseConfig();
            b = local_baseConfig();
            b.data_asset_id = 'other_asset';
            testCase.verifyError(@() assert_fairness(a, b), 'assert_fairness:FAILED');
        end

        function test_mismatched_clock_model_errors(testCase)
            a = local_baseConfig();
            b = local_baseConfig();
            b.clock_model.clock_per_system = false;
            testCase.verifyError(@() assert_fairness(a, b), 'assert_fairness:FAILED');
        end

        function test_grid_lat_vector_form_pass(testCase)
            t0 = datetime(2025, 5, 5, 0, 0, 0, 'TimeZone', 'UTC');
            t = t0 + hours((0:2)');
            cfg = struct( ...
                'data_asset_id', 'gnss_brdm_2025_125_01d_single_day', ...
                'evaluator_version', 'navperf_dop_v1_lsq_20250517', ...
                'clock_model', 'per_system_clock_bias', ...
                'grid_lat', deg2rad([25; 35]), ...
                'grid_lon', deg2rad([100; 110]), ...
                'grid_alt', [0; 0], ...
                't_arr', t);
            f = assert_fairness(cfg, cfg);
            testCase.verifyTrue(f.all_pass);
        end

        function test_grid_lat_vector_mismatch_errors(testCase)
            a = struct( ...
                'data_asset_id', 'a', 'evaluator_version', 'v', ...
                'clock_model', 'c', 'grid_lat', 1, 'grid_lon', 2, 'grid_alt', 0, ...
                't_arr', datetime(2025, 1, 1, 'TimeZone', 'UTC'));
            b = a;
            b.grid_lon = 3;
            testCase.verifyError(@() assert_fairness(a, b), 'assert_fairness:FAILED');
        end
    end
end

function cfg = local_baseConfig()
t = datetime(2025, 5, 5, 0, 0, 0, 'TimeZone', 'UTC');
cfg = struct( ...
    'data_asset_id', 'gnss_brdm_2025_125_01d_single_day', ...
    'evaluator_version', 'navperf_dop_v1_lsq_20250517', ...
    'evaluator', @navperf.dop_timeseries, ...
    'clock_model', struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true), ...
    'grid', struct('lat', deg2rad(22), 'lon', deg2rad(114), 'alt', 0), ...
    't_arr', t);
end
