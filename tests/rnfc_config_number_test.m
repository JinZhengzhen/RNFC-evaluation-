classdef rnfc_config_number_test < matlab.unittest.TestCase
    %RNFC_CONFIG_NUMBER_TEST Unit tests for rnfc.config_number (He et al. 2025 Eq. (12)).

    methods (Test)
        function test_fig4_example(testCase)
            % Fig. 4: NOmega=8, Fn=2, Fd=5, Fh=3, Nd=6 → Nc=3.
            %   bezout(2,5)→En=-2; arg=8*2+5*3=31; gcd(6,31)=1; raw=-62; mod(-62,5)=3.
            Nc = rnfc.config_number(8, 2, 5, 3, 6);
            testCase.verifyEqual(Nc, 3, 'AbsTol', 0);
        end

        function test_fh_sweep_valid_range(testCase)
            for Fh = 0:5
                Nc = rnfc.config_number(8, 2, 5, Fh, 6);
                testCase.verifyGreaterThanOrEqual(Nc, 0);
                testCase.verifyLessThan(Nc, 5);
                testCase.verifyEqual(Nc, floor(Nc), 'AbsTol', 0);
            end
        end

        function test_full_nfc_degenerate_Nomega_eq_Np(testCase)
            % NOmega=11, Fn=1, Fd=5, Fh=0, Nd=6 → arg=11, En=1, raw=11, mod(11,5)=1.
            Nc = rnfc.config_number(11, 1, 5, 0, 6);
            testCase.verifyEqual(Nc, 1, 'AbsTol', 0);
        end

        function test_boundary_errors(testCase)
            testCase.verifyError(@() rnfc.config_number(8, 4, 6, 0, 6), 'TWRNFC:rnfc:NotCoprime');
            testCase.verifyError(@() rnfc.config_number(8, 2, 5, -1, 6), 'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.config_number(8, 2, 5, 6, 6), 'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.config_number(0, 2, 5, 0, 6), 'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.config_number(8, 2, 5, 0, 0), 'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.config_number(8, 1.2, 5, 0, 6), 'TWRNFC:rnfc:InvalidInput');
        end
    end

end
