classdef paper_s07a_scale_test < matlab.unittest.TestCase
    %PAPER_S07A_SCALE_TEST  Phase 7a S07a quick: Ns=24/48 scale verification JSON.

    properties
        ProjRoot
        RunRoot
        Summary
    end

    methods (TestMethodSetup)
        function setup(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            runId = sprintf('unittest_s07a_%s', datestr(datetime('now', 'TimeZone', 'UTC'), 'yyyymmddHHMMSS'));
            setenv('PAPER_S07A_QUICK', '1');
            setenv('PAPER_RUN_ID', runId);
            cd(fullfile(testCase.ProjRoot, 'scripts_paper'));
            S07a_paper_scale_verification();
            testCase.RunRoot = fullfile(testCase.ProjRoot, 'data', 'paper_results', runId);
            testCase.Summary = jsondecode(fileread(fullfile(testCase.RunRoot, 'scale_summary.json')));
        end
    end

    methods (TestMethodTeardown)
        function teardown(testCase)
            setenv('PAPER_S07A_QUICK', '');
            setenv('PAPER_RUN_ID', '');
            cd(fullfile(testCase.ProjRoot, 'tests'));
        end
    end

    methods (Test)

        function test_json_outputs_exist(testCase)
            for f = ["scale_summary.json", "scale_comparison.json", ...
                    "conditional_gain_by_scale.json", "fairness_check.json", ...
                    "result_manifest.json"]
                testCase.verifyTrue(isfile(fullfile(testCase.RunRoot, f)), f + " missing");
            end
            jsondecode(fileread(fullfile(testCase.RunRoot, 'scale_comparison.json')));
            jsondecode(fileread(fullfile(testCase.RunRoot, 'conditional_gain_by_scale.json')));
        end

        function test_ns24_matches_s06_reference(testCase)
            testCase.assumeFalse(testCase.Summary.parameters.quick_mode, ...
                'S06 parity check requires S07a full mode');
            refPath = fullfile(testCase.ProjRoot, 'data', 'paper_results', ...
                '20260517T_phase65f_s06_full', 'campaign_summary.json');
            testCase.assumeTrue(isfile(refPath), 'S06 archive 20260517T_phase65f_s06_full missing');

            s06 = jsondecode(fileread(refPath));
            s07 = testCase.Summary;
            w06 = local_findCand(s06.candidates, 'W1');
            r06 = local_findCand(s06.candidates, 'R1');
            w07 = local_findCand(s07.candidates, 'W1');
            r07 = local_findCand(s07.candidates, 'R1');

            testCase.verifyEqual(w07.global.pdop_mean, w06.global.pdop_mean, 'AbsTol', 0.01);
            testCase.verifyEqual(r07.global.pdop_mean, r06.global.pdop_mean, 'AbsTol', 0.01);
        end

        function test_ns48_improvement_positive(testCase)
            ix48 = [testCase.Summary.candidates.Ns] == 48;
            c48 = testCase.Summary.candidates(ix48);
            testCase.verifyGreaterThan(numel(c48), 0);
            for k = 1:numel(c48)
                testCase.verifyGreaterThan(c48(k).global.improvement_pct, 0, ...
                    sprintf('%s improvement', c48(k).id));
            end
        end

        function test_ns48_pct_ge1_gt_ns24(testCase)
            testCase.assumeFalse(testCase.Summary.parameters.quick_mode, ...
                'pct_ge1 scale comparison needs full grid');
            cmp = jsondecode(fileread(fullfile(testCase.RunRoot, 'scale_comparison.json')));
            w24 = cmp.best_per_scale.Ns_24.walker.pct_ge1;
            w48 = cmp.best_per_scale.Ns_48.walker.pct_ge1;
            testCase.verifyGreaterThan(w48, w24);
        end

        function test_fairness_all_pass(testCase)
            f = jsondecode(fileread(fullfile(testCase.RunRoot, 'fairness_check.json')));
            testCase.verifyTrue(f.all_pass);
            testCase.verifyGreaterThanOrEqual(f.n_pairs, 1);
        end

        function test_conditional_gain_vis0_near_zero(testCase)
            for k = 1:numel(testCase.Summary.candidates)
                v0 = testCase.Summary.candidates(k).conditional_gain.vis_0;
                testCase.verifyLessThan(abs(v0), 0.05, ...
                    sprintf('%s vis_0', testCase.Summary.candidates(k).id));
            end
        end

        function test_manifest_pilot_diagnostic(testCase)
            m = jsondecode(fileread(fullfile(testCase.RunRoot, 'result_manifest.json')));
            testCase.verifyEqual(string(m.result_level), "pilot_diagnostic");
            testCase.verifyFalse(m.official);
        end
    end
end

function c = local_findCand(cands, id)
ix = strcmp({cands.id}, id);
if ~any(ix)
    error('Candidate %s not found.', id);
end
c = cands(find(ix, 1));
end
