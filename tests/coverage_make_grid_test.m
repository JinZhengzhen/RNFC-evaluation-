classdef coverage_make_grid_test < matlab.unittest.TestCase
    %COVERAGE_MAKE_GRID_TEST  Contract and analytic tests for coverage.make_grid.

    properties (Constant)
        R_E = 6378137.0 % m, WGS-84; matches orbit module convention
    end

    methods (Test)
        function test_lat_band_latlon_count_full_lon(testCase)
            region = coverage.load_region("lat_band:0_50");
            grid = coverage.make_grid(region, 10, 20, "latlon");
            latDeg = (0:10:50).';
            lonDeg = (0:20:(360 - 20)).';
            testCase.verifyEqual(numel(latDeg), 6);
            testCase.verifyEqual(numel(lonDeg), 18);
            testCase.verifyEqual(numel(grid.lat), 6 * 18, 'AbsTol', 0);
        end

        function test_GBA_latlon_matches_inpolygon_enumeration(testCase)
            region = coverage.load_region("GBA");
            dlat = 0.1;
            dlon = 0.1;
            poly = region.polygon;
            lat_deg = (min(poly(:, 2)):dlat:max(poly(:, 2))).';
            lon_deg = (min(poly(:, 1)):dlon:max(poly(:, 1))).';
            [LON, LAT] = meshgrid(lon_deg, lat_deg);
            expected = nnz(inpolygon(LON(:), LAT(:), poly(:, 1), poly(:, 2)));
            grid = coverage.make_grid(region, dlat, dlon, "latlon");
            testCase.verifyEqual(numel(grid.lat), expected, 'AbsTol', 0);
        end

        function test_global_fibonacci_count_resolution(testCase)
            region = coverage.load_region("global");
            d = 1;
            dlr = deg2rad(d);
            Nexp = max(4, round(4 * pi * testCase.R_E^2 / (testCase.R_E^2 * dlr * dlr)));
            grid = coverage.make_grid(region, d, d, "fibonacci");
            testCase.verifyEqual(numel(grid.lat), Nexp, 'AbsTol', 0);
        end

        function test_lat_band_weight_sum_near_analytic_area(testCase)
            region = coverage.load_region("lat_band:-10_35");
            grid = coverage.make_grid(region, 2, 2, "latlon");
            phi1 = deg2rad(region.lat_range(1));
            phi2 = deg2rad(region.lat_range(2));
            A = 2 * pi * testCase.R_E^2 * (sin(phi2) - sin(phi1));
            s = sum(grid.weights);
            testCase.verifyEqual(s, A, 'RelTol', 0.03, 'AbsTol', 1e6);
        end

        function test_invalid_mode_errors(testCase)
            region = coverage.load_region("global");
            testCase.verifyError(@() coverage.make_grid(region, 1, 1, "cell"), ...
                'TWRNFC:coverage:InvalidInput');
        end

        function test_region_missing_type_errors(testCase)
            bad = struct('lat', 0);
            testCase.verifyError(@() coverage.make_grid(bad, 1, 1, "latlon"), ...
                'TWRNFC:coverage:InvalidInput');
        end

        function test_dlon_not_divisor_of_360_errors(testCase)
            region = coverage.load_region("lat_band:0_10");
            testCase.verifyError(@() coverage.make_grid(region, 1, 7, "latlon"), ...
                'TWRNFC:coverage:InvalidInput');
        end
    end
end
