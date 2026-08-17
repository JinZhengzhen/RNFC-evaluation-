classdef orbit_J2_argp_rate_test < matlab.unittest.TestCase
    %ORBIT_J2_ARGP_RATE_TEST Unit tests for orbit.J2_argp_rate.

    methods (Test)
        function test_critical_inclination_primary(testCase)
            % Critical inclination i = acos(1/√5) yields 5cos²i − 1 = 0 exactly
            % in IEEE 754 (modulo trig roundoff). Molniya/Tundra orbits exploit
            % this to freeze argument of perigee, keeping apogee dwell at fixed
            % geographic latitude.
            a = 7e6;
            e = 0.001;
            i_inc = acos(1 / sqrt(5));
            d_act = orbit.J2_argp_rate(a, e, i_inc);
            testCase.verifyEqual(d_act, 0, 'AbsTol', 1e-15);
        end

        function test_critical_inclination_secondary(testCase)
            a = 7e6;
            e = 0.001;
            i_inc = pi - acos(1 / sqrt(5));
            d_act = orbit.J2_argp_rate(a, e, i_inc);
            testCase.verifyEqual(d_act, 0, 'AbsTol', 1e-15);
        end

        function test_iss_baseline(testCase)
            MU_EARTH = 3.986004418e14; % m^3/s^2, WGS84
            R_E = 6378137.0; % m, WGS84
            J2_COEFF = 1.082626683e-3; % WGS84

            a = 6783137;
            e = 0.0006;
            i_inc = deg2rad(51.6);

            n = sqrt(MU_EARTH / a^3); % Vallado §9.6.1, Eq. (9-39)
            p = a * (1 - e^2); % Vallado §9.6.1, Eq. (9-39)
            d_exp = 0.75 * n * J2_COEFF * (R_E / p)^2 * ...
                (5 * cos(i_inc)^2 - 1); % Vallado §9.6.1, Eq. (9-39)

            d_act = orbit.J2_argp_rate(a, e, i_inc);
            testCase.verifyEqual(d_act, d_exp, 'AbsTol', 1e-9);
        end

        function test_equatorial_max_positive(testCase)
            MU_EARTH = 3.986004418e14; % m^3/s^2, WGS84
            R_E = 6378137.0; % m, WGS84
            J2_COEFF = 1.082626683e-3; % WGS84

            a = 7e6;
            e = 0.001;
            i_inc = 0;

            n = sqrt(MU_EARTH / a^3); % Vallado §9.6.1, Eq. (9-39)
            p = a * (1 - e^2); % Vallado §9.6.1, Eq. (9-39)
            d_exp = 0.75 * n * J2_COEFF * (R_E / p)^2 * 4; % Vallado §9.6.1, Eq. (9-39)

            d_act = orbit.J2_argp_rate(a, e, i_inc);
            testCase.verifyEqual(d_act, d_exp, 'AbsTol', 1e-9);
        end

        function test_inclination_symmetry(testCase)
            % cos² is symmetric about i = π/2, hence dω/dt(i) = dω/dt(π−i).
            % This contrasts with J2_node_rate (cos i, antisymmetric) and matches
            % J2_mean_motion_correction (sin² i, symmetric).
            a = 7e6;
            e = 0.01;
            d1 = orbit.J2_argp_rate(a, e, deg2rad(45));
            d2 = orbit.J2_argp_rate(a, e, deg2rad(135));
            testCase.verifyEqual(d1 - d2, 0, 'AbsTol', 1e-15);
        end

        function test_vectorization_batch(testCase)
            a = [7e6; 7e6; 6783137; 42164172];
            e = [0.001; 0.001; 0.0006; 0];
            i_inc = [acos(1 / sqrt(5)); pi - acos(1 / sqrt(5)); deg2rad(51.6); 0];
            d = orbit.J2_argp_rate(a, e, i_inc);

            testCase.verifySize(d, [4 1]);
            testCase.verifyEqual(d(1), 0, 'AbsTol', 1e-15);
            testCase.verifyEqual(d(2), 0, 'AbsTol', 1e-15);
            d3 = orbit.J2_argp_rate(a(3), e(3), i_inc(3));
            testCase.verifyEqual(d(3), d3, 'AbsTol', 0);
            testCase.verifyGreaterThan(d(4), 0);
            testCase.verifyLessThan(abs(d(4)), abs(d(3)) * 0.01);
        end

        function test_boundary_invalid_inputs(testCase)
            R_E = 6378137.0;
            testCase.verifyError(@() orbit.J2_argp_rate(R_E - 1, 0.01, 0.2), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.J2_argp_rate(7000000, -0.1, 0.2), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.J2_argp_rate(7000000, 1.0, 0.2), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.J2_argp_rate(7000000, 0.1, -0.1), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.J2_argp_rate(7000000, 0.1, pi + 0.1), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.J2_argp_rate([7000000; 7100000], [0.01; 0.02; 0.03], [0.1; 0.2]), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.J2_argp_rate([7000000; NaN], [0.01; 0.02], [0.1; 0.2]), ...
                'TWRNFC:orbit:InvalidElement');
        end

        function test_cross_consistency_ratio(testCase)
            a = 6783137;
            e = 0.0006;
            i_inc = deg2rad(51.6);
            dOmega = orbit.J2_node_rate(a, e, i_inc);
            dArgp = orbit.J2_argp_rate(a, e, i_inc);
            ratio = dArgp / dOmega;
            ratio_exp = -(5 * cos(i_inc)^2 - 1) / (2 * cos(i_inc));
            testCase.verifyEqual(ratio, ratio_exp, 'AbsTol', 1e-12);
        end
    end

end
