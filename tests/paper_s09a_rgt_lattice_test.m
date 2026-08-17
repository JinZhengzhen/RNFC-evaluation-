classdef paper_s09a_rgt_lattice_test < matlab.unittest.TestCase

    properties
        ProjRoot
        RunRoot
        RunId
    end

    methods (TestMethodSetup)
        function setup(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            testCase.RunId = sprintf('unittest_s09a_%s', ...
                datestr(datetime('now', 'TimeZone', 'UTC'), 'yyyymmddHHMMSS'));
            setenv('PAPER_RUN_ID', testCase.RunId);
            setenv('PAPER_RESULT_LEVEL', 'pilot_diagnostic');
            setenv('PAPER_DATA_ASSET_ID', 'gnss_brdm_2025_125to126_02d_multiday');
            setenv('S09A_PRESERVE_MATLAB_PATH', '1');
            cd(fullfile(testCase.ProjRoot, 'scripts_paper'));
            S09A_rgt_lattice_feasibility();
            setenv('S09A_PRESERVE_MATLAB_PATH', '');
            testCase.RunRoot = fullfile(testCase.ProjRoot, 'data', 'paper_results', testCase.RunId);
        end
    end

    methods (TestMethodTeardown)
        function teardown(testCase)
            setenv('PAPER_RUN_ID', '');
            setenv('PAPER_RESULT_LEVEL', '');
            setenv('PAPER_DATA_ASSET_ID', '');
            setenv('S09A_PRESERVE_MATLAB_PATH', '');
            cd(fullfile(testCase.ProjRoot, 'tests'));
        end
    end

    methods (Test)
        function test_output_files_exist(testCase)
            testCase.verifyTrue(isfile(fullfile(testCase.RunRoot, 'result_manifest.json')));
            testCase.verifyTrue(isfile(fullfile(testCase.RunRoot, 'phase9_rgt_lattice_table.csv')));
            testCase.verifyTrue(isfile(fullfile(testCase.RunRoot, 'phase9_rgt_lattice_feasibility.json')));
            testCase.verifyTrue(isfile(fullfile(testCase.RunRoot, 'README.md')));
        end

        function test_csv_lattice_properties(testCase)
            csvPath = fullfile(testCase.RunRoot, 'phase9_rgt_lattice_table.csv');
            T = readtable(csvPath);
            testCase.verifyGreaterThan(height(T), 0);
            testCase.verifyGreaterThan(sum(T.valid), 0);

            validMask = logical(T.valid);
            alt = T.altitude_km(validMask);
            testCase.verifyGreaterThanOrEqual(min(alt), 300 - 1e-6);
            testCase.verifyLessThanOrEqual(max(alt), 1500 + 1e-6);

            for k = 1:height(T)
                testCase.verifyEqual(gcd(T.Np(k), T.Nd(k)), 1, ...
                    sprintf('gcd(Np,Nd) must be 1 for row %d', k));
            end

            ndPresent = unique(T.Nd);
            testCase.verifyGreaterThanOrEqual(numel(ndPresent), 3);
            for nd = 1:6
                testCase.verifyTrue(any(T.Nd == nd), sprintf('Nd=%d should appear in table', nd));
            end
        end

        function test_json_manual_pairs(testCase)
            jsonPath = fullfile(testCase.RunRoot, 'phase9_rgt_lattice_feasibility.json');
            J = jsondecode(fileread(jsonPath));
            testCase.verifyEqual(char(J.phase_id), 'Phase 9A');
            testCase.verifyEqual(J.official, false);
            testCase.verifyEqual(J.publication_grade, false);

            pairs = J.manual_design_pairs_status;
            testCase.verifyEqual(numel(pairs), 6);
            expected = [15, 1; 29, 2; 44, 3; 59, 4; 74, 5; 89, 6];
            for k = 1:6
                testCase.verifyEqual(pairs(k).Np, expected(k, 1));
                testCase.verifyEqual(pairs(k).Nd, expected(k, 2));
                testCase.verifyTrue(pairs(k).present_in_table, ...
                    sprintf('[%d,%d] must be present', expected(k, 1), expected(k, 2)));
            end
        end

        function test_manifest_policy(testCase)
            m = jsondecode(fileread(fullfile(testCase.RunRoot, 'result_manifest.json')));
            testCase.verifyEqual(m.official, false);
            testCase.verifyEqual(m.publication_grade, false);
            testCase.verifyNotEqual(string(m.result_level), "official");
            testCase.verifyEqual(string(m.pipeline_entry), ...
                "scripts_paper/S09A_rgt_lattice_feasibility.m");
            testCase.verifyEmpty(m.forbidden_inputs_used);
            testCase.verifyEmpty(m.legacy_inputs_used);
        end

        function test_s00_gate_includes_s09a(testCase)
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
