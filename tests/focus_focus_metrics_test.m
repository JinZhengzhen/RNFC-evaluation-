classdef focus_focus_metrics_test < matlab.unittest.TestCase
    methods (Test)
        function test_focus_metrics_inside_region(testCase)
            t0 = datetime(2025,5,5,0,0,0,'TimeZone','UTC');
            t = t0 + minutes((0:24).' * 60);
            ev = commute.peak_events(t, struct('tz',"Asia/Shanghai",'intervals',{{[7 9],[17 19]}}));
            C = table(t, repmat(113, numel(t), 1), repmat(23, numel(t), 1), ones(numel(t),1), true(numel(t),1), ...
                'VariableNames', {'t_utc','centroid_lon_deg','centroid_lat_deg','weight_sum','valid'});
            region = coverage.load_region("China_Coastal_Corridor");
            M = focus.focus_metrics(C, region, ev, struct('buffer_km', 0));
            testCase.verifyEqual(height(M), 2);
            testCase.verifyTrue(all(M.centroid_inside_region_buffer));
            testCase.verifyEqual(M.focus_hit_rate(1), 1, 'AbsTol', 1e-12);
        end
    end
end
