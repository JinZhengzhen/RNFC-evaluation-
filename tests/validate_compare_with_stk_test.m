classdef validate_compare_with_stk_test < matlab.unittest.TestCase
    %VALIDATE_COMPARE_WITH_STK_TEST  Graceful skip when STK file absent.

    methods (Test)
        function test_missing_file_skips(testCase)
            rnfc_params = struct( ...
                'Ns', 10, 'Np', 11, 'Nd', 6, 'NOmega', 8, 'Fn', 2, 'Fd', 5, 'Fh', 3, ...
                'eta', [1, 2], 'k_shift', 3);
            t_arr = datetime(2025, 6, 1, 'TimeZone', 'UTC') + minutes((0:10).');
            [es, cp] = validate.compare_with_stk("nonexistent_stk_export_xyz.csv", rnfc_params, t_arr, struct());
            testCase.verifyTrue(es.skipped);
            testCase.verifyTrue(isempty(fieldnames(cp)) || isstruct(cp));
        end
    end

end
