classdef paper_s05a_temporal_test < matlab.unittest.TestCase
    %PAPER_S05A_TEMPORAL_TEST  Phase 5a S05a quick: temporal/spatial/visibility JSON.

    properties
        ProjRoot
        RunRoot
    end

    methods (TestMethodSetup)
        function setup(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            runId = sprintf('unittest_s05a_%s', datestr(datetime('now', 'TimeZone', 'UTC'), 'yyyymmddHHMMSS'));
            setenv('PAPER_S05A_QUICK', '1');
            setenv('PAPER_RUN_ID', runId);
            cd(fullfile(testCase.ProjRoot, 'scripts_paper'));
            S05a_paper_temporal_analysis();
            testCase.RunRoot = fullfile(testCase.ProjRoot, 'data', 'paper_results', runId);
        end
    end

    methods (TestMethodTeardown)
        function teardown(testCase)
            setenv('PAPER_S05A_QUICK', '');
            setenv('PAPER_RUN_ID', '');
            cd(fullfile(testCase.ProjRoot, 'tests'));
        end
    end

    methods (Test)
        function test_temporal_json(testCase)
            path = fullfile(testCase.RunRoot, 'temporal_analysis.json');
            testCase.verifyTrue(isfile(path));
            t = jsondecode(fileread(path));
            testCase.verifyTrue(isfield(t, 'full_day'));
            testCase.verifyTrue(isfield(t.full_day, 'walker'));
            testCase.verifyTrue(isfield(t, 'morning_commute_utc8_0700_0900'));
            testCase.verifyTrue(isfield(t, 'evening_commute_utc8_1700_1900'));
            testCase.verifyTrue(isfield(t, 'non_commute'));
            arms = {'full_day', 'morning_commute_utc8_0700_0900', ...
                'evening_commute_utc8_1700_1900', 'non_commute'};
            for k = 1:numel(arms)
                w = t.(arms{k}).walker.mean_gain;
                r = t.(arms{k}).rnfc.mean_gain;
                testCase.verifyLessThan(abs(w), 2.0);
                testCase.verifyLessThan(abs(r), 2.0);
            end
        end

        function test_spatial_json(testCase)
            path = fullfile(testCase.RunRoot, 'spatial_analysis.json');
            testCase.verifyTrue(isfile(path));
            s = jsondecode(fileread(path));
            testCase.verifyTrue(isfield(s, 'per_grid_point'));
            testCase.verifyGreaterThanOrEqual(numel(s.per_grid_point), 1);
            testCase.verifyTrue(isfield(s, 'best_grid_walker'));
            testCase.verifyTrue(isfield(s, 'worst_grid_rnfc'));
        end

        function test_visibility_comparison_ns_equal(testCase)
            path = fullfile(testCase.RunRoot, 'visibility_comparison.json');
            testCase.verifyTrue(isfile(path));
            v = jsondecode(fileread(path));
            testCase.verifyEqual(v.walker_leo.Ns, v.rnfc_leo.Ns);
            testCase.verifyGreaterThanOrEqual(v.walker_leo.vis_mean, 0);
            testCase.verifyGreaterThanOrEqual(v.rnfc_leo.vis_mean, 0);
        end

        function test_manifest_pilot_diagnostic(testCase)
            m = jsondecode(fileread(fullfile(testCase.RunRoot, 'result_manifest.json')));
            testCase.verifyEqual(string(m.result_level), "pilot_diagnostic");
            testCase.verifyFalse(m.official);
        end
    end
end
