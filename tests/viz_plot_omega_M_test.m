classdef viz_plot_omega_M_test < matlab.unittest.TestCase
    %VIZ_PLOT_OMEGA_M_TEST  Smoke + invalid input (He 2025 Fig. 8 style).

    methods (Test)
        function test_smoke_fig8_style(testCase)
            p = struct( ...
                'Ns', 10, 'Np', 11, 'Nd', 6, 'NOmega', 8, 'Fn', 2, 'Fd', 5, 'Fh', 3, ...
                'eta', [1, 2], 'k_shift', 3);
            opts = struct('show_lines', true, 'label_planes', false, 'save_path', "", 'style', 'paper');
            f = figure('Visible', 'off');
            testCase.addTeardown(@() close(f));
            viz.plot_omega_M(p, opts);
            testCase.verifyTrue(isgraphics(gca));
        end

        function test_bad_params_errors(testCase)
            p = struct('Ns', 10);
            testCase.verifyError(@() viz.plot_omega_M(p, struct()), 'TWRNFC:rnfc:InvalidInput');
        end
    end

end
