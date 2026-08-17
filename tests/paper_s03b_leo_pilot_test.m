classdef paper_s03b_leo_pilot_test < matlab.unittest.TestCase
    %PAPER_S03B_LEO_PILOT_TEST  Phase 3 S03b LEO RGT outputs (quick mode).

    properties
        ProjRoot
        RunRoot
    end

    methods (TestMethodSetup)
        function setup(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            runId = sprintf('unittest_s03b_%s', datestr(datetime('now', 'TimeZone', 'UTC'), 'yyyymmddHHMMSS'));
            setenv('PAPER_S03B_QUICK', '1');
            setenv('PAPER_RUN_ID', runId);
            cd(fullfile(testCase.ProjRoot, 'scripts_paper'));
            S03b_paper_leo_multi_candidate();
            testCase.RunRoot = fullfile(testCase.ProjRoot, 'data', 'paper_results', runId);
        end
    end

    methods (TestMethodTeardown)
        function teardown(testCase)
            setenv('PAPER_S03B_QUICK', '');
            setenv('PAPER_RUN_ID', '');
            cd(fullfile(testCase.ProjRoot, 'tests'));
        end
    end

    methods (Test)
        function test_rgt_altitude_is_LEO(testCase)
            path = fullfile(testCase.RunRoot, 'rgt_altitude_check.json');
            testCase.verifyTrue(isfile(path));
            rgt = jsondecode(fileread(path));
            testCase.verifyTrue(rgt.is_LEO);
            testCase.verifyGreaterThanOrEqual(rgt.h_km, 400);
            testCase.verifyLessThanOrEqual(rgt.h_km, 2000);
            testCase.verifyLessThan(rgt.a_km, 10000);
        end

        function test_comparison_summary_leo_not_geo(testCase)
            path = fullfile(testCase.RunRoot, 'comparison_summary.json');
            cmp = jsondecode(fileread(path));
            testCase.verifyTrue(isfield(cmp, 'phase2_geo_reference'));
            testCase.verifyTrue(isfield(cmp, 'phase3_leo_rgt'));
            testCase.verifyLessThan(cmp.phase3_leo_rgt.a_km, 10000);
            testCase.verifyGreaterThanOrEqual(cmp.phase3_leo_rgt.h_km, 400);
            testCase.verifyLessThanOrEqual(cmp.phase3_leo_rgt.h_km, 2000);
            testCase.verifyTrue(isfield(cmp, 'walker_candidates'));
            testCase.verifyTrue(isfield(cmp, 'rnfc_candidates'));
        end

        function test_fairness_and_manifest(testCase)
            fpath = fullfile(testCase.RunRoot, 'fairness_check.json');
            f = jsondecode(fileread(fpath));
            testCase.verifyTrue(f.all_pass);
            m = jsondecode(fileread(fullfile(testCase.RunRoot, 'result_manifest.json')));
            testCase.verifyEqual(string(m.result_level), "pilot_diagnostic");
            testCase.verifyFalse(m.official);
        end
    end
end
