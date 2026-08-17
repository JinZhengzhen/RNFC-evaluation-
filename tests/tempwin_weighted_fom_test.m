classdef tempwin_weighted_fom_test < matlab.unittest.TestCase
    %TEMPWIN_WEIGHTED_FOM_TEST  restrict vs weight.

    methods (Test)
        function test_restrict_multiplies_mask(testCase)
            fom = reshape(1:12, 3, 4);
            mask = logical([1, 1, 0, 1]);
            y = tempwin.weighted_fom(fom, mask, "restrict");
            testCase.verifyEqual(y, fom .* reshape(mask, [1, 4]));
        end

        function test_weight_mean_last_dim(testCase)
            fom = [1, 2, 3, 4; 1, 0, 5, 0];
            mask = logical([1, 1, 0, 1]);
            y = tempwin.weighted_fom(fom, mask, "weight");
            den = sum(mask);
            testCase.verifyEqual(y(1), (1 + 2 + 4) / den);
            testCase.verifyEqual(y(2), (1 + 0 + 0) / den);
        end
    end
end
