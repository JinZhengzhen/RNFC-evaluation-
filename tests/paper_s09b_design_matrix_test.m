classdef paper_s09b_design_matrix_test < matlab.unittest.TestCase

    properties
        ProjRoot
        RunRoot
        RunId
        Phase9aRunId
    end

    methods (TestMethodSetup)
        function setup(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            testCase.Phase9aRunId = '20260518T155127Z_phase9a_rgt_lattice';
            testCase.RunId = sprintf('unittest_s09b_%s', ...
                datestr(datetime('now', 'TimeZone', 'UTC'), 'yyyymmddHHMMSS'));
            setenv('PHASE9A_RUN_ID', testCase.Phase9aRunId);
            setenv('PAPER_RUN_ID', testCase.RunId);
            setenv('PAPER_RESULT_LEVEL', 'pilot_diagnostic');
            setenv('S09B_PRESERVE_MATLAB_PATH', '1');
            phase9aDir = fullfile(testCase.ProjRoot, 'data', 'paper_results', testCase.Phase9aRunId);
            testCase.assumeTrue(isfile(fullfile(phase9aDir, 'phase9_rgt_lattice_table.csv')), ...
                'Phase 9A reference run required');
            cd(fullfile(testCase.ProjRoot, 'scripts_paper'));
            S09B_design_matrix_builder();
            setenv('S09B_PRESERVE_MATLAB_PATH', '');
            testCase.RunRoot = fullfile(testCase.ProjRoot, 'data', 'paper_results', testCase.RunId);
        end
    end

    methods (TestMethodTeardown)
        function teardown(testCase)
            setenv('PHASE9A_RUN_ID', '');
            setenv('PAPER_RUN_ID', '');
            setenv('PAPER_RESULT_LEVEL', '');
            setenv('S09B_PRESERVE_MATLAB_PATH', '');
            cd(fullfile(testCase.ProjRoot, 'tests'));
        end
    end

    methods (Test)
        function test_output_files_exist(testCase)
            files = {'result_manifest.json', 'phase9b_rgt_valid_lattice_all.csv', ...
                'phase9b_rgt_manual_design_pairs.csv', 'phase9b_rgt_recommended_shortlist.csv', ...
                'phase9b_rnfc_design_matrix.csv', 'phase9b_walker_lowcost_matrix.csv', ...
                'phase9b_phase_offset_grid.csv', 'phase9b_design_matrix_summary.json', 'README.md'};
            for k = 1:numel(files)
                testCase.verifyTrue(isfile(fullfile(testCase.RunRoot, files{k})), files{k});
            end
        end

        function test_valid_lattice_all(testCase)
            T = readtable(fullfile(testCase.RunRoot, 'phase9b_rgt_valid_lattice_all.csv'));
            testCase.verifyEqual(height(T), 40);
            testCase.verifyGreaterThanOrEqual(min(T.altitude_km), 300 - 1e-6);
            testCase.verifyLessThanOrEqual(max(T.altitude_km), 1500 + 1e-6);
            for k = 1:height(T)
                testCase.verifyEqual(gcd(T.Np(k), T.Nd(k)), 1);
            end
        end

        function test_manual_design_pairs(testCase)
            T = readtable(fullfile(testCase.RunRoot, 'phase9b_rgt_manual_design_pairs.csv'));
            expected = [15, 1; 29, 2; 44, 3; 59, 4; 74, 5; 89, 6];
            testCase.verifyEqual(height(T), 6);
            for k = 1:6
                ix = find(T.Np == expected(k, 1) & T.Nd == expected(k, 2), 1);
                testCase.verifyNotEmpty(ix);
                testCase.verifyTrue(logical(T.valid(ix)));
            end
        end

        function test_recommended_shortlist(testCase)
            T = readtable(fullfile(testCase.RunRoot, 'phase9b_rgt_recommended_shortlist.csv'));
            testCase.verifyGreaterThanOrEqual(height(T), 6);
            testCase.verifyEqual(numel(unique(T.design_id)), height(T));
            for nd = 1:6
                testCase.verifyTrue(any(T.Nd == nd), sprintf('Nd=%d missing', nd));
            end
            manualMask = contains(string(T.shortlist_reason), 'manual_design_pair');
            testCase.verifyGreaterThanOrEqual(sum(manualMask), 6);
        end

        function test_rnfc_matrix(testCase)
            T = readtable(fullfile(testCase.RunRoot, 'phase9b_rnfc_design_matrix.csv'));
            testCase.verifyGreaterThan(height(T), 0);
            testCase.verifyTrue(all(T.Ns == 24));
            testCase.verifyTrue(all(strcmp(string(T.constellation_family), 'RNFC')));
            testCase.verifyTrue(all(isfinite(T.Np)));
            testCase.verifyTrue(all(isfinite(T.Nd)));
            testCase.verifyTrue(all(isfinite(T.altitude_km)));
            testCase.verifyEqual(T.inclination_deg(1), 80, 'AbsTol', 1e-9);
        end

        function test_walker_matrix(testCase)
            T = readtable(fullfile(testCase.RunRoot, 'phase9b_walker_lowcost_matrix.csv'));
            testCase.verifyGreaterThan(height(T), 0);
            testCase.verifyTrue(all(strcmp(string(T.constellation_family), 'Walker-LowCost')));
            testCase.verifyTrue(all(ismember(T.P, [2, 3, 4])));
            sub = T(T.Ns == 24, :);
            for p = [2, 3, 4]
                rows = sub(sub.P == p, :);
                testCase.verifyGreaterThan(height(rows), 0);
                testCase.verifyTrue(all(rows.valid));
                testCase.verifyEqual(rows.S(1), 24 / p);
            end
            testCase.verifyTrue(all(isfinite(T.altitude_km_reference)));
            testCase.verifyTrue(all(isfinite(T.semi_major_axis_m_reference)));
        end

        function test_phase_offset_grid(testCase)
            T = readtable(fullfile(testCase.RunRoot, 'phase9b_phase_offset_grid.csv'));
            testCase.verifyEqual(height(T), 144);
            testCase.verifyEqual(unique(T.RAAN_global_offset_deg).', 0:30:330);
            testCase.verifyEqual(unique(T.M_global_offset_deg).', 0:30:330);
        end

        function test_manifest_policy(testCase)
            m = jsondecode(fileread(fullfile(testCase.RunRoot, 'result_manifest.json')));
            testCase.verifyEqual(m.official, false);
            testCase.verifyEqual(m.publication_grade, false);
            testCase.verifyEqual(string(m.result_level), "pilot_diagnostic");
            testCase.verifyEqual(string(m.pipeline_entry), ...
                "scripts_paper/S09B_design_matrix_builder.m");
            testCase.verifyEmpty(m.forbidden_inputs_used);
            testCase.verifyEmpty(m.legacy_inputs_used);
        end

        function test_s00_gate_includes_s09b(testCase)
            cd(fullfile(testCase.ProjRoot, 'scripts_paper'));
            try
                S00_validate_paper_contracts;
            catch ME
                testCase.verifyFail(sprintf('S00 failed: %s', ME.message));
            end
            cd(fullfile(testCase.ProjRoot, 'tests'));
        end
    end
end
