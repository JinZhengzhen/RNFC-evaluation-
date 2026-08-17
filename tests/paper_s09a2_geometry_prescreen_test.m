classdef paper_s09a2_geometry_prescreen_test < matlab.unittest.TestCase

    properties
        ProjRoot
        RunRoot
        RunId
    end

    methods (TestClassSetup)
        function setupClass(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            testCase.RunId = sprintf('unittest_s09a2_%s', ...
                datestr(datetime('now', 'TimeZone', 'UTC'), 'yyyymmddHHMMSS'));
            setenv('PHASE9C0_RUN_ID', 'v29_s09c0_materialization_20260519T154909Z');
            setenv('PAPER_RUN_ID', testCase.RunId);
            setenv('S09A2_SMOKE', '1');
            setenv('S09A2_MAX_JOBS', '8');
            setenv('S09A2_PRESERVE_MATLAB_PATH', '1');
            cd(fullfile(testCase.ProjRoot, 'scripts_paper'));
            S09A2_geometry_prescreen();
            setenv('S09A2_SMOKE', '');
            setenv('S09A2_MAX_JOBS', '');
            setenv('S09A2_PRESERVE_MATLAB_PATH', '');
            testCase.RunRoot = fullfile(testCase.ProjRoot, 'data', 'paper_results', testCase.RunId);
        end
    end

    methods (TestClassTeardown)
        function teardownClass(testCase)
            setenv('PHASE9C0_RUN_ID', '');
            setenv('PAPER_RUN_ID', '');
            cd(fullfile(testCase.ProjRoot, 'tests'));
        end
    end

    methods (Test)
        function test_script_exists(testCase)
            p = fullfile(testCase.ProjRoot, 'scripts_paper', 'S09A2_geometry_prescreen.m');
            testCase.verifyTrue(isfile(p));
        end

        function test_output_files_exist(testCase)
            files = {'result_manifest.json', 'geometry_prescreen_results.csv', ...
                'geometry_prescreen_results.json', 'geometry_prescreen_summary.json', ...
                'geometry_prescreen_report.md', 'selected_jobs.csv', 'selected_jobs.json', ...
                's09a2_terminal.log'};
            for k = 1:numel(files)
                testCase.verifyTrue(isfile(fullfile(testCase.RunRoot, files{k})), files{k});
            end
        end

        function test_manifest_policy(testCase)
            m = jsondecode(fileread(fullfile(testCase.RunRoot, 'result_manifest.json')));
            testCase.verifyEqual(m.result_level, 'geometry_only');
            testCase.verifyEqual(m.official, false);
            testCase.verifyEqual(m.publication_grade, false);
            testCase.verifyEqual(m.dop_computed, false);
            testCase.verifyEqual(m.pdop_computed, false);
        end

        function test_required_metric_columns(testCase)
            T = local_read_csv(fullfile(testCase.RunRoot, 'geometry_prescreen_results.csv'));
            req = {'pct_ge1', 'pct_ge2', 'pct_ge3', 'pct_ge4', 'mean_visible_leo', ...
                'temporal_concentration', 'commute_window_hit_rate', 'north_mid_south_balance', ...
                'coverage_ratio'};
            for k = 1:numel(req)
                testCase.verifyTrue(ismember(req{k}, T.Properties.VariableNames), req{k});
            end
        end

        function test_no_dop_columns(testCase)
            T = local_read_csv(fullfile(testCase.RunRoot, 'geometry_prescreen_results.csv'));
            testCase.verifyFalse(ismember('pdop_mean', T.Properties.VariableNames));
            testCase.verifyFalse(ismember('improvement_mean', T.Properties.VariableNames));
            txt = fileread(fullfile(testCase.RunRoot, 'geometry_prescreen_results.csv'));
            testCase.verifyFalse(contains(txt, 'official_conclusion'));
        end

        function test_source_no_dop_calls(testCase)
            txt = fileread(fullfile(testCase.ProjRoot, 'scripts_paper', 'S09A2_geometry_prescreen.m'));
            testCase.verifyFalse(contains(txt, 'compute_DOP'));
            testCase.verifyFalse(contains(txt, 'dop_timeseries'));
        end

        function test_family_balance_smoke(testCase)
            s = jsondecode(fileread(fullfile(testCase.RunRoot, 'geometry_prescreen_summary.json')));
            testCase.verifyLessThanOrEqual(s.imbalance_ratio, 2.0 + 1e-9);
            testCase.verifyEqual(s.family_comparison_enabled, true);
        end

        function test_screen_status_values(testCase)
            T = local_read_csv(fullfile(testCase.RunRoot, 'geometry_prescreen_results.csv'));
            allowed = ["pass_geometry", "diagnostic_only", "reject_geometry"];
            st = string(T.screen_status);
            testCase.verifyTrue(all(ismember(st, allowed)));
        end

        function test_report_no_dop(testCase)
            txt = fileread(fullfile(testCase.RunRoot, 'geometry_prescreen_report.md'));
            testCase.verifyTrue(contains(txt, 'No DOP') || contains(txt, 'no DOP'));
        end

        function test_imbalance_disables_comparison(testCase)
            meta = local_selection_meta_mock(120, 10);
            testCase.verifyFalse(meta.family_comparison_enabled);
            testCase.verifyGreaterThan(meta.imbalance_ratio, 2.0);
        end
    end
end

function T = local_read_csv(path)
opts = detectImportOptions(path, 'Delimiter', ',', 'VariableNamingRule', 'preserve');
T = readtable(path, opts);
end

function meta = local_selection_meta_mock(nR, nW)
meta.selected_by_family = struct('RNFC', nR, 'Walker_LowCost', nW);
if min(nR, nW) > 0
    meta.imbalance_ratio = max(nR, nW) / min(nR, nW);
else
    meta.imbalance_ratio = inf;
end
meta.family_comparison_enabled = isfinite(meta.imbalance_ratio) && meta.imbalance_ratio <= 2.0;
end
