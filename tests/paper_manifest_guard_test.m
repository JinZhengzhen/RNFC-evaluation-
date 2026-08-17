classdef paper_manifest_guard_test < matlab.unittest.TestCase

    properties
        ProjRoot
        RunId
    end

    methods (TestMethodSetup)
        function setup(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            testCase.RunId = "unittest_manifest_guard_" + string(datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMddHHmmss'));
            addpath(fullfile(testCase.ProjRoot, 'scripts_paper', 'paper_utils'));
        end
    end

    methods (TestMethodTeardown)
        function teardown(testCase)
            rr = fullfile(testCase.ProjRoot, 'data', 'paper_results', char(testCase.RunId));
            if isfolder(rr)
                rmdir(rr, 's');
            end
            setenv('PAPER_ALLOW_ENGINEERING', '');
            rmpath(fullfile(testCase.ProjRoot, 'scripts_paper', 'paper_utils'));
        end
    end

    methods (Test)
        function test_official_true_rejected(testCase)
            m = local_base_manifest(testCase.RunId);
            m.official = true;
            testCase.verifyError(@() write_result_manifest(m, testCase.ProjRoot), ...
                'TWRNFC:paper:OfficialForbidden');
        end

        function test_publication_grade_rejected(testCase)
            m = local_base_manifest(testCase.RunId);
            m.publication_grade = true;
            testCase.verifyError(@() write_result_manifest(m, testCase.ProjRoot), ...
                'TWRNFC:paper:PublicationGradeForbidden');
        end

        function test_paper_candidate_level_rejected(testCase)
            m = local_base_manifest(testCase.RunId);
            m.result_level = 'paper_candidate';
            testCase.verifyError(@() write_result_manifest(m, testCase.ProjRoot), ...
                'TWRNFC:paper:ForbiddenResultLevel');
        end

        function test_geometry_only_allowed(testCase)
            m = local_base_manifest(testCase.RunId);
            m.result_level = 'geometry_only';
            m.data_asset_id = 'geometry_only_no_brdm';
            write_result_manifest(m, testCase.ProjRoot);
            out = jsondecode(fileread(fullfile(testCase.ProjRoot, 'data', 'paper_results', ...
                char(testCase.RunId), 'result_manifest.json')));
            testCase.verifyEqual(out.result_level, 'geometry_only');
            testCase.verifyEqual(out.official, false);
        end

        function test_engineering_requires_env(testCase)
            m = local_base_manifest(testCase.RunId);
            m.result_level = 'engineering';
            m.data_asset_id = 'gnss_brdm_2025_125to131_07d_multiday';
            testCase.verifyError(@() write_result_manifest(m, testCase.ProjRoot), ...
                'TWRNFC:paper:EngineeringNotAuthorized');
        end

        function test_engineering_allowed_with_env(testCase)
            setenv('PAPER_ALLOW_ENGINEERING', '1');
            m = local_base_manifest(testCase.RunId);
            m.result_level = 'engineering';
            m.data_asset_id = 'gnss_brdm_2025_125to131_07d_multiday';
            write_result_manifest(m, testCase.ProjRoot);
            out = jsondecode(fileread(fullfile(testCase.ProjRoot, 'data', 'paper_results', ...
                char(testCase.RunId), 'result_manifest.json')));
            testCase.verifyEqual(out.result_level, 'engineering');
        end
    end
end

function m = local_base_manifest(runId)
m = struct( ...
    'run_id', char(runId), ...
    'result_level', 'smoke', ...
    'data_asset_id', 'design_only_no_brdm', ...
    'evaluator_version', char(navperf.dop_evaluator_version()), ...
    'clock_model', struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true), ...
    'pipeline_entry', 'tests/paper_manifest_guard_test.m');
end
