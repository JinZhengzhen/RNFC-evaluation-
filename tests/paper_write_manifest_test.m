classdef paper_write_manifest_test < matlab.unittest.TestCase

    properties
        ProjRoot
        RunId
        RunRoot
    end

    methods (TestMethodSetup)
        function setup(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            testCase.RunId = "unittest_manifest_" + string(datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMddHHmmss'));
            testCase.RunRoot = fullfile(testCase.ProjRoot, 'data', 'paper_results', char(testCase.RunId));
            addpath(fullfile(testCase.ProjRoot, 'scripts_paper', 'paper_utils'));
        end
    end

    methods (TestMethodTeardown)
        function teardown(testCase)
            if isfolder(testCase.RunRoot)
                rmdir(testCase.RunRoot, 's');
            end
            rmpath(fullfile(testCase.ProjRoot, 'scripts_paper', 'paper_utils'));
        end
    end

    methods (Test)
        function test_writes_valid_json(testCase)
            m = struct( ...
                'run_id', char(testCase.RunId), ...
                'result_level', 'smoke', ...
                'data_asset_id', 'gnss_brdm_2025_125_01d_single_day', ...
                'evaluator_version', 'navperf_dop_v1_lsq_20250517', ...
                'clock_model', struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true), ...
                'metrics', struct('pdop', 1.5), ...
                'constellation_type', 'test', ...
                'notes', 'unit test');
            p = write_result_manifest(m, testCase.ProjRoot);
            testCase.verifyTrue(isfile(p));
            out = jsondecode(fileread(p));
            testCase.verifyEqual(out.result_level, 'smoke');
            testCase.verifyEqual(out.official, false);
        end

        function test_engineering_on_single_day_asset_errors(testCase)
            m = struct( ...
                'run_id', char(testCase.RunId), ...
                'result_level', 'engineering', ...
                'data_asset_id', 'gnss_brdm_2025_125_01d_single_day', ...
                'evaluator_version', 'navperf_dop_v1_lsq_20250517', ...
                'clock_model', struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true));
            testCase.verifyError(@() write_result_manifest(m, testCase.ProjRoot), ...
                'TWRNFC:paper:EngineeringNotAuthorized');
            setenv('PAPER_ALLOW_ENGINEERING', '1');
            testCase.verifyError(@() write_result_manifest(m, testCase.ProjRoot), ...
                'TWRNFC:paper:SingleDayAssetCeiling');
            setenv('PAPER_ALLOW_ENGINEERING', '');
        end
    end
end
