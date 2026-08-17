classdef paper_clock_model_contract_test < matlab.unittest.TestCase

    methods (Test)
        function test_schema_requires_clock_model(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            s = jsondecode(fileread(fullfile(root, 'docs', 'schemas', 'result_manifest.schema.json')));
            req = string(s.required);
            testCase.verifyTrue(any(req == "clock_model"));
        end

        function test_clock_decision_blocks_missing_for_paper_candidate(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            txt = fileread(fullfile(root, 'docs', 'CLOCK_MODEL_DECISION.md'));
            testCase.verifyTrue(contains(txt, 'clock_model'));
            testCase.verifyTrue(contains(txt, 'RNFC'));
            testCase.verifyTrue(contains(txt, 'Walker'));
            testCase.verifyTrue(contains(txt, 'paper_candidate'));
        end

        function test_s01_manifest_includes_clock_model_object(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            runId = "unittest_clk_" + string(datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMddHHmmss'));
            runRoot = fullfile(root, 'data', 'paper_results', char(runId));
            c = onCleanup(@() local_cleanup(runRoot));
            setenv('PAPER_RUN_ID', char(runId));
            setenv('PAPER_RESULT_LEVEL', 'dry_run');
            oldDir = pwd;
            c2 = onCleanup(@() cd(oldDir));
            cd(fullfile(root, 'scripts_paper'));
            S01_paper_dry_run();
            m = jsondecode(fileread(fullfile(runRoot, 'result_manifest.json')));
            testCase.verifyTrue(isfield(m, 'clock_model'));
            testCase.verifyEqual(m.clock_model.clock_model_id, 'per_system_clock_bias');
        end
    end
end

function local_cleanup(runRoot)
if isfolder(runRoot)
    rmdir(runRoot, 's');
end
setenv('PAPER_RUN_ID', '');
setenv('PAPER_RESULT_LEVEL', '');
end
