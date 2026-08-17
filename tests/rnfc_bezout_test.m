classdef rnfc_bezout_test < matlab.unittest.TestCase
    %RNFC_BEZOUT_TEST Unit tests for rnfc.bezout (Bézout identity En*Fn + Ed*Fd = 1).

    methods (Test)
        function test_fig4_auxiliary_pairs(testCase)
            [En, Ed] = rnfc.bezout(2, 5);
            testCase.verifyEqual(En * 2 + Ed * 5, 1, 'AbsTol', 0);
        end

        function test_simple_coprime_pairs(testCase)
            pairs = [3, 7; 11, 6; 89, 6; 1, 1];
            for r = 1:size(pairs, 1)
                a = pairs(r, 1);
                b = pairs(r, 2);
                [En, Ed] = rnfc.bezout(a, b);
                testCase.verifyEqual(En * a + Ed * b, 1, 'AbsTol', 0);
            end
        end

        function test_agrees_with_matlab_gcd(testCase)
            coprimes = [7, 9; 13, 17; 100, 21];
            for r = 1:size(coprimes, 1)
                a = coprimes(r, 1);
                b = coprimes(r, 2);
                [En, Ed] = rnfc.bezout(a, b);
                [g, en_ref, ed_ref] = gcd(a, b);
                testCase.verifyEqual(g, 1, 'AbsTol', 0);
                testCase.verifyEqual(En, double(en_ref), 'AbsTol', 0);
                testCase.verifyEqual(Ed, double(ed_ref), 'AbsTol', 0);
            end
        end

        function test_invalid_and_not_coprime(testCase)
            testCase.verifyError(@() rnfc.bezout(0, 5), 'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.bezout(-1, 5), 'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.bezout(1.5, 5), 'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.bezout(4, 6), 'TWRNFC:rnfc:NotCoprime');
            testCase.verifyError(@() rnfc.bezout(89, 89), 'TWRNFC:rnfc:NotCoprime');
            testCase.verifyError(@() rnfc.bezout(NaN, 5), 'TWRNFC:rnfc:InvalidInput');
        end
    end

end
