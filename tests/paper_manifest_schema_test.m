classdef paper_manifest_schema_test < matlab.unittest.TestCase
    %PAPER_MANIFEST_SCHEMA_TEST  S01 dry-run manifest has required fields.

    properties
        ProjRoot
        RunId
        RunRoot
    end

    methods (TestMethodSetup)
        function setup(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            testCase.RunId = "unittest_" + string(datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMddHHmmss'));
            setenv('PAPER_RUN_ID', char(testCase.RunId));
            setenv('PAPER_RESULT_LEVEL', 'dry_run');
            setenv('PAPER_SHORT_TAG', 'unittest');
            testCase.RunRoot = fullfile(testCase.ProjRoot, 'data', 'paper_results', char(testCase.RunId));
        end
    end

    methods (TestMethodTeardown)
        function teardown(testCase)
            if isfolder(testCase.RunRoot)
                rmdir(testCase.RunRoot, 's');
            end
            setenv('PAPER_RUN_ID', '');
            setenv('PAPER_RESULT_LEVEL', '');
            setenv('PAPER_SHORT_TAG', '');
        end
    end

    methods (Test)
        function test_s01_writes_required_manifest_fields(testCase)
            oldDir = pwd;
            c = onCleanup(@() cd(oldDir));
            cd(fullfile(testCase.ProjRoot, 'scripts_paper'));
            S01_paper_dry_run();

            mp = fullfile(testCase.RunRoot, 'result_manifest.json');
            testCase.assertTrue(isfile(mp), 'result_manifest.json missing');
            m = jsondecode(fileread(mp));

            req = ["run_id", "result_level", "official", "publication_grade", "clock_model", ...
                "data_asset_id", "evaluator_version", "pipeline_entry", ...
                "forbidden_inputs_used", "legacy_inputs_used", "authorization_status"];
            for k = 1:numel(req)
                testCase.assertTrue(isfield(m, req(k)), "Missing field: " + req(k));
            end

            testCase.verifyEqual(m.official, false);
            testCase.verifyEqual(m.publication_grade, false);
            testCase.verifyEqual(m.authorization_status, 'Round07B_NOT_AUTHORIZED');
            testCase.verifyEqual(m.pipeline_entry, 'scripts_paper/S01_paper_dry_run.m');
            testCase.verifyEqual(numel(m.forbidden_inputs_used), 0);
            testCase.verifyEqual(numel(m.legacy_inputs_used), 0);
            testCase.verifyTrue(isfield(m.clock_model, 'clock_model_id'));
        end
    end
end
