classdef viz_plot_region_coverage_test < matlab.unittest.TestCase
    %VIZ_PLOT_REGION_COVERAGE_TEST  Regional visibility heatmap.

    methods (Test)
        function test_smoke(testCase)
            region = "lat_band:0_50";
            grid = coverage.make_grid(coverage.load_region(region), 6, 6, "latlon");
            Ngrid = numel(grid.lat);
            Nsat = 4;
            Nt = 5;
            accessTab = struct( ...
                'visible', rand(Ngrid, Nsat, Nt) > 0.35, ...
                't_arr', datetime(2025, 1, 1, 'TimeZone', 'UTC') + hours((0:Nt - 1).'));
            f = figure('Visible', 'off');
            testCase.addTeardown(@() close(f));
            opts = struct('grid', grid, 'theme', 'paper');
            viz.plot_region_coverage(region, accessTab, 2, opts);
            testCase.verifyTrue(isgraphics(gca));
        end

        function test_tk_oob_errors(testCase)
            region = "lat_band:0_30";
            grid = coverage.make_grid(coverage.load_region(region), 10, 10, "latlon");
            N = numel(grid.lat);
            acc = struct('visible', true(N, 2, 2), 't_arr', datetime(2025, 1, 1, 'TimeZone', 'UTC'));
            testCase.verifyError(@() viz.plot_region_coverage(region, acc, 9), 'TWRNFC:viz:InvalidInput');
        end
    end

end
