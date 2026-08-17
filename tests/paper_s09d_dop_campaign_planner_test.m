classdef paper_s09d_dop_campaign_planner_test < matlab.unittest.TestCase

    properties
        ProjRoot
        RunRoot
        RunId
    end

    methods (TestClassSetup)
        function setupClass(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            testCase.RunId = sprintf('unittest_s09d_%s', ...
                datestr(datetime('now', 'TimeZone', 'UTC'), 'yyyymmddHHMMSS'));
            setenv('S09A2_RUN_ID', 'v29_s09a2_geometry_prescreen_20260520T042513Z');
            setenv('PAPER_RUN_ID', testCase.RunId);
            setenv('S09D_MAX_JOBS', '16');
            setenv('S09D_PRESERVE_MATLAB_PATH', '1');
            cd(fullfile(testCase.ProjRoot, 'scripts_paper'));
            S09D_dop_campaign_planner();
            setenv('S09D_PRESERVE_MATLAB_PATH', '');
            testCase.RunRoot = fullfile(testCase.ProjRoot, 'data', 'paper_results', testCase.RunId);
        end
    end

    methods (TestClassTeardown)
        function teardownClass(testCase)
            setenv('S09A2_RUN_ID', '');
            setenv('PAPER_RUN_ID', '');
            setenv('S09D_MAX_JOBS', '');
            cd(fullfile(testCase.ProjRoot, 'tests'));
        end
    end

    methods (Test)
        function test_script_exists(testCase)
            testCase.verifyTrue(isfile(fullfile(testCase.ProjRoot, 'scripts_paper', 'S09D_dop_campaign_planner.m')));
        end

        function test_plan_outputs(testCase)
            files = {'dop_campaign_jobs.csv', 'dop_campaign_plan_summary.json', ...
                'dop_campaign_plan_report.md', 'result_manifest.json', 's09d_terminal.log'};
            for k = 1:numel(files)
                testCase.verifyTrue(isfile(fullfile(testCase.RunRoot, files{k})), files{k});
            end
        end

        function test_manifest_policy(testCase)
            m = jsondecode(fileread(fullfile(testCase.RunRoot, 'result_manifest.json')));
            testCase.verifyEqual(m.result_level, 'pilot_diagnostic');
            testCase.verifyEqual(m.official, false);
            testCase.verifyEqual(m.publication_grade, false);
            testCase.verifyEqual(m.dop_computed, false);
            testCase.verifyEqual(m.pdop_computed, false);
        end

        function test_jobs_no_improvement_column(testCase)
            T = local_read_csv(fullfile(testCase.RunRoot, 'dop_campaign_jobs.csv'));
            testCase.verifyFalse(ismember('improvement_mean', T.Properties.VariableNames));
            testCase.verifyFalse(ismember('pdop_mean', T.Properties.VariableNames));
            ex = T.execute_dop;
            if islogical(ex)
                testCase.verifyTrue(all(~ex));
            else
                testCase.verifyTrue(all(ex == 0));
            end
        end

        function test_source_script_no_dop_calls(testCase)
            txt = fileread(fullfile(testCase.ProjRoot, 'scripts_paper', 'S09D_dop_campaign_planner.m'));
            testCase.verifyFalse(contains(txt, 'compute_DOP'));
            testCase.verifyFalse(contains(txt, 'dop_timeseries'));
        end
    end
end

function T = local_read_csv(path)
opts = detectImportOptions(path, 'Delimiter', ',', 'VariableNamingRule', 'preserve');
T = readtable(path, opts);
end
