classdef paper_result_level_policy_test < matlab.unittest.TestCase
    %PAPER_RESULT_LEVEL_POLICY_TEST  Forbidden result levels must error in S01.

    properties
        ProjRoot
    end

    methods (TestMethodSetup)
        function setup(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
        end
    end

    methods (Test)
        function test_official_level_rejected(testCase)
            c = onCleanup(@() local_cleanupEnv());
            testCase.verifyError(@() local_runS01('official'), ...
                'TWRNFC:paper:InvalidResultLevel');
        end

        function test_official_publication_grade_rejected(testCase)
            c = onCleanup(@() local_cleanupEnv());
            testCase.verifyError(@() local_runS01('official_publication_grade'), ...
                'TWRNFC:paper:InvalidResultLevel');
        end

        function test_engineering_rejected(testCase)
            c = onCleanup(@() local_cleanupEnv());
            testCase.verifyError(@() local_runS01('engineering'), ...
                'TWRNFC:paper:InvalidResultLevel');
        end

        function test_dry_run_allowed(testCase)
            runId = "unittest_allow_" + string(datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMddHHmmss'));
            runRoot = fullfile(testCase.ProjRoot, 'data', 'paper_results', char(runId));
            c = onCleanup(@() local_cleanup(runRoot));
            local_runS01('dry_run', runId);
            testCase.verifyTrue(isfile(fullfile(runRoot, 'result_manifest.json')));
        end
    end
end

function local_runS01(level, runId)
if nargin < 2
    runId = "unittest_reject_" + string(datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMddHHmmss'));
end
root = fileparts(fileparts(mfilename('fullpath')));
setenv('PAPER_RESULT_LEVEL', char(level));
setenv('PAPER_RUN_ID', char(runId));
setenv('PAPER_SHORT_TAG', 'policy_test');
oldDir = pwd;
c = onCleanup(@() cd(oldDir));
cd(fullfile(root, 'scripts_paper'));
S01_paper_dry_run();
end

function local_cleanup(runRoot)
if isfolder(runRoot)
    rmdir(runRoot, 's');
end
local_cleanupEnv();
end

function local_cleanupEnv()
setenv('PAPER_RESULT_LEVEL', '');
setenv('PAPER_RUN_ID', '');
setenv('PAPER_SHORT_TAG', '');
setenv('PAPER_DATA_ASSET_ID', '');
end
