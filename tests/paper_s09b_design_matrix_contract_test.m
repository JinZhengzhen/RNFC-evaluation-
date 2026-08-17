classdef paper_s09b_design_matrix_contract_test < matlab.unittest.TestCase

    methods (Test)
        function test_governance_fields_in_script(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            txt = fileread(fullfile(root, 'scripts_paper', 'S09B_design_matrix_builder.m'));
            req = {'frozen', 'eligible_for_dop', 'phase_offset_id', 'h_km', 'a_m', 'i_deg'};
            for k = 1:numel(req)
                testCase.verifyTrue(contains(txt, req{k}), req{k});
            end
            testCase.verifyFalse(contains(txt, 'pdop_mean'));
            testCase.verifyFalse(contains(txt, 'improvement_mean'));
        end
    end
end
