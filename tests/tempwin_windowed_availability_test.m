classdef tempwin_windowed_availability_test < matlab.unittest.TestCase
    %TEMPWIN_WINDOWED_AVAILABILITY_TEST  PDOP availability on mask.

    methods (Test)
        function test_formula(testCase)
            dopTab = struct('PDOP', [2, 2, 5, 3; 4, 4, 4, 4]);
            mask = logical([1, 1, 0, 1]);
            a = tempwin.windowed_availability(dopTab, 3.0, mask);
            num = sum((dopTab.PDOP < 3) & mask, 2);
            den = sum(mask);
            testCase.verifyEqual(a, num / den);
        end
    end
end
