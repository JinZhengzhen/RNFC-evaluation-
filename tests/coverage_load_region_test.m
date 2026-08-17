classdef coverage_load_region_test < matlab.unittest.TestCase
    %COVERAGE_LOAD_REGION_TEST  Contract tests for coverage.load_region.

    methods (Test)
        function test_global(testCase)
            region = coverage.load_region("global");
            testCase.verifyEqual(region.type, "global");
            testCase.verifyEqual(region.lat_range, [-90, 90], 'AbsTol', 0);
        end

        function test_lat_band(testCase)
            region = coverage.load_region("lat_band:0_50");
            testCase.verifyEqual(region.type, "lat_band");
            testCase.verifyEqual(region.lat_range, [0, 50], 'AbsTol', 0);
        end

        function test_lat_band_reversed_errors(testCase)
            testCase.verifyError(@() coverage.load_region("lat_band:50_0"), ...
                'TWRNFC:coverage:InvalidRegionFormat');
        end

        function test_GBA_polygon(testCase)
            region = coverage.load_region("GBA");
            testCase.verifyEqual(region.type, "polygon");
            P = region.polygon;
            testCase.verifyEqual(size(P, 2), 2);
            testCase.verifyGreaterThanOrEqual(size(P, 1), 4);
            testCase.verifyEqual(P(1, :), P(end, :), 'AbsTol', 1e-9);
            testCase.verifyGreaterThanOrEqual(min(P(:, 1)), 109);
            testCase.verifyLessThanOrEqual(max(P(:, 1)), 116);
            testCase.verifyGreaterThanOrEqual(min(P(:, 2)), 21);
            testCase.verifyLessThanOrEqual(max(P(:, 2)), 24);
        end

        function test_CCEC_polygon(testCase)
            region = coverage.load_region("CCEC");
            testCase.verifyEqual(region.type, "polygon");
            testCase.verifyEqual(region.name, "China_Coastal_Corridor");
            P = region.polygon;
            testCase.verifyEqual(size(P, 2), 2);
            testCase.verifyGreaterThanOrEqual(size(P, 1), 8);
            testCase.verifyEqual(P(1, :), P(end, :), 'AbsTol', 1e-9);
            testCase.verifyLessThan(min(P(:, 1)), 110);
            testCase.verifyGreaterThan(max(P(:, 1)), 124);
            testCase.verifyLessThan(min(P(:, 2)), 22);
            testCase.verifyGreaterThan(max(P(:, 2)), 40);
        end

        function test_unknown_region(testCase)
            testCase.verifyError(@() coverage.load_region("Mars"), ...
                'TWRNFC:coverage:UnknownRegion');
        end
    end

end
