classdef orbit_repeat_period_test < matlab.unittest.TestCase
    %ORBIT_REPEAT_PERIOD_TEST Unit tests for orbit.repeat_period.

    methods (Test)
        function test_smoke(testCase)
            Tr = orbit.repeat_period(1, 1);
            testCase.verifyEqual(Tr, 86164.0905, 'AbsTol', 1e-6);
        end

        function test_groundtruth_89_6(testCase)
            Tr = orbit.repeat_period(89, 6);
            testCase.verifyEqual(Tr, 516984.543, 'AbsTol', 1e-6);
        end

        function test_groundtruth_15_1(testCase)
            Tr = orbit.repeat_period(15, 1);
            testCase.verifyEqual(Tr, 86164.0905, 'AbsTol', 1e-6);
        end

        function test_groundtruth_74_5(testCase)
            Tr = orbit.repeat_period(74, 5);
            testCase.verifyEqual(Tr, 430820.4525, 'AbsTol', 1e-6);
        end

        function test_boundary_invalid_repeat_factor(testCase)
            testCase.verifyError(@() orbit.repeat_period(0, 1), ...
                'TWRNFC:orbit:InvalidRepeatFactor');
            testCase.verifyError(@() orbit.repeat_period(1.5, 2), ...
                'TWRNFC:orbit:InvalidRepeatFactor');
            testCase.verifyError(@() orbit.repeat_period(4, 6), ...
                'TWRNFC:orbit:InvalidRepeatFactor');
            testCase.verifyError(@() orbit.repeat_period(-1, 5), ...
                'TWRNFC:orbit:InvalidRepeatFactor');
        end

        function test_vectorize_rejects_nonscalar_inputs(testCase)
            testCase.verifyError(@() orbit.repeat_period([89; 74], 6), ...
                'MATLAB:validation:IncompatibleSize');
            testCase.verifyError(@() orbit.repeat_period(89, [6; 5]), ...
                'MATLAB:validation:IncompatibleSize');
        end
    end

end
