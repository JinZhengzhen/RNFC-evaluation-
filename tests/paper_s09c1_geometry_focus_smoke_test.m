classdef paper_s09c1_geometry_focus_smoke_test < matlab.unittest.TestCase

    properties
        ProjRoot
        RunRoot
        RunId
        Phase9c0RunId
    end

    methods (TestClassSetup)
        function setupClass(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            testCase.Phase9c0RunId = '20260518T161412Z_phase9c0_candidate_materialization';
            testCase.RunId = sprintf('unittest_s09c1_%s', ...
                datestr(datetime('now', 'TimeZone', 'UTC'), 'yyyymmddHHMMSS'));
            setenv('PHASE9C0_RUN_ID', testCase.Phase9c0RunId);
            setenv('PAPER_RUN_ID', testCase.RunId);
            setenv('PAPER_RESULT_LEVEL', 'pilot_diagnostic');
            setenv('PHASE9C1_MAX_JOBS', '8');
            setenv('PHASE9C1_DT_MIN', '60');
            setenv('PHASE9C1_DURATION_DAYS', '1');
            setenv('PHASE9C1_GRID_MODE', 'pilot_3x3');
            setenv('S09C1_PRESERVE_MATLAB_PATH', '1');
            phase9c0Dir = fullfile(testCase.ProjRoot, 'data', 'paper_results', testCase.Phase9c0RunId);
            testCase.assumeTrue(isfile(fullfile(phase9c0Dir, 'phase9c0_phase_scan_jobs_smoke90.csv')), ...
                'Phase 9C-0 reference run required');
            cd(fullfile(testCase.ProjRoot, 'scripts_paper'));
            S09C1_geometry_focus_smoke_scan();
            setenv('S09C1_PRESERVE_MATLAB_PATH', '');
            testCase.RunRoot = fullfile(testCase.ProjRoot, 'data', 'paper_results', testCase.RunId);
        end
    end

    methods (TestClassTeardown)
        function teardownClass(testCase)
            setenv('PHASE9C0_RUN_ID', '');
            setenv('PAPER_RUN_ID', '');
            setenv('PAPER_RESULT_LEVEL', '');
            setenv('PHASE9C1_MAX_JOBS', '');
            setenv('PHASE9C1_DT_MIN', '');
            setenv('PHASE9C1_DURATION_DAYS', '');
            setenv('PHASE9C1_GRID_MODE', '');
            setenv('S09C1_PRESERVE_MATLAB_PATH', '');
            cd(fullfile(testCase.ProjRoot, 'tests'));
        end
    end

    methods (Test)
        function test_output_files_exist(testCase)
            files = {'result_manifest.json', 'phase9c1_selected_jobs.csv', ...
                'phase9c1_geometry_focus_results.csv', 'phase9c1_top_rnfc_by_focus.csv', ...
                'phase9c1_top_walker_by_focus.csv', 'phase9c1_family_comparison_summary.csv', ...
                'phase9c1_geometry_focus_summary.json', 'README.md'};
            for k = 1:numel(files)
                testCase.verifyTrue(isfile(fullfile(testCase.RunRoot, files{k})), files{k});
            end
        end

        function test_selected_jobs(testCase)
            T = local_read_csv(fullfile(testCase.RunRoot, 'phase9c1_selected_jobs.csv'));
            testCase.verifyLessThanOrEqual(height(T), 8);
            testCase.verifyEqual(numel(unique(T.job_id)), height(T));
            fam = string(T.constellation_family);
            testCase.verifyTrue(any(fam == "RNFC"));
            testCase.verifyTrue(any(fam == "Walker-LowCost"));
        end

        function test_geometry_focus_results(testCase)
            T = local_read_csv(fullfile(testCase.RunRoot, 'phase9c1_geometry_focus_results.csv'));
            sel = local_read_csv(fullfile(testCase.RunRoot, 'phase9c1_selected_jobs.csv'));
            testCase.verifyEqual(height(T), height(sel));
            testCase.verifyTrue(ismember('visible_mean', T.Properties.VariableNames));
            testCase.verifyTrue(ismember('pct_ge1', T.Properties.VariableNames));
            testCase.verifyTrue(ismember('pct_ge2', T.Properties.VariableNames));
            testCase.verifyTrue(ismember('pct_ge3', T.Properties.VariableNames));
            testCase.verifyTrue(ismember('focus_hit_rate', T.Properties.VariableNames));
            testCase.verifyTrue(ismember('valid', T.Properties.VariableNames));
            if ismember('execute_dop', T.Properties.VariableNames)
                testCase.verifyTrue(all(~T.execute_dop | isnan(T.execute_dop)));
            end
            if ismember('execute_bds', T.Properties.VariableNames)
                testCase.verifyTrue(all(~T.execute_bds | isnan(T.execute_bds)));
            end
        end

        function test_top_tables(testCase)
            Tr = local_read_csv(fullfile(testCase.RunRoot, 'phase9c1_top_rnfc_by_focus.csv'));
            Tw = local_read_csv(fullfile(testCase.RunRoot, 'phase9c1_top_walker_by_focus.csv'));
            res = local_read_csv(fullfile(testCase.RunRoot, 'phase9c1_geometry_focus_results.csv'));
            rnfcOk = any(logical(res.valid) & string(res.constellation_family) == "RNFC");
            walkerOk = any(logical(res.valid) & string(res.constellation_family) == "Walker-LowCost");
            if rnfcOk
                testCase.verifyGreaterThan(height(Tr), 0);
                testCase.verifyTrue(ismember('peak_pct_ge3', Tr.Properties.VariableNames));
            end
            if walkerOk
                testCase.verifyGreaterThan(height(Tw), 0);
                testCase.verifyTrue(ismember('focus_hit_rate', Tw.Properties.VariableNames));
            end
        end

        function test_summary_json(testCase)
            s = jsondecode(fileread(fullfile(testCase.RunRoot, 'phase9c1_geometry_focus_summary.json')));
            testCase.verifyEqual(s.execute_access, true);
            testCase.verifyEqual(s.execute_dop, false);
            testCase.verifyEqual(s.execute_bds, false);
            testCase.verifyEqual(s.official, false);
            testCase.verifyEqual(s.publication_grade, false);
            if isfield(s, 'imbalance_ratio')
                testCase.verifyLessThanOrEqual(s.imbalance_ratio, 2.0 + 1e-9);
                testCase.verifyEqual(s.family_comparison_enabled, true);
            end
        end

        function test_manifest_policy(testCase)
            m = jsondecode(fileread(fullfile(testCase.RunRoot, 'result_manifest.json')));
            testCase.verifyEqual(string(m.data_asset_id), "geometry_only_no_brdm");
            testCase.verifyEqual(string(m.result_level), "pilot_diagnostic");
            testCase.verifyEqual(string(m.pipeline_entry), "scripts_paper/S09C1_geometry_focus_smoke_scan.m");
            testCase.verifyTrue(isempty(m.forbidden_inputs_used) || ...
                (iscell(m.forbidden_inputs_used) && isempty(m.forbidden_inputs_used)));
            testCase.verifyTrue(isempty(m.legacy_inputs_used) || ...
                (iscell(m.legacy_inputs_used) && isempty(m.legacy_inputs_used)));
            testCase.verifyEqual(m.metrics.execute_access, true);
            testCase.verifyEqual(m.metrics.execute_dop, false);
            testCase.verifyEqual(m.metrics.execute_bds, false);
        end

        function test_s00_contracts(testCase)
            cd(fullfile(testCase.ProjRoot, 'scripts_paper'));
            testCase.verifyWarningFree(@() S00_validate_paper_contracts());
        end
    end
end

function T = local_read_csv(path)
opts = detectImportOptions(path, 'Delimiter', ',', 'VariableNamingRule', 'preserve');
T = readtable(path, opts);
end
