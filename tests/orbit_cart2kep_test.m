classdef orbit_cart2kep_test < matlab.unittest.TestCase
    %ORBIT_CART2KEP_TEST Unit tests for orbit.cart2kep (ARCHITECTURE.md §2.1).

    methods (Test)
        function test_round_trip_random(testCase)
            rng(42);
            N = 100;
            mu = 3.986004418e14;
            coe_in = struct();
            coe_in.a = 7e6 + (4e7 - 7e6) * rand(N, 1);
            coe_in.e = 0.001 + (0.5 - 0.001) * rand(N, 1);
            coe_in.i = 0.1 + (pi - 0.2) * rand(N, 1);
            coe_in.RAAN = 2 * pi * rand(N, 1);
            coe_in.argp = 2 * pi * rand(N, 1);
            coe_in.M = 2 * pi * rand(N, 1);

            [r, v] = orbit.kep2cart(coe_in, mu);
            coe_out = orbit.cart2kep(r, v, mu);

            rel_a = abs(coe_out.a - coe_in.a) ./ coe_in.a;
            rel_e = abs(coe_out.e - coe_in.e) ./ coe_in.e;
            rel_i = abs(coe_out.i - coe_in.i) ./ max(abs(coe_in.i), 1);
            rel_Omega = abs(angle_diff(coe_out.RAAN, coe_in.RAAN)) ./ max(abs(coe_in.RAAN), 1);
            rel_argp = abs(angle_diff(coe_out.argp, coe_in.argp)) ./ max(abs(coe_in.argp), 1);
            rel_M = abs(angle_diff(coe_out.M, coe_in.M)) ./ max(abs(coe_in.M), 1);

            testCase.verifyLessThanOrEqual(max(rel_a), 1e-9);
            testCase.verifyLessThanOrEqual(max(rel_e), 1e-9);
            testCase.verifyLessThanOrEqual(max(rel_i), 1e-9);
            testCase.verifyLessThanOrEqual(max(rel_Omega), 1e-9);
            testCase.verifyLessThanOrEqual(max(rel_argp), 1e-9);
            testCase.verifyLessThanOrEqual(max(rel_M), 1e-9);
        end

        % Vallado Example 2-5 inputs are published with only 6 significant digits
        % in velocity (e.g. v_x = 4901.327 m/s = 4 decimal places in km/s).
        % This rounding propagates to ~100 m error in semi-major axis a.
        % Tolerance of 200 m is consistent with input precision while still
        % providing meaningful external cross-validation. Mirror treatment
        % applied to orbit.kep2cart Test 2 (Vallado Example 2-6).
        % References: Vallado 4th ed., §2.5, Example 2-5.
        function test_groundtruth_vallado_example_2_5(testCase)
            mu = 3.986004418e14;
            r = [6524834; 6862875; 6448296];
            v = [4901.327; 5533.756; -1976.341];
            coe = orbit.cart2kep(r, v, mu);

            p = 11067.790e3;
            e_exp = 0.832853;
            a_exp = p / (1 - e_exp^2);
            i_exp = deg2rad(87.870);
            RAAN_exp = deg2rad(227.898);
            argp_exp = deg2rad(53.380);
            nu = deg2rad(92.335);
            denom = 1 + e_exp * cos(nu);
            sin_E = sqrt(1 - e_exp^2) * sin(nu) / denom;
            cos_E = (e_exp + cos(nu)) / denom;
            E = atan2(sin_E, cos_E);
            M_exp = E - e_exp * sin(E);
            M_exp = mod(M_exp, 2 * pi);

            testCase.verifyEqual(coe.a, a_exp, 'AbsTol', 200);
            testCase.verifyEqual(coe.e, e_exp, 'AbsTol', 1e-5);
            testCase.verifyEqual(coe.i, i_exp, 'AbsTol', 1e-4);
            testCase.verifyEqual(angle_diff(coe.RAAN, RAAN_exp), 0, 'AbsTol', 1e-4);
            testCase.verifyEqual(angle_diff(coe.argp, argp_exp), 0, 'AbsTol', 1e-4);
            testCase.verifyEqual(angle_diff(coe.M, M_exp), 0, 'AbsTol', 1e-4);
        end

        % Circular orbit eccentricity is sensitive to velocity precision.
        % Hard-coded velocity strings (e.g. 3074.6601) inject e ~ 1e-4,
        % which fails the e < 1e-10 degenerate-branch threshold (correctly).
        % Test inputs therefore use sqrt(mu/a) at full double precision,
        % which is the only physically meaningful way to specify a circular
        % orbit in floating-point arithmetic.
        function test_circular_equatorial_geo(testCase)
            mu = 3.986004418e14;
            a_geo = 42164172;
            v_circ = sqrt(mu / a_geo);
            r = [a_geo; 0; 0];
            v = [0; v_circ; 0];
            coe = orbit.cart2kep(r, v, mu);

            testCase.verifyEqual(coe.a, 42164172, 'AbsTol', 1e-3);
            testCase.verifyEqual(coe.e, 0, 'AbsTol', 1e-9);
            testCase.verifyEqual(coe.i, 0, 'AbsTol', 1e-9);
            testCase.verifyEqual(coe.RAAN, 0, 'AbsTol', 1e-9);
            testCase.verifyEqual(coe.argp, 0, 'AbsTol', 1e-9);
            testCase.verifyEqual(coe.M, 0, 'AbsTol', 1e-6);
            testCase.verifyTrue(all(isfinite([coe.a; coe.e; coe.i; coe.RAAN; coe.argp; coe.M])));
        end

        function test_circular_polar_leo(testCase)
            mu = 3.986004418e14;
            a_leo = 6878137;
            v_circ = sqrt(mu / a_leo);
            r = [0; 0; a_leo];
            v = [-v_circ; 0; 0];
            coe = orbit.cart2kep(r, v, mu);

            testCase.verifyEqual(coe.a, 6878137, 'AbsTol', 1e-3);
            testCase.verifyEqual(coe.e, 0, 'AbsTol', 1e-9);
            testCase.verifyEqual(coe.i, pi/2, 'AbsTol', 1e-9);
            testCase.verifyEqual(coe.RAAN, 0, 'AbsTol', 1e-9);
            testCase.verifyEqual(coe.argp, 0, 'AbsTol', 1e-9);
            testCase.verifyEqual(coe.M, pi/2, 'AbsTol', 1e-6);
        end

        function test_elliptical_equatorial(testCase)
            mu = 3.986004418e14;
            coe_in = struct('a', 1e7, 'e', 0.1, 'i', 0, 'RAAN', 0, 'argp', 1.0, 'M', 0.5);
            [r, v] = orbit.kep2cart(coe_in, mu);
            coe_out = orbit.cart2kep(r, v, mu);

            rel_a = abs(coe_out.a - coe_in.a) ./ coe_in.a;
            rel_e = abs(coe_out.e - coe_in.e) ./ coe_in.e;
            rel_i = abs(coe_out.i - coe_in.i) ./ max(abs(coe_in.i), 1);
            rel_argp = abs(angle_diff(coe_out.argp, coe_in.argp)) ./ max(abs(coe_in.argp), 1);
            rel_M = abs(angle_diff(coe_out.M, coe_in.M)) ./ max(abs(coe_in.M), 1);

            testCase.verifyLessThanOrEqual(rel_a, 1e-9);
            testCase.verifyLessThanOrEqual(rel_e, 1e-9);
            testCase.verifyLessThanOrEqual(rel_i, 1e-9);
            testCase.verifyEqual(coe_out.RAAN, 0, 'AbsTol', 1e-9);
            testCase.verifyLessThanOrEqual(rel_argp, 1e-9);
            testCase.verifyLessThanOrEqual(rel_M, 1e-9);
        end

        function test_boundary_invalid_inputs(testCase)
            mu = 3.986004418e14;
            r = [7000e3; 0; 0];
            v = [0; 7.5e3; 0];
            testCase.verifyError(@() orbit.cart2kep(r, v, 0), 'TWRNFC:orbit:InvalidMu');
            testCase.verifyError(@() orbit.cart2kep(zeros(3, 0), zeros(3, 0), mu), ...
                'TWRNFC:orbit:InvalidState');
            r_bad = r; r_bad(1) = NaN;
            testCase.verifyError(@() orbit.cart2kep(r_bad, v, mu), 'TWRNFC:orbit:InvalidState');

            r_parab = [1e7; 0; 0];
            v_parab = [0; sqrt(2 * mu / 1e7); 0];
            testCase.verifyError(@() orbit.cart2kep(r_parab, v_parab, mu), ...
                'TWRNFC:orbit:NonEllipticalOrbit');

            v_hyp = 1.5 * v_parab;
            testCase.verifyError(@() orbit.cart2kep(r_parab, v_hyp, mu), ...
                'TWRNFC:orbit:NonEllipticalOrbit');
        end

        function test_vectorize_mixed_cases(testCase)
            mu = 3.986004418e14;
            coe_in = struct();
            coe_in.a = [9000e3; 42164172; 12000e3];
            coe_in.e = [0.1; 0; 0.2];
            coe_in.i = [0.4; 0; pi/2];
            coe_in.RAAN = [0.2; 0; 0.1];
            coe_in.argp = [0.3; 0; 1.0];
            coe_in.M = [0.5; 0; 2.0];

            [r, v] = orbit.kep2cart(coe_in, mu);
            coe_all = orbit.cart2kep(r, v, mu);

            testCase.verifySize(coe_all.a, [3 1]);
            testCase.verifySize(coe_all.e, [3 1]);
            testCase.verifySize(coe_all.i, [3 1]);
            testCase.verifySize(coe_all.RAAN, [3 1]);
            testCase.verifySize(coe_all.argp, [3 1]);
            testCase.verifySize(coe_all.M, [3 1]);

            coe1 = orbit.cart2kep(r(:, 1), v(:, 1), mu);
            coe2 = orbit.cart2kep(r(:, 2), v(:, 2), mu);
            coe3 = orbit.cart2kep(r(:, 3), v(:, 3), mu);

            a_exp = [coe1.a; coe2.a; coe3.a];
            e_exp = [coe1.e; coe2.e; coe3.e];
            i_exp = [coe1.i; coe2.i; coe3.i];
            RAAN_exp = [coe1.RAAN; coe2.RAAN; coe3.RAAN];
            argp_exp = [coe1.argp; coe2.argp; coe3.argp];
            M_exp = [coe1.M; coe2.M; coe3.M];

            testCase.verifyLessThanOrEqual(max(abs(coe_all.a - a_exp) ./ a_exp), 1e-9);
            testCase.verifyLessThanOrEqual(max(abs(coe_all.e - e_exp) ./ max(e_exp, 1)), 1e-9);
            testCase.verifyLessThanOrEqual(max(abs(coe_all.i - i_exp) ./ max(i_exp, 1)), 1e-9);
            testCase.verifyLessThanOrEqual(max(abs(angle_diff(coe_all.RAAN, RAAN_exp)) ./ max(abs(RAAN_exp), 1)), 1e-9);
            testCase.verifyLessThanOrEqual(max(abs(angle_diff(coe_all.argp, argp_exp)) ./ max(abs(argp_exp), 1)), 1e-9);
            testCase.verifyLessThanOrEqual(max(abs(angle_diff(coe_all.M, M_exp)) ./ max(abs(M_exp), 1)), 1e-9);
        end
    end

end

function d = angle_diff(a, b)
d = mod(a - b + pi, 2 * pi) - pi;
end
