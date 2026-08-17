classdef paper_s09a_provenance_test < matlab.unittest.TestCase

    methods (Test)
        function test_s09a_source_declares_no_dop(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            txt = fileread(fullfile(root, 'scripts_paper', 'S09A_rgt_lattice_feasibility.m'));
            testCase.verifyTrue(contains(txt, 'design_only_no_brdm'));
            testCase.verifyTrue(contains(txt, 'no DOP'));
            testCase.verifyTrue(contains(txt, 'no BRDM'));
        end

        function test_s09a_default_result_level_design_only(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            txt = fileread(fullfile(root, 'scripts_paper', 'S09A_rgt_lattice_feasibility.m'));
            testCase.verifyTrue(contains(txt, 'resultLevel = "design_only"'));
        end
    end
end
