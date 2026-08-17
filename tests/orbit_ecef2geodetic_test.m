classdef orbit_ecef2geodetic_test < matlab.unittest.TestCase
    %ORBIT_ECEF2GEODETIC_TEST Unit tests for orbit.ecef2geodetic.

    methods (Test)
        function test_beijing_roundtrip(testCase)
            A_WGS84 = 6378137.0;
            F_WGS84 = 1 / 298.257223563;
            E_SQ = F_WGS84 * (2 - F_WGS84);

            lat0 = deg2rad(39.9087);
            lon0 = deg2rad(116.3975);
            alt0 = 50;
            N0 = A_WGS84 / sqrt(1 - E_SQ * sin(lat0)^2);
            x0 = (N0 + alt0) * cos(lat0) * cos(lon0);
            y0 = (N0 + alt0) * cos(lat0) * sin(lon0);
            z0 = (N0 * (1 - E_SQ) + alt0) * sin(lat0);
            r_ecef = [x0; y0; z0];

            llh = orbit.ecef2geodetic(r_ecef);
            testCase.verifyEqual(llh(1), lat0, 'AbsTol', 1e-9);
            testCase.verifyEqual(llh(2), lon0, 'AbsTol', 1e-9);
            testCase.verifyEqual(llh(3), alt0, 'AbsTol', 1e-3);
        end

        function test_equator_sea_level(testCase)
            r_ecef = [6378137; 0; 0];
            llh = orbit.ecef2geodetic(r_ecef);
            testCase.verifyEqual(llh(1), 0, 'AbsTol', 1e-9);
            testCase.verifyEqual(llh(2), 0, 'AbsTol', 1e-9);
            testCase.verifyEqual(llh(3), 0, 'AbsTol', 1e-6);
        end

        function test_north_pole_sea_level(testCase)
            r_ecef = [0; 0; 6356752.3142];
            llh = orbit.ecef2geodetic(r_ecef);
            testCase.verifyEqual(llh(1), pi/2, 'AbsTol', 1e-9);
            testCase.verifyEqual(llh(2), 0, 'AbsTol', 1e-9);
            testCase.verifyEqual(llh(3), 0, 'AbsTol', 1e-3);
        end

        function test_leo_integration_batch(testCase)
            mu = 3.986004418e14;
            rng(42);
            N = 100;
            coe = struct();
            coe.a = 7e6 + (1e7 - 7e6) * rand(N, 1);
            coe.e = 0.001 + 0.05 * rand(N, 1);
            coe.i = pi * rand(N, 1);
            coe.RAAN = 2 * pi * rand(N, 1);
            coe.argp = 2 * pi * rand(N, 1);
            coe.M = 2 * pi * rand(N, 1);
            [r_eci, ~] = orbit.kep2cart(coe, mu);
            t_utc = datetime(2025, 4, 26, 12, 0, 0, 'TimeZone', 'UTC');
            R = orbit.eci2ecef_matrix(t_utc);
            r_ecef = pagemtimes(R, reshape(r_eci, 3, 1, N));
            r_ecef = reshape(r_ecef, 3, N);
            llh = orbit.ecef2geodetic(r_ecef);

            testCase.verifyTrue(all(llh(1, :) >= -pi/2 & llh(1, :) <= pi/2));
            testCase.verifyTrue(all(llh(2, :) > -pi & llh(2, :) <= pi));
            testCase.verifyTrue(all(llh(3, :) > 600e3));
            testCase.verifyTrue(all(llh(3, :) < 4000e3));
            testCase.verifyTrue(all(isfinite(llh(:))));
        end


        function test_high_latitude_stability(testCase)
            r_ecef = [1; 0; 6356752.3142];
            llh = orbit.ecef2geodetic(r_ecef);
            testCase.verifyLessThan(abs(llh(1) - pi/2), 1e-6);
            testCase.verifyLessThan(abs(llh(3)), 1.0);
            testCase.verifyTrue(all(isfinite(llh(:))));
        end

        function test_vectorization_shape(testCase)
            rng(42);
            r_ecef = [randn(2, 50) * 1e5; 6378137 + randn(1, 50) * 1e3];
            llh = orbit.ecef2geodetic(r_ecef);
            testCase.verifySize(llh, [3 50]);
            testCase.verifyTrue(all(llh(1, :) >= -pi/2 & llh(1, :) <= pi/2));
        end

        function test_boundary_and_exceptions(testCase)
            testCase.verifyError(@() orbit.ecef2geodetic([0; 0; 0]), ...
                'TWRNFC:orbit:InvalidState');
            testCase.verifyError(@() orbit.ecef2geodetic([NaN; 0; 0]), ...
                'TWRNFC:orbit:InvalidState');
            testCase.verifyError(@() orbit.ecef2geodetic([Inf; 0; 0]), ...
                'TWRNFC:orbit:InvalidState');
            testCase.verifyError(@() orbit.ecef2geodetic([1e9 + 1; 0; 0]), ...
                'TWRNFC:orbit:InvalidState');
        end
    end

    % Test 5 (IGS ALGO) omitted: reference values not verified in repo.

end
