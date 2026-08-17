classdef paper_s04_leo_signal_test < matlab.unittest.TestCase
    %PAPER_S04_LEO_SIGNAL_TEST  Phase 4 S04 quick: visibility + optional DOP.

    properties
        ProjRoot
        RunRoot
        QuickMode
    end

    methods (TestMethodSetup)
        function setup(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            testCase.QuickMode = true;
            runId = sprintf('unittest_s04_%s', datestr(datetime('now', 'TimeZone', 'UTC'), 'yyyymmddHHMMSS'));
            setenv('PAPER_S04_QUICK', '1');
            setenv('PAPER_S04_FORCE_DOP', '1');
            setenv('PAPER_RUN_ID', runId);
            cd(fullfile(testCase.ProjRoot, 'scripts_paper'));
            S04_paper_leo_signal();
            testCase.RunRoot = fullfile(testCase.ProjRoot, 'data', 'paper_results', runId);
        end
    end

    methods (TestMethodTeardown)
        function teardown(testCase)
            setenv('PAPER_S04_QUICK', '');
            setenv('PAPER_S04_FORCE_DOP', '');
            setenv('PAPER_RUN_ID', '');
            cd(fullfile(testCase.ProjRoot, 'tests'));
        end
    end

    methods (Test)
        function test_visibility_diagnostic_leo_altitude(testCase)
            path = fullfile(testCase.RunRoot, 'visibility_diagnostic.json');
            testCase.verifyTrue(isfile(path));
            v = jsondecode(fileread(path));
            testCase.verifyLessThan(v.h_km, 2000);
            testCase.verifyGreaterThanOrEqual(v.h_km, 400);
            testCase.verifyLessThan(v.a_km, 10000);
            if testCase.QuickMode
                testCase.verifyGreaterThanOrEqual(v.Ns, 12);
            else
                testCase.verifyGreaterThanOrEqual(v.Ns, 24);
            end
            testCase.verifyGreaterThan(v.pct_at_least_1_leo_visible, 0);
        end

        function test_comparison_when_dop_ran(testCase)
            path = fullfile(testCase.RunRoot, 'comparison_summary.json');
            cmp = jsondecode(fileread(path));
            testCase.verifyTrue(isfield(cmp, 'visibility_gate_pass'));
            if isfield(cmp, 'hybrid_dop_ran') && cmp.hybrid_dop_ran
                testCase.verifyTrue(isfield(cmp, 'bds_only_pdop'));
                testCase.verifyTrue(isfield(cmp, 'walker24_hybrid_pdop'));
                testCase.verifyTrue(isfield(cmp, 'rnfc24_hybrid_pdop'));
                tol = 1e-3;
                testCase.verifyLessThanOrEqual(cmp.walker24_hybrid_pdop.mean, cmp.bds_only_pdop.mean + tol);
                testCase.verifyLessThanOrEqual(cmp.rnfc24_hybrid_pdop.mean, cmp.bds_only_pdop.mean + tol);
            end
        end

        function test_fairness_and_manifest(testCase)
            m = jsondecode(fileread(fullfile(testCase.RunRoot, 'result_manifest.json')));
            testCase.verifyEqual(string(m.result_level), "pilot_diagnostic");
            testCase.verifyFalse(m.official);
            if isfile(fullfile(testCase.RunRoot, 'fairness_check.json'))
                f = jsondecode(fileread(fullfile(testCase.RunRoot, 'fairness_check.json')));
                if isfield(f, 'all_pass')
                    testCase.verifyTrue(f.all_pass);
                end
            end
        end
    end
end
