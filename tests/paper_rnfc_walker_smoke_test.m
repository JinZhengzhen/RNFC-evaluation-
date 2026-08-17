classdef paper_rnfc_walker_smoke_test < matlab.unittest.TestCase
    %PAPER_RNFC_WALKER_SMOKE_TEST  Phase 2 S03 outputs (quick mode).

    properties
        ProjRoot
        RunRoot
    end

    methods (TestMethodSetup)
        function setup(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            runId = sprintf('unittest_s03_%s', datestr(datetime('now', 'TimeZone', 'UTC'), 'yyyymmddHHMMSS'));
            setenv('PAPER_S03_QUICK', '1');
            setenv('PAPER_RUN_ID', runId);
            paperDir = fullfile(testCase.ProjRoot, 'scripts_paper');
            cd(paperDir);
            S03_paper_rnfc_walker_smoke();
            testCase.RunRoot = fullfile(testCase.ProjRoot, 'data', 'paper_results', runId);
        end
    end

    methods (TestMethodTeardown)
        function teardown(testCase)
            setenv('PAPER_S03_QUICK', '');
            setenv('PAPER_RUN_ID', '');
            cd(fullfile(testCase.ProjRoot, 'tests'));
        end
    end

    methods (Test)
        function test_comparison_summary_exists_and_parses(testCase)
            path = fullfile(testCase.RunRoot, 'comparison_summary.json');
            testCase.verifyTrue(isfile(path));
            cmp = jsondecode(fileread(path));
            testCase.verifyEqual(cmp.Ns_walker, cmp.Ns_rnfc);
            testCase.verifyTrue(isfield(cmp, 'walker_pdop'));
            testCase.verifyTrue(isfield(cmp, 'rnfc_pdop'));
            testCase.verifyTrue(isfield(cmp, 'bds_only_pdop'));
        end

        function test_fairness_check_all_pass(testCase)
            path = fullfile(testCase.RunRoot, 'fairness_check.json');
            testCase.verifyTrue(isfile(path));
            f = jsondecode(fileread(path));
            testCase.verifyTrue(isfield(f, 'all_pass'));
            testCase.verifyTrue(f.all_pass);
        end

        function test_manifest_pilot_diagnostic(testCase)
            path = fullfile(testCase.RunRoot, 'result_manifest.json');
            testCase.verifyTrue(isfile(path));
            m = jsondecode(fileread(path));
            testCase.verifyEqual(string(m.result_level), "pilot_diagnostic");
            testCase.verifyFalse(m.official);
            testCase.verifyFalse(m.publication_grade);
        end
    end
end
