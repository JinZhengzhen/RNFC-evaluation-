classdef viz_plot_groundtrack_test < matlab.unittest.TestCase
    %VIZ_PLOT_GROUNDTRACK_TEST  Smoke ground-track plot.

    methods (Test)
        function test_smoke_2d(testCase)
            p = struct( ...
                'Ns', 10, 'Np', 11, 'Nd', 6, 'NOmega', 8, 'Fn', 2, 'Fd', 5, 'Fh', 3, ...
                'eta', [1, 2], 'k_shift', 3);
            a = orbit.rgt_semi_major_axis(11, 6, deg2rad(80));
            oc = struct('a', a, 'e', 0.001, 'i', deg2rad(80), 'argp', 0);
            c = rnfc.params_to_constellation(p, oc);
            c.epoch_utc = datetime(2025, 6, 1, 0, 0, 0, 'TimeZone', 'UTC');
            t_arr = c.epoch_utc + minutes((0:10:120).');
            f = figure('Visible', 'off');
            testCase.addTeardown(@() close(f));
            viz.plot_groundtrack(c, t_arr, struct('style', '2d', 'nsat_sample', 3, 'theme', 'paper'));
            testCase.verifyTrue(isgraphics(gca));
        end

        function test_empty_sats_errors(testCase)
            c = struct('sats', struct.empty(1, 0), 'epoch_utc', datetime(2025, 1, 1, 'TimeZone', 'UTC'));
            t = datetime(2025, 1, 1, 'TimeZone', 'UTC');
            testCase.verifyError(@() viz.plot_groundtrack(c, t, struct()), 'TWRNFC:viz:InvalidInput');
        end
    end

end
