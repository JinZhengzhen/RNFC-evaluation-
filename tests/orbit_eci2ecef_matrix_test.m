classdef orbit_eci2ecef_matrix_test < matlab.unittest.TestCase
    %ORBIT_ECI2ECEF_MATRIX_TEST Unit tests for orbit.eci2ecef_matrix.

    methods (Test)
        function test_j2000_epoch_properties(testCase)
            t_utc = datetime(2000, 1, 1, 12, 0, 0, 'TimeZone', 'UTC');
            R = orbit.eci2ecef_matrix(t_utc);
            R = R(:, :, 1);
            testCase.verifyEqual(det(R), 1, 'AbsTol', 1e-9);
            testCase.verifyEqual(R * R.', eye(3), 'AbsTol', 1e-9);
            testCase.verifyEqual(R(3, 3), 1, 'AbsTol', 1e-9);
            angle = mod(atan2(R(1, 2), R(1, 1)), 2 * pi);
            expected = 4.89497;
            testCase.verifyLessThan(abs(angle - expected), 1e-3);
        end

        function test_rotation_matrix_properties(testCase)
            rng(7);
            t0 = datetime(2020, 1, 1, 0, 0, 0, 'TimeZone', 'UTC');
            t1 = datetime(2030, 1, 1, 0, 0, 0, 'TimeZone', 'UTC');
            t_rand = t0 + seconds(randi([0, seconds(t1 - t0)], 100, 1));
            R = orbit.eci2ecef_matrix(t_rand);
            for k = 1:size(R, 3)
                Rk = R(:, :, k);
                testCase.verifyEqual(det(Rk), 1, 'AbsTol', 1e-12);
                testCase.verifyEqual(Rk * Rk.', eye(3), 'AbsTol', 1e-12);
            end
        end

        function test_sidereal_day_rotation(testCase)
            t1 = datetime(2025, 4, 26, 0, 0, 0, 'TimeZone', 'UTC');
            t2 = t1 + seconds(86164.0905);
            R1 = orbit.eci2ecef_matrix(t1);
            R2 = orbit.eci2ecef_matrix(t2);
            ang1 = atan2(-R1(1, 2, 1), R1(1, 1, 1));
            ang2 = atan2(-R2(1, 2, 1), R2(1, 1, 1));
            diff = mod(ang2 - ang1, 2 * pi);
            testCase.verifyLessThan(diff, 1e-3);
        end

        function test_solar_vs_sidereal_day(testCase)
            t1 = datetime(2025, 4, 26, 0, 0, 0, 'TimeZone', 'UTC');
            t_sid = t1 + seconds(86164.0905);
            t_sol = t1 + seconds(86400);
            R1 = orbit.eci2ecef_matrix(t1);
            R_sid = orbit.eci2ecef_matrix(t_sid);
            R_sol = orbit.eci2ecef_matrix(t_sol);
            ang1 = atan2(-R1(1, 2, 1), R1(1, 1, 1));
            ang_sid = atan2(-R_sid(1, 2, 1), R_sid(1, 1, 1));
            ang_sol = atan2(-R_sol(1, 2, 1), R_sol(1, 1, 1));
            diff_sid = angle_diff(ang_sid, ang1);
            diff_sol = angle_diff(ang_sol, ang1);
            expected_sol = 2 * pi / 365.25;
            testCase.verifyLessThan(abs(diff_sid), 1e-3);
            testCase.verifyEqual(abs(diff_sol), expected_sol, 'AbsTol', 1e-3);
        end

        function test_vectorized_shape(testCase)
            t0 = datetime(2025, 4, 26, 0, 0, 0, 'TimeZone', 'UTC');
            t_utc = t0 + minutes(0:59).';
            R = orbit.eci2ecef_matrix(t_utc);
            testCase.verifySize(R, [3 3 60]);
            for k = 1:size(R, 3)
                Rk = R(:, :, k);
                testCase.verifyEqual(det(Rk), 1, 'AbsTol', 1e-12);
                testCase.verifyEqual(Rk * Rk.', eye(3), 'AbsTol', 1e-12);
            end
        end

        function test_polar_motion_toggle(testCase)
            t_utc = datetime(2025, 4, 26, 12, 0, 0, 'TimeZone', 'UTC');
            R0 = orbit.eci2ecef_matrix(t_utc, 'include_polar_motion', false);
            R1 = orbit.eci2ecef_matrix(t_utc, 'include_polar_motion', true, ...
                'xp_arcsec', 0, 'yp_arcsec', 0);
            testCase.verifyLessThan(norm(R0(:, :, 1) - R1(:, :, 1), 'fro'), 1e-15);
        end

        function test_round_trip_kep2cart(testCase)
            mu = 3.986004418e14;
            coe = struct('a', 7000000, 'e', 0.001, 'i', deg2rad(45), ...
                'RAAN', 0, 'argp', 0, 'M', 0);
            t_utc = datetime(2025, 4, 26, 12, 0, 0, 'TimeZone', 'UTC');
            [r_eci, ~] = orbit.kep2cart(coe, mu);
            R = orbit.eci2ecef_matrix(t_utc);
            r_ecef = R(:, :, 1) * r_eci;
            testCase.verifyEqual(norm(r_ecef), norm(r_eci), 'AbsTol', 1e-6);
            testCase.verifyLessThan(abs(r_ecef(3) - r_eci(3)), 2e4);
        end

        function test_boundary_and_exceptions(testCase)
            testCase.verifyError(@() orbit.eci2ecef_matrix(0), 'TWRNFC:orbit:InvalidTime');
            t_sh = datetime(2025, 4, 26, 0, 0, 0, 'TimeZone', 'Asia/Shanghai');
            testCase.verifyError(@() orbit.eci2ecef_matrix(t_sh), 'TWRNFC:orbit:InvalidTime');
            t_na = datetime(2025, 4, 26, 0, 0, 0);
            testCase.verifyError(@() orbit.eci2ecef_matrix(t_na), 'TWRNFC:orbit:InvalidTime');
            t_bad = datetime(NaT, 'TimeZone', 'UTC');
            testCase.verifyError(@() orbit.eci2ecef_matrix(t_bad), 'TWRNFC:orbit:InvalidTime');
            t_utc = datetime(2025, 4, 26, 0, 0, 0, 'TimeZone', 'UTC');
            testCase.verifyError(@() orbit.eci2ecef_matrix(t_utc, 'dUT1_sec', 2), ...
                'TWRNFC:orbit:InvalidTime');
            testCase.verifyError(@() orbit.eci2ecef_matrix(t_utc, 'xp_arcsec', 5), ...
                'TWRNFC:orbit:InvalidTime');
        end
    end

end

function d = angle_diff(a, b)
d = mod(a - b + pi, 2 * pi) - pi;
end
