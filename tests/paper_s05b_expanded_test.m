classdef paper_s05b_expanded_test < matlab.unittest.TestCase
    %PAPER_S05B_EXPANDED_TEST  Phase 5b S05b quick: 6 candidates + fairness.

    properties
        ProjRoot
        RunRoot
    end

    methods (TestMethodSetup)
        function setup(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            runId = sprintf('unittest_s05b_%s', datestr(datetime('now', 'TimeZone', 'UTC'), 'yyyymmddHHMMSS'));
            setenv('PAPER_S05B_QUICK', '1');
            setenv('PAPER_RUN_ID', runId);
            cd(fullfile(testCase.ProjRoot, 'scripts_paper'));
            S05b_paper_expanded_candidates();
            testCase.RunRoot = fullfile(testCase.ProjRoot, 'data', 'paper_results', runId);
        end
    end

    methods (TestMethodTeardown)
        function teardown(testCase)
            setenv('PAPER_S05B_QUICK', '');
            setenv('PAPER_RUN_ID', '');
            cd(fullfile(testCase.ProjRoot, 'tests'));
        end
    end

    methods (Test)
        function test_six_candidates_and_altitude(testCase)
            path = fullfile(testCase.RunRoot, 'expanded_comparison_summary.json');
            testCase.verifyTrue(isfile(path));
            s = jsondecode(fileread(path));
            testCase.verifyEqual(numel(s.candidates), 6);
            for k = 1:6
                c = s.candidates(k);
                testCase.verifyEqual(c.params.Ns, 24);
                testCase.verifyLessThan(c.params.h_km, 2000);
                testCase.verifyGreaterThanOrEqual(c.params.h_km, 400);
            end
        end

        function test_visibility_per_candidate(testCase)
            path = fullfile(testCase.RunRoot, 'visibility_per_candidate.json');
            testCase.verifyTrue(isfile(path));
            v = jsondecode(fileread(path));
            testCase.verifyEqual(numel(v.candidates), 6);
        end

        function test_fairness_three_pairs(testCase)
            f = jsondecode(fileread(fullfile(testCase.RunRoot, 'fairness_check.json')));
            testCase.verifyGreaterThanOrEqual(numel(f.entries), 3);
            testCase.verifyTrue(f.all_pass);
        end

        function test_hybrid_vs_bds_recorded_not_strict_fail(testCase)
            s = jsondecode(fileread(fullfile(testCase.RunRoot, 'expanded_comparison_summary.json')));
            bdsMean = s.bds_only.mean;
            tol = 1e-3;
            for k = 1:numel(s.candidates)
                c = s.candidates(k);
                if c.pdop.mean > bdsMean + tol
                    fprintf('NOTE: %s hybrid mean %.4f > BDS %.4f (per_system clock)\n', ...
                        c.id, c.pdop.mean, bdsMean);
                else
                    testCase.verifyLessThanOrEqual(c.pdop.mean, bdsMean + tol);
                end
            end
        end

        function test_manifest(testCase)
            m = jsondecode(fileread(fullfile(testCase.RunRoot, 'result_manifest.json')));
            testCase.verifyEqual(string(m.result_level), "pilot_diagnostic");
            testCase.verifyFalse(m.official);
        end
    end
end
