classdef commute_window_stability_test < matlab.unittest.TestCase
    methods (Test)
        function test_event_statistics(testCase)
            t0 = datetime(2025,5,5,0,0,0,'TimeZone','UTC');
            t = t0 + minutes((0:(2*24)).' * 60);
            ev = commute.peak_events(t, struct('tz',"Asia/Shanghai",'intervals',{{[7 9],[17 19]}}));
            values = (1:numel(t)).';
            M = commute.window_stability(values, ev);
            testCase.verifyEqual(height(M), 4);
            testCase.verifyTrue(all(isfinite(M.event_median)));
            testCase.verifyTrue(all(isfinite(M.overall_median)));
            testCase.verifyTrue(all(isfinite(M.morning_evening_gap)));
        end
    end
end
