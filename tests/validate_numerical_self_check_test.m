classdef validate_numerical_self_check_test < matlab.unittest.TestCase
    %VALIDATE_NUMERICAL_SELF_CHECK_TEST  NFC degeneracy when N_Omega = N_p.

    methods (Test)
        function test_degenerate_holds(testCase)
            report = validate.numerical_self_check();
            testCase.verifyTrue(report.NOmega_equals_Np, 'NOmega==Np sample');
            testCase.verifyTrue(report.omega_range_ok, 'uniform Omega coverage');
            testCase.verifyTrue(report.sat_count_match, 'Walker multiset RAAN');
        end
    end

end
