classdef rnfc_consistency_check_test < matlab.unittest.TestCase
    %RNFC_CONSISTENCY_CHECK_TEST Unit tests for rnfc.consistency_check (He et al. 2025 Eq. (17)).

    methods (Test)
        function test_fig4_example_eta12_k3(testCase)
            % Fig. 4: Sym([1,2],6)=6, k*Fd-Nc=12, divisible by 6.
            testCase.verifyTrue(rnfc.consistency_check([1, 2], 3, 5, 3, 6));
        end

        function test_fig4_k_scan_only_k3_passes(testCase)
            eta = [1, 2];
            Fd = 5;
            Nc = 3;
            Nso = 6;
            got = false(1, 6);
            for kk = 0:5
                got(kk + 1) = rnfc.consistency_check(eta, kk, Fd, Nc, Nso);
            end
            testCase.verifyEqual(got, [false, false, false, true, false, false]);
        end

        function test_full_necklace_sym_always_true(testCase)
            % Full occupancy ⇒ Sym(η)=1 ⇒ Eq. (17) holds for every admissible (k,Fd,Nc).
            testCase.verifyTrue(rnfc.consistency_check(1:6, 0, 5, 0, 6));
            testCase.verifyTrue(rnfc.consistency_check(1:6, 5, 11, 9, 6)); % k≤Nso−1 (here 5)
        end

        function test_output_is_logical_scalar(testCase)
            result = rnfc.consistency_check([1, 2], 3, 5, 3, 6);
            testCase.verifyTrue(islogical(result));
            testCase.verifySize(result, [1, 1]);
        end

        function test_boundary_invalid_inputs(testCase)
            testCase.verifyError(@() rnfc.consistency_check([1, 7], 3, 5, 3, 6), ...
                'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.consistency_check([1, 1], 3, 5, 3, 6), ...
                'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.consistency_check([1, 2], -1, 5, 3, 6), ...
                'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.consistency_check([1, 2], 3, 5, 5, 6), ...
                'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.consistency_check([1, 2], 3, 0, 0, 6), ...
                'TWRNFC:rnfc:InvalidInput');
        end
    end

end
