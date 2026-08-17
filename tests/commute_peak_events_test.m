classdef commute_peak_events_test < matlab.unittest.TestCase
    methods (Test)
        function test_seven_and_fourteen_day_counts(testCase)
            t0 = datetime(2025,5,5,0,0,0,'TimeZone','UTC');
            t7 = t0 + minutes((0:(7*24)).' * 60);
            ev7 = commute.peak_events(t7, struct('tz',"Asia/Shanghai",'intervals',{{[7 9],[17 19]}}));
            testCase.verifyEqual(height(ev7), 14);
            t14 = t0 + minutes((0:(14*24)).' * 60);
            ev14 = commute.peak_events(t14, struct('tz',"Asia/Shanghai",'intervals',{{[7 9],[17 19]}}));
            testCase.verifyEqual(height(ev14), 28);
            testCase.verifyTrue(all(ismember(string(ev7.event_type), ["morning","evening"])));
        end
    end
end
