classdef orbit_rgt_lattice_test < matlab.unittest.TestCase
    methods (Test)
        function test_valid_lattice_bounds_and_coprime(testCase)
            T = orbit.rgt_lattice(struct('Nd_range', 1:6, 'altitude_km_bounds', [300 1500], 'inclination_deg', 80));
            testCase.verifyFalse(isempty(T));
            testCase.verifyTrue(all(T.valid));
            testCase.verifyGreaterThanOrEqual(min(T.altitude_km), 300);
            testCase.verifyLessThanOrEqual(max(T.altitude_km), 1500);
            for k = 1:height(T)
                testCase.verifyEqual(gcd(T.Np(k), T.Nd(k)), 1);
            end
        end

        function test_daily_and_reference_candidates(testCase)
            T = orbit.rgt_lattice('Nd_range', 1:6, 'altitude_km_bounds', [300 1500], 'inclination_deg', 80);
            testCase.verifyTrue(any(T.Nd == 1 & abs(T.repeat_days - 1) < 1e-12));
            testCase.verifyTrue(any(T.Np == 89 & T.Nd == 6), '89/6 should be present for the default LEO band.');
        end
    end
end
