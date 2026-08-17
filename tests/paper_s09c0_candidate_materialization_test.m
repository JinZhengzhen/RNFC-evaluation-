classdef paper_s09c0_candidate_materialization_test < matlab.unittest.TestCase

    properties
        ProjRoot
        RunRoot
        RunId
        Phase9bRunId
    end

    methods (TestClassSetup)
        function setupClass(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            testCase.Phase9bRunId = '20260518T160004Z_phase9b_design_matrix';
            testCase.RunId = sprintf('unittest_s09c0_%s', ...
                datestr(datetime('now', 'TimeZone', 'UTC'), 'yyyymmddHHMMSS'));
            setenv('PHASE9B_RUN_ID', testCase.Phase9bRunId);
            setenv('PAPER_RUN_ID', testCase.RunId);
            setenv('PAPER_RESULT_LEVEL', 'pilot_diagnostic');
            setenv('PHASE9C_RNFC_MAX_PER_RGT', '3');
            setenv('PHASE9C_PHASE_GRID_MODE', 'smoke_90');
            setenv('S09C0_PRESERVE_MATLAB_PATH', '1');
            phase9bDir = fullfile(testCase.ProjRoot, 'data', 'paper_results', testCase.Phase9bRunId);
            testCase.assumeTrue(isfile(fullfile(phase9bDir, 'phase9b_rnfc_design_matrix.csv')), ...
                'Phase 9B reference run required');
            cd(fullfile(testCase.ProjRoot, 'scripts_paper'));
            S09C0_candidate_materialization();
            setenv('S09C0_PRESERVE_MATLAB_PATH', '');
            testCase.RunRoot = fullfile(testCase.ProjRoot, 'data', 'paper_results', testCase.RunId);
        end
    end

    methods (TestClassTeardown)
        function teardownClass(testCase)
            setenv('PHASE9B_RUN_ID', '');
            setenv('PAPER_RUN_ID', '');
            setenv('PAPER_RESULT_LEVEL', '');
            setenv('PHASE9C_RNFC_MAX_PER_RGT', '');
            setenv('PHASE9C_PHASE_GRID_MODE', '');
            setenv('S09C0_PRESERVE_MATLAB_PATH', '');
            cd(fullfile(testCase.ProjRoot, 'tests'));
        end
    end

    methods (Test)
        function test_output_files_exist(testCase)
            files = {'result_manifest.json', 'phase9c0_rnfc_candidate_pool.csv', ...
                'phase9c0_walker_candidate_pool.csv', 'phase9c0_candidate_pool_summary.json', ...
                'phase9c0_phase_grid_smoke90.csv', 'phase9c0_phase_scan_jobs_smoke90.csv', ...
                'phase9c0_phase_scan_jobs_full30_preview.csv', 'README.md'};
            for k = 1:numel(files)
                testCase.verifyTrue(isfile(fullfile(testCase.RunRoot, files{k})), files{k});
            end
        end

        function test_rnfc_candidate_pool(testCase)
            T = local_read_csv(fullfile(testCase.RunRoot, 'phase9c0_rnfc_candidate_pool.csv'));
            testCase.verifyGreaterThan(height(T), 0);
            testCase.verifyTrue(all(strcmp(string(T.constellation_family), 'RNFC')));
            testCase.verifyTrue(all(T.Ns == 24));
            testCase.verifyTrue(all(isfinite(T.Np)));
            testCase.verifyTrue(all(isfinite(T.Nd)));
            testCase.verifyTrue(all(isfinite(T.altitude_km)));
            testCase.verifyTrue(all(isfinite(T.inclination_deg)));
            srcIds = string(T.source_design_id);
            for sid = unique(srcIds).'
                n = sum(srcIds == sid);
                testCase.verifyLessThanOrEqual(n, 3, char(sid));
            end
        end

        function test_walker_candidate_pool(testCase)
            T = local_read_csv(fullfile(testCase.RunRoot, 'phase9c0_walker_candidate_pool.csv'));
            testCase.verifyGreaterThan(height(T), 0);
            testCase.verifyTrue(all(strcmp(string(T.constellation_family), 'Walker-LowCost')));
            testCase.verifyTrue(all(T.Ns == 24));
            testCase.verifyTrue(all(ismember(T.P, [2, 3, 4])));
            testCase.verifyTrue(all(isfinite(T.altitude_km_reference)));
            testCase.verifyTrue(all(isfinite(T.semi_major_axis_m_reference)));
            for r = 1:height(T)
                testCase.verifyEqual(T.P(r) * T.S(r), T.Ns(r), 'AbsTol', 1e-9);
                testCase.verifyGreaterThanOrEqual(T.F(r), 0);
                testCase.verifyLessThanOrEqual(T.F(r), T.P(r) - 1);
            end
        end

        function test_phase_grid_smoke90(testCase)
            T = local_read_csv(fullfile(testCase.RunRoot, 'phase9c0_phase_grid_smoke90.csv'));
            testCase.verifyEqual(height(T), 16);
            testCase.verifyEqual(sort(unique(T.RAAN_global_offset_deg)).', [0, 90, 180, 270]);
            testCase.verifyEqual(sort(unique(T.M_global_offset_deg)).', [0, 90, 180, 270]);
        end

        function test_smoke_job_table(testCase)
            smoke = local_read_csv(fullfile(testCase.RunRoot, 'phase9c0_phase_scan_jobs_smoke90.csv'));
            rnfc = local_read_csv(fullfile(testCase.RunRoot, 'phase9c0_rnfc_candidate_pool.csv'));
            walker = local_read_csv(fullfile(testCase.RunRoot, 'phase9c0_walker_candidate_pool.csv'));
            testCase.verifyGreaterThan(height(smoke), 0);
            testCase.verifyTrue(all(~smoke.execute_access));
            testCase.verifyTrue(all(~smoke.execute_dop));
            testCase.verifyTrue(all(~smoke.execute_bds));
            testCase.verifyEqual(numel(unique(smoke.job_id)), height(smoke));
            rnfcValid = logical(rnfc.valid);
            walkerValid = logical(walker.valid);
            allCand = [string(rnfc.candidate_id(rnfcValid)); string(walker.candidate_id(walkerValid))];
            testCase.verifyTrue(all(ismember(string(smoke.candidate_id), allCand)));
            invalidRnfc = string(rnfc.candidate_id(~rnfcValid));
            if ~isempty(invalidRnfc)
                testCase.verifyTrue(~any(ismember(string(smoke.candidate_id), invalidRnfc)));
            end
        end

        function test_full_preview_job_table(testCase)
            smoke = local_read_csv(fullfile(testCase.RunRoot, 'phase9c0_phase_scan_jobs_smoke90.csv'));
            fullPrev = local_read_csv(fullfile(testCase.RunRoot, 'phase9c0_phase_scan_jobs_full30_preview.csv'));
            testCase.verifyGreaterThan(height(fullPrev), height(smoke));
            testCase.verifyTrue(all(contains(string(fullPrev.run_scope), 'preview_only')));
            testCase.verifyTrue(all(~fullPrev.execute_access));
            testCase.verifyTrue(all(~fullPrev.execute_dop));
            testCase.verifyTrue(all(~fullPrev.execute_bds));
        end

        function test_manifest_policy(testCase)
            m = jsondecode(fileread(fullfile(testCase.RunRoot, 'result_manifest.json')));
            testCase.verifyEqual(m.official, false);
            testCase.verifyEqual(m.publication_grade, false);
            testCase.verifyEqual(string(m.result_level), "pilot_diagnostic");
            testCase.verifyEqual(string(m.data_asset_id), "design_only_no_brdm");
            testCase.verifyEqual(string(m.pipeline_entry), "scripts_paper/S09C0_candidate_materialization.m");
            testCase.verifyTrue(isempty(m.forbidden_inputs_used) || ...
                (iscell(m.forbidden_inputs_used) && isempty(m.forbidden_inputs_used)));
            testCase.verifyTrue(isempty(m.legacy_inputs_used) || ...
                (iscell(m.legacy_inputs_used) && isempty(m.legacy_inputs_used)));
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
