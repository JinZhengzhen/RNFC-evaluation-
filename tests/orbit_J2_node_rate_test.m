classdef orbit_J2_node_rate_test < matlab.unittest.TestCase
    %ORBIT_J2_NODE_RATE_TEST Unit tests for orbit.J2_node_rate.

    methods (Test)
        function test_iss_leo(testCase)
            MU_EARTH = 3.986004418e14; % m^3/s^2, WGS84
            R_E = 6378137.0; % m, WGS84
            J2_COEFF = 1.082626683e-3; % WGS84

            a = 6783137;
            e = 0.0006;
            i_inc = deg2rad(51.6);

            n = sqrt(MU_EARTH / a^3); % Vallado §9.6.1, Eq. (9-37)
            p = a * (1 - e^2); % Vallado §9.6.1, Eq. (9-37)
            d_exp = -1.5 * n * J2_COEFF * (R_E / p)^2 * cos(i_inc); % Vallado §9.6.1, Eq. (9-37)

            d_act = orbit.J2_node_rate(a, e, i_inc);
            testCase.verifyEqual(d_act, d_exp, 'AbsTol', 1e-9);
        end

        function test_sso_sign(testCase)
            a = 6978137;
            e = 0.001;
            i_inc = deg2rad(97.787);
            d_act = orbit.J2_node_rate(a, e, i_inc);
            testCase.verifyEqual(d_act, 1.991e-7, 'AbsTol', 5e-9);
        end

        function test_polar_zero(testCase)
            d_act = orbit.J2_node_rate(7000000, 0.01, pi/2);
            testCase.verifyEqual(d_act, 0, 'AbsTol', 1e-15);
        end

        function test_inclination_symmetry(testCase)
            a = 7000000;
            e = 0.01;
            d1 = orbit.J2_node_rate(a, e, deg2rad(45));
            d2 = orbit.J2_node_rate(a, e, deg2rad(135));
            testCase.verifyEqual(d1 + d2, 0, 'AbsTol', 1e-15);
        end

        function test_vectorization_batch(testCase)
            a = [6783137; 6978137; 7000000; 42164172];
            e = [0.0006; 0.001; 0.01; 0];
            i_inc = [deg2rad(51.6); deg2rad(97.787); pi/2; 0];
            d = orbit.J2_node_rate(a, e, i_inc);

            testCase.verifySize(d, [4 1]);
            d1 = orbit.J2_node_rate(a(1), e(1), i_inc(1));
            d2 = orbit.J2_node_rate(a(2), e(2), i_inc(2));
            d3 = orbit.J2_node_rate(a(3), e(3), i_inc(3));
            testCase.verifyEqual(d(1), d1, 'AbsTol', 0);
            testCase.verifyEqual(d(2), d2, 'AbsTol', 0);
            testCase.verifyEqual(d(3), d3, 'AbsTol', 0);
            testCase.verifyLessThan(abs(d(4)), abs(d(1)) * 0.01);
        end

        function test_boundary_invalid_inputs(testCase)
            R_E = 6378137.0;
            testCase.verifyError(@() orbit.J2_node_rate(R_E - 1, 0.01, 0.2), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.J2_node_rate(7000000, -0.1, 0.2), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.J2_node_rate(7000000, 1.0, 0.2), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.J2_node_rate(7000000, 0.1, -0.1), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.J2_node_rate(7000000, 0.1, pi + 0.1), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.J2_node_rate([7000000; 7100000], [0.01; 0.02; 0.03], [0.1; 0.2]), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.J2_node_rate([7000000; NaN], [0.01; 0.02], [0.1; 0.2]), ...
                'TWRNFC:orbit:InvalidElement');
        end

        function test_continuity_epsilon_e(testCase)
            a = 7000000;
            i_inc = deg2rad(60);
            d0 = orbit.J2_node_rate(a, 0, i_inc);
            d1 = orbit.J2_node_rate(a, 1e-12, i_inc);
            rel = abs(d0 - d1) / abs(d0);
            testCase.verifyLessThan(rel, 1e-20);
        end
    end

end
