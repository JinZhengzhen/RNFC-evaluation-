classdef tempwin_windowed_MRT_test < matlab.unittest.TestCase
    %TEMPWIN_WINDOWED_MRT_TEST  cut / span windowed MRT.

    methods (Test)
        function test_cut_one_hour_gap(testCase)
            Nt = 24;
            t_arr = datetime(2025, 6, 1, 0, 0, 0, 'TimeZone', 'UTC') + hours((0:Nt - 1).');
            vis = false(1, 1, Nt);
            for k = 1:Nt
                vis(1, 1, k) = logical(mod(k, 2) == 1);
            end
            acc = struct('visible', vis, 't_arr', t_arr, 'meta', struct());
            mask = true(Nt, 1);
            m = tempwin.windowed_MRT(acc, mask, t_arr, struct('mode', 'cut'));
            testCase.verifySize(m, [1, 1]);
            testCase.verifyEqual(m(1), 3600, 'AbsTol', 1e-6);
        end

        function test_span_intersects_peak_large_gap(testCase)
            Nt = 30;
            t_arr = datetime(2025, 6, 10, 0, 0, 0, 'TimeZone', 'UTC') + hours((0:Nt - 1).');
            vis = false(1, 1, Nt);
            vis(1, 1, 1) = true;
            vis(1, 1, 25) = true;
            acc = struct('visible', vis, 't_arr', t_arr, 'meta', struct());
            mask = true(Nt, 1);
            wspec = struct('type', 'daily', 'intervals', [], 'tz', "UTC");
            wspec.intervals = {[7, 22]};
            m = tempwin.windowed_MRT(acc, mask, t_arr, struct('mode', 'span', 'window_spec', wspec));
            testCase.verifyGreaterThan(m(1), 20 * 3600);
        end

        function test_daily_peak_cut_vs_full_timeline(testCase)
            Nt = 48;
            t_arr = datetime(2025, 4, 26, 0, 0, 0, 'TimeZone', 'UTC') + hours((0:Nt - 1).');
            vis = false(1, 1, Nt);
            for k = 1:Nt
                vis(1, 1, k) = logical(mod(k, 2) == 1);
            end
            acc = struct('visible', vis, 't_arr', t_arr, 'meta', struct());
            peak = struct('type', 'daily', 'intervals', [], 'tz', "Asia/Shanghai");
            peak.intervals = {[7, 9], [17, 19]};
            mask_p = tempwin.define_window(peak, t_arr, struct());
            m_peak = tempwin.windowed_MRT(acc, mask_p, t_arr, struct('mode', 'cut'));
            m_all = tempwin.windowed_MRT(acc, true(Nt, 1), t_arr, struct('mode', 'cut'));
            testCase.verifyLessThanOrEqual(m_peak(1), m_all(1) + 1e-6);
        end
    end
end
