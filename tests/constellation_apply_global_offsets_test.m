classdef constellation_apply_global_offsets_test < matlab.unittest.TestCase
    methods (Test)
        function test_offsets_preserve_relative_geometry(testCase)
            c = local_constellation();
            c2 = constellation.apply_global_offsets(c, 30, 45);
            testCase.verifyEqual(numel(c2.sats), numel(c.sats));
            testCase.verifyEqual(c2.sats(1).coe.a, c.sats(1).coe.a);
            d0 = mod(c.sats(2).coe.RAAN - c.sats(1).coe.RAAN, 2*pi);
            d1 = mod(c2.sats(2).coe.RAAN - c2.sats(1).coe.RAAN, 2*pi);
            testCase.verifyEqual(d1, d0, 'AbsTol', 1e-12);
            m0 = mod(c.sats(2).coe.M - c.sats(1).coe.M, 2*pi);
            m1 = mod(c2.sats(2).coe.M - c2.sats(1).coe.M, 2*pi);
            testCase.verifyEqual(m1, m0, 'AbsTol', 1e-12);
        end
    end
end

function c = local_constellation()
coe = struct('a', 7000e3, 'e', 0.001, 'i', deg2rad(80), 'RAAN', 0, 'argp', 0, 'M', 0);
c.sats = repmat(struct('coe', coe), 2, 1);
c.sats(2).coe.RAAN = deg2rad(40);
c.sats(2).coe.M = deg2rad(120);
c.epoch_utc = datetime(2025,1,1,0,0,0,'TimeZone','UTC');
end
