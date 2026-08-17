classdef orbit_J2_mean_motion_correction_test < matlab.unittest.TestCase
    %ORBIT_J2_MEAN_MOTION_CORRECTION_TEST Unit tests for orbit.J2_mean_motion_correction.

    methods (Test)
        function test_iss_leo(testCase)
            MU_EARTH = 3.986004418e14; % m^3/s^2, WGS84
            R_E = 6378137.0; % m, WGS84
            J2_COEFF = 1.082626683e-3; % WGS84

            a = 6783137;
            e = 0.0006;
            i_inc = deg2rad(51.6);

            n = sqrt(MU_EARTH / a^3); % Vallado §9.6.1, Eq. (9-38)
            p = a * (1 - e^2); % Vallado §9.6.1, Eq. (9-38)
            d_exp = 1.5 * n * J2_COEFF * (R_E / p)^2 * sqrt(1 - e^2) * ...
                (1 - 1.5 * sin(i_inc)^2); % Vallado §9.6.1, Eq. (9-38)

            d_act = orbit.J2_mean_motion_correction(a, e, i_inc);
            testCase.verifyEqual(d_act, d_exp, 'AbsTol', 1e-9);
        end

        function test_magic_inclination_zero(testCase)
            a = 7000000;
            e = 0.001;
            i_magic = asin(sqrt(2/3));
            d_act = orbit.J2_mean_motion_correction(a, e, i_magic);
            testCase.verifyEqual(d_act, 0, 'AbsTol', 1e-12);
        end

        function test_polar_negative(testCase)
            MU_EARTH = 3.986004418e14; % m^3/s^2, WGS84
            R_E = 6378137.0; % m, WGS84
            J2_COEFF = 1.082626683e-3; % WGS84

            a = 7000000;
            e = 0.01;
            i_inc = pi/2;

            n = sqrt(MU_EARTH / a^3); % Vallado §9.6.1, Eq. (9-38)
            p = a * (1 - e^2); % Vallado §9.6.1, Eq. (9-38)
            d_exp = 1.5 * n * J2_COEFF * (R_E / p)^2 * sqrt(1 - e^2) * ...
                (1 - 1.5 * sin(i_inc)^2); % Vallado §9.6.1, Eq. (9-38)

            d_act = orbit.J2_mean_motion_correction(a, e, i_inc);
            testCase.verifyEqual(d_act, d_exp, 'AbsTol', 1e-9);
        end

        function test_inclination_symmetry(testCase)
            % J2_mean_motion_correction is symmetric in i (sin^2), unlike J2_node_rate.
            a = 7000000;
            e = 0.01;
            d1 = orbit.J2_mean_motion_correction(a, e, deg2rad(45));
            d2 = orbit.J2_mean_motion_correction(a, e, deg2rad(135));
            testCase.verifyEqual(d1 - d2, 0, 'AbsTol', 1e-15);
        end

        function test_eccentricity_factor_ratio(testCase)
            a = 7000000;
            i_inc = deg2rad(60);
            d0 = orbit.J2_mean_motion_correction(a, 0, i_inc);
            d1 = orbit.J2_mean_motion_correction(a, 0.5, i_inc);
            ratio = d1 / d0;

            ratio_exp = sqrt(0.75) / 0.5625;
            testCase.verifyEqual(ratio, ratio_exp, 'RelTol', 1e-6);
        end

        function test_vectorization_batch(testCase)
            a = [6783137; 7000000; 7000000; 42164172];
            e = [0.0006; 0.001; 0.01; 0];
            i_inc = [deg2rad(51.6); asin(sqrt(2/3)); pi/2; 0];
            d = orbit.J2_mean_motion_correction(a, e, i_inc);

            testCase.verifySize(d, [4 1]);
            d1 = orbit.J2_mean_motion_correction(a(1), e(1), i_inc(1));
            d2 = orbit.J2_mean_motion_correction(a(2), e(2), i_inc(2));
            d3 = orbit.J2_mean_motion_correction(a(3), e(3), i_inc(3));
            testCase.verifyEqual(d(1), d1, 'AbsTol', 0);
            testCase.verifyEqual(d(2), d2, 'AbsTol', 0);
            testCase.verifyEqual(d(3), d3, 'AbsTol', 0);
            testCase.verifyGreaterThan(d(4), 0);
        end

        function test_boundary_invalid_inputs(testCase)
            R_E = 6378137.0;
            testCase.verifyError(@() orbit.J2_mean_motion_correction(R_E - 1, 0.01, 0.2), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.J2_mean_motion_correction(7000000, -0.1, 0.2), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.J2_mean_motion_correction(7000000, 1.0, 0.2), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.J2_mean_motion_correction(7000000, 0.1, -0.1), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.J2_mean_motion_correction(7000000, 0.1, pi + 0.1), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.J2_mean_motion_correction([7000000; 7100000], [0.01; 0.02; 0.03], [0.1; 0.2]), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.J2_mean_motion_correction([7000000; NaN], [0.01; 0.02], [0.1; 0.2]), ...
                'TWRNFC:orbit:InvalidElement');
        end

        function test_cross_consistency_ratio(testCase)
            a = 6783137;
            e = 0.0006;
            i_inc = deg2rad(51.6);

            dOmega = orbit.J2_node_rate(a, e, i_inc);
            dM = orbit.J2_mean_motion_correction(a, e, i_inc);
            ratio = dM / dOmega;
            ratio_exp = -sqrt(1 - e^2) * (1 - 1.5 * sin(i_inc)^2) / cos(i_inc);
            testCase.verifyEqual(ratio, ratio_exp, 'AbsTol', 1e-12);
        end
    end

end
