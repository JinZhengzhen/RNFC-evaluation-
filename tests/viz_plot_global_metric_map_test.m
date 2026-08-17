classdef viz_plot_global_metric_map_test < matlab.unittest.TestCase
    %VIZ_PLOT_GLOBAL_METRIC_MAP_TEST  Global metric map smoke tests.

    methods (Test)
        function test_regular_global_grid_smoke(testCase)
            grid = coverage.make_grid(coverage.load_region("global"), 30, 30, "latlon");
            metric = cos(grid.lat);
            ax = viz.plot_global_metric_map(grid, metric, struct( ...
                'title', "Smoke", 'colorbar_label', "value"));
            fig = ancestor(ax, 'figure');
            testCase.addTeardown(@() close(fig));
            testCase.verifyTrue(isgraphics(ax));
            testCase.verifyEqual(xlim(ax), [-180 180], 'AbsTol', 1e-12);
        end

        function test_metric_size_mismatch_errors(testCase)
            grid = coverage.make_grid(coverage.load_region("global"), 60, 60, "latlon");
            testCase.verifyError(@() viz.plot_global_metric_map(grid, ones(3,1), struct()), ...
                'TWRNFC:viz:InvalidInput');
        end
    end
end
