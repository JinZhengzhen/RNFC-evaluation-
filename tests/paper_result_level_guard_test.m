classdef paper_result_level_guard_test < matlab.unittest.TestCase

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
            setenv('PAPER_ALLOW_ENGINEERING', '');
            rmpath(fullfile(testCase.ProjRoot, 'scripts_paper', 'paper_utils'));
        end
    end

    methods (Test)
        function test_design_only_passes(testCase)
            local_try_manifest('design_only', 'design_only_no_brdm', testCase);
        end

        function test_geometry_only_passes(testCase)
            local_try_manifest('geometry_only', 'geometry_only_no_brdm', testCase);
        end

        function test_engineering_prep_passes(testCase)
            local_try_manifest('engineering_prep', 'gnss_brdm_readiness_02d', testCase);
        end

        function test_official_publication_grade_fails(testCase)
            testCase.verifyError(@() local_try_manifest('official_publication_grade', ...
                'design_only_no_brdm', testCase), 'TWRNFC:paper:ForbiddenResultLevel');
        end
    end
end

function local_try_manifest(level, assetId, testCase)
runId = "unittest_rl_" + string(datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMddHHmmss'));
m = struct( ...
    'run_id', char(runId), ...
    'result_level', level, ...
    'data_asset_id', assetId, ...
    'evaluator_version', char(navperf.dop_evaluator_version()), ...
    'clock_model', struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true));
write_result_manifest(m, testCase.ProjRoot);
rr = fullfile(testCase.ProjRoot, 'data', 'paper_results', char(runId));
if isfolder(rr)
    rmdir(rr, 's');
end
end
