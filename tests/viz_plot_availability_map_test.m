classdef viz_plot_availability_map_test < matlab.unittest.TestCase
    %VIZ_PLOT_AVAILABILITY_MAP_TEST

    methods (Test)
        function test_smoke(testCase)
            grid = coverage.make_grid(coverage.load_region("lat_band:0_25"), 8, 8, "latlon");
            avail = min(1, max(0, 0.5 + 0.1 * randn(numel(grid.lat), 1)));
            f = figure('Visible', 'off');
            testCase.addTeardown(@() close(f));
            viz.plot_availability_map(grid, avail, struct('title', 'Avail smoke', 'theme', 'paper'));
            testCase.verifyTrue(isgraphics(gca));
        end

        function test_size_mismatch_errors(testCase)
            grid = coverage.make_grid(coverage.load_region("lat_band:0_10"), 5, 5, "latlon");
            testCase.verifyError( ...
                @() viz.plot_availability_map(grid, [0.1; 0.2], struct()), ...
                'TWRNFC:viz:InvalidInput');
        end
    end

end
