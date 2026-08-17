classdef tempwin_define_window_test < matlab.unittest.TestCase
    %TEMPWIN_DEFINE_WINDOW_TEST  Demand masks: dual peak, midnight wrap.

    methods (Test)
        function test_BJT_dual_peak_fraction(testCase)
            spec = struct('type', 'daily', 'intervals', [], 'tz', "Asia/Shanghai");
            spec.intervals = {[7, 9], [17, 19]};
            t_arr = datetime(2025, 4, 26, 0, 0, 0, 'TimeZone', 'UTC') + hours((0:23).');
            win = tempwin.define_window(spec, t_arr, struct());
            expv = false(24, 1);
            for k = 1:24
                tl = datetime(t_arr(k), 'TimeZone', 'UTC');
                tl.TimeZone = 'Asia/Shanghai';
                h = (hour(tl) * 3600 + minute(tl) * 60 + second(tl)) / 3600;
                expv(k) = hour_in_intervals_ut({[7, 9], [17, 19]}, h);
            end
            testCase.verifyEqual(win, expv);
            frac = mean(win);
            testCase.verifyGreaterThan(frac, 0.12);
            testCase.verifyLessThan(frac, 0.22);
        end

        function test_cross_midnight_wrap(testCase)
            spec = struct('type', 'daily', 'intervals', [], 'tz', "Asia/Shanghai");
            spec.intervals = {[22, 2]};
            t_arr = datetime(2025, 5, 1, 0, 0, 0, 'TimeZone', 'UTC') + hours((0:23).');
            win = tempwin.define_window(spec, t_arr, struct());
            for k = 1:24
                tl = datetime(t_arr(k), 'TimeZone', 'UTC');
                tl.TimeZone = 'Asia/Shanghai';
                h = (hour(tl) * 3600 + minute(tl) * 60 + second(tl)) / 3600;
                if (h >= 22 && h < 24) || (h >= 0 && h < 2)
                    testCase.verifyTrue(win(k));
                elseif h >= 2 && h < 22
                    testCase.verifyFalse(win(k));
                end
            end
        end
    end
end

function hit = hour_in_intervals_ut(intervals, h)

hit = false;
for j = 1:numel(intervals)
    iv = intervals{j};
    a = iv(1);
    b = iv(2);
    if a <= b
        hit = hit || (h >= a && h < b);
    else
        hit = hit || (h >= a && h < 24) || (h >= 0 && h < b);
    end
end

end
