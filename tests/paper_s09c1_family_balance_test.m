classdef paper_s09c1_family_balance_test < matlab.unittest.TestCase

    methods (Test)
        function test_family_balanced_selection_in_script(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            txt = fileread(fullfile(root, 'scripts_paper', 'S09C1_geometry_focus_smoke_scan.m'));
            testCase.verifyTrue(contains(txt, 'family_balanced_rnfc'));
            testCase.verifyTrue(contains(txt, 'family_balanced_walker'));
            testCase.verifyTrue(contains(txt, 'imbalance_ratio'));
            testCase.verifyTrue(contains(txt, 'family_comparison_enabled'));
        end

        function test_reference_run_balance_or_disabled(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            refRun = fullfile(root, 'data', 'paper_results', ...
                '20260519T104943Z_phase9c1_geometry_focus_smoke');
            testCase.assumeTrue(isfile(fullfile(refRun, 'phase9c1_geometry_focus_summary.json')));
            s = jsondecode(fileread(fullfile(refRun, 'phase9c1_geometry_focus_summary.json')));
            if isfield(s, 'imbalance_ratio') && s.imbalance_ratio > 2.0
                testCase.verifyEqual(s.family_comparison_enabled, false);
            end
        end
    end
end
