classdef focus_subsatellite_tracks_test < matlab.unittest.TestCase
    methods (Test)
        function test_tracks_shape(testCase)
            coe = struct('a', 7000e3, 'e', 0.001, 'i', deg2rad(80), 'RAAN', 0, 'argp', 0, 'M', 0);
            c.sats = repmat(struct('coe', coe), 2, 1);
            c.sats(2).coe.M = pi;
            c.epoch_utc = datetime(2025,1,1,0,0,0,'TimeZone','UTC');
            t = c.epoch_utc + minutes((0:2).');
            T = focus.subsatellite_tracks(c, t);
            testCase.verifyEqual(height(T), 6);
            testCase.verifyTrue(all(isfinite(T.lon_deg)));
            testCase.verifyTrue(all(isfinite(T.lat_deg)));
            testCase.verifyTrue(all(isfinite(T.altitude_km)));
        end
    end
end
