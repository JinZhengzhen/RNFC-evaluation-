classdef navperf_min_visible_check_test < matlab.unittest.TestCase
    %NAVPERF_MIN_VISIBLE_CHECK_TEST

    methods (Test)
        function test_window_fraction_per_grid(testCase)
            visible = false(2, 5, 4);
            visible(1, 1:4, 1) = true;
            visible(1, 1:4, 2) = true;
            visible(1, 1:3, 3) = true;
            visible(1, 1:5, 4) = true;
            visible(2, 1:4, 1) = true;
            visible(2, 1:2, 2) = true;
            visible(2, 1:4, 3) = true;
            visible(2, 1:2, 4) = true;
            acc = struct('visible', visible);
            mask = [true; true; false; true];

            [check, frac, nvis] = navperf.min_visible_check(acc, mask, ...
                struct('min_sats', 4, 'threshold', 0.8));

            testCase.verifyEqual(frac, [1; 1/3], 'AbsTol', 1e-12);
            testCase.verifyEqual(check, [true; false]);
            testCase.verifySize(nvis, [2, 4]);
        end

        function test_bad_mask_length_errors(testCase)
            acc = struct('visible', true(1, 4, 3));
            testCase.verifyError(@() navperf.min_visible_check(acc, true(2,1), struct()), ...
                'TWRNFC:navperf:InvalidInput');
        end

        function test_empty_window_errors(testCase)
            acc = struct('visible', true(1, 4, 3));
            testCase.verifyError(@() navperf.min_visible_check(acc, false(3,1), struct()), ...
                'TWRNFC:navperf:InvalidInput');
        end
    end
end
