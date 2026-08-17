classdef tempwin_integration_RNFC_test < matlab.unittest.TestCase
    %TEMPWIN_INTEGRATION_RNFC_TEST  89/6 RGT @ 80°, GBA, dual peak vs full timeline.

    methods (Test)
        function test_windowed_MRT_smaller_than_unwindowed(testCase)
            a = orbit.rgt_semi_major_axis(89, 6, deg2rad(80));
            params = struct( ...
                'Ns', 10, 'Np', 11, 'Nd', 6, 'NOmega', 8, ...
                'Fn', 2, 'Fd', 5, 'Fh', 3, ...
                'eta', [1, 2], 'k_shift', 3);
            orbit_common = struct('a', a, 'e', 0.001, 'i', deg2rad(80), 'argp', 0);
            c = rnfc.params_to_constellation(params, orbit_common);
            c.epoch_utc = datetime(2026, 4, 26, 0, 0, 0, 'TimeZone', 'UTC');

            region = coverage.load_region("gba");
            grid = coverage.make_grid(region, 0.35, 0.35, "latlon");
            dt = minutes(4);
            dur = days(2);
            nstep = round(dur / dt);
            t_arr = c.epoch_utc + dt * (0:nstep - 1).';

            o = struct( ...
                'min_elevation_deg', 10, ...
                'sensor_half_angle_deg', 60, ...
                'use_RGT_periodicity', true, ...
                'Np', 89, ...
                'Nd', 6, ...
                'precision', "single");

            acc = coverage.compute_access(c, grid, t_arr, o);

            peak = struct('type', 'daily', 'intervals', [], 'tz', "Asia/Shanghai");
            peak.intervals = {[7, 9], [17, 19]};
            mask = tempwin.define_window(peak, t_arr, struct());

            m_w = tempwin.windowed_MRT(acc, mask, t_arr, struct('mode', 'cut'));
            m_u = tempwin.windowed_MRT(acc, true(numel(t_arr), 1), t_arr, struct('mode', 'cut'));

            testCase.verifyLessThan(mean(m_w), mean(m_u));
            r = mean(m_w) / mean(m_u);
            testCase.verifyLessThan(r, 1);
        end
    end
end
