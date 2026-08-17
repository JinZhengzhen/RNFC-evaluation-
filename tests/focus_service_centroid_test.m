classdef focus_service_centroid_test < matlab.unittest.TestCase
    methods (Test)
        function test_weighted_centroid(testCase)
            grid.lat = deg2rad([0; 0; 10]);
            grid.lon = deg2rad([100; 110; 120]);
            t = datetime(2025,1,1,0,0,0,'TimeZone','UTC') + minutes((0:1).');
            W = [10 0; 0 0; 0 5];
            C = focus.service_centroid(grid, W, t);
            testCase.verifyEqual(C.centroid_lon_deg(1), 100, 'AbsTol', 1e-9);
            testCase.verifyEqual(C.centroid_lat_deg(1), 0, 'AbsTol', 1e-9);
            testCase.verifyEqual(C.centroid_lon_deg(2), 120, 'AbsTol', 1e-9);
            testCase.verifyEqual(C.centroid_lat_deg(2), 10, 'AbsTol', 1e-9);
        end

        function test_zero_weights_are_nan(testCase)
            grid.lat = deg2rad([0; 1]);
            grid.lon = deg2rad([100; 101]);
            t = datetime(2025,1,1,0,0,0,'TimeZone','UTC') + minutes((0:1).');
            C = focus.service_centroid(grid, zeros(2,2), t);
            testCase.verifyFalse(any(C.valid));
            testCase.verifyTrue(all(isnan(C.centroid_lon_deg)));
        end
    end
end
