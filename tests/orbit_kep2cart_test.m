classdef orbit_kep2cart_test < matlab.unittest.TestCase
    %ORBIT_KEP2CART_TEST Unit tests for orbit.kep2cart (ARCHITECTURE.md §2.1).

    methods (Test)
        function test_smoke(testCase)
            coe = struct('a', 42164172, 'e', 0, 'i', 0, 'RAAN', 0, 'argp', 0, 'M', 0);
            mu = 3.986004418e14;
            [r, v] = orbit.kep2cart(coe, mu);
            v_circ = sqrt(mu / coe.a);
            testCase.verifyEqual(r, [42164172; 0; 0], 'AbsTol', 1e-3);
            testCase.verifyEqual(v, [0; v_circ; 0], 'AbsTol', 1e-6);
        end

        function test_groundtruth_vallado_example_2_6(testCase)
            % Vallado Example 2-6 inputs are published with 0.01° angular precision
            % (1.745e-4 rad) and 0.001° true-anomaly precision (1.745e-5 rad).
            % At r ≈ 1.14e7 m, this propagates to a ground-truth uncertainty of
            % roughly 200 m in position. Our tolerance of 50 m / 0.05 m/s is
            % therefore tight relative to input precision, while still being
            % a meaningful external cross-check (incorrect rotation signs would
            % produce km-scale errors, easily caught by this test).
            % References: Vallado 4th ed., §2.6, Example 2-6.
            mu = 3.986004418e14;
            p = 11067.790e3;
            e = 0.83285;
            nu = deg2rad(92.335);
            a = p / (1 - e^2);
            denom = 1 + e * cos(nu);
            sinE = sqrt(1 - e^2) * sin(nu) / denom;
            cosE = (e + cos(nu)) / denom;
            E = atan2(sinE, cosE);
            M = E - e * sin(E);
            coe = struct( ...
                'a', a, ...
                'e', e, ...
                'i', deg2rad(87.87), ...
                'RAAN', deg2rad(227.89), ...
                'argp', deg2rad(53.38), ...
                'M', M);
            [r, v] = orbit.kep2cart(coe, mu);
            r_exp = [6525344; 6861535; 6449125];
            v_exp = [4902.276; 5533.124; -1975.710];
            testCase.verifyEqual(r, r_exp, 'AbsTol', 50);
            testCase.verifyEqual(v, v_exp, 'AbsTol', 0.05);
        end

        function test_groundtruth_circular_polar_leo(testCase)
            mu = 3.986004418e14;
            a = 6878137;
            coe = struct('a', a, 'e', 0, 'i', pi/2, 'RAAN', 0, 'argp', 0, 'M', pi/2);
            [r, v] = orbit.kep2cart(coe, mu);
            v_circ = sqrt(mu / a);
            testCase.verifyEqual(r, [0; 0; a], 'AbsTol', 1e-3);
            testCase.verifyEqual(v, [-v_circ; 0; 0], 'AbsTol', 1e-3);
        end

        function test_vectorize_batch(testCase)
            mu = 3.986004418e14;
            coe = struct();
            coe.a = [42164172; 6878137; 7000000];
            coe.e = [0; 0; 0.001];
            coe.i = [0; pi/2; deg2rad(51.6)];
            coe.RAAN = [0; 0; 0];
            coe.argp = [0; 0; 0];
            coe.M = [0; pi/2; 0];
            [r, v] = orbit.kep2cart(coe, mu);
            testCase.verifySize(r, [3 3]);
            testCase.verifySize(v, [3 3]);
            v_circ1 = sqrt(mu / coe.a(1));
            v_circ2 = sqrt(mu / coe.a(2));
            testCase.verifyEqual(r(:, 1), [42164172; 0; 0], 'AbsTol', 1e-3);
            testCase.verifyEqual(v(:, 1), [0; v_circ1; 0], 'AbsTol', 1e-6);
            testCase.verifyEqual(r(:, 2), [0; 0; coe.a(2)], 'AbsTol', 1e-3);
            testCase.verifyEqual(v(:, 2), [-v_circ2; 0; 0], 'AbsTol', 1e-3);
            speed = sqrt(sum(v.^2, 1));
            speed_exp = sqrt(mu ./ coe.a.');
            testCase.verifyEqual(speed, speed_exp, 'RelTol', 2e-3);
        end

        function test_boundary_invalid_inputs(testCase)
            coe = struct('a', 7000e3, 'e', 0, 'i', 0, 'RAAN', 0, 'argp', 0, 'M', 0);
            mu = 3.986004418e14;
            testCase.verifyError(@() orbit.kep2cart(coe, 0), 'TWRNFC:orbit:InvalidMu');
            coe_bad = coe; coe_bad.a = -1;
            testCase.verifyError(@() orbit.kep2cart(coe_bad, mu), 'TWRNFC:orbit:InvalidCOE');
            coe_bad = coe; coe_bad.e = 1.0;
            testCase.verifyError(@() orbit.kep2cart(coe_bad, mu), 'TWRNFC:orbit:InvalidCOE');
            coe_bad = coe; coe_bad.e = -0.1;
            testCase.verifyError(@() orbit.kep2cart(coe_bad, mu), 'TWRNFC:orbit:InvalidCOE');
            coe_missing = rmfield(coe, 'M');
            testCase.verifyError(@() orbit.kep2cart(coe_missing, mu), 'TWRNFC:orbit:InvalidCOE');
            coe_mismatch = coe;
            coe_mismatch.a = [7000e3; 7100e3];
            coe_mismatch.e = [0; 0; 0.1];
            testCase.verifyError(@() orbit.kep2cart(coe_mismatch, mu), 'TWRNFC:orbit:InvalidCOE');
        end

        function test_numerical_stability_high_e(testCase)
            mu = 3.986004418e14;
            a = 7000000;
            e = 0.95;
            coe = struct('a', a, 'e', e, 'i', 0.5, 'RAAN', 0, 'argp', 0, 'M', 0.001);
            [r, v] = orbit.kep2cart(coe, mu);
            testCase.verifyTrue(all(isfinite(r)) && all(isfinite(v)));
            rnorm = sqrt(sum(r.^2, 1));
            testCase.verifyGreaterThanOrEqual(rnorm, a * (1 - e));
            testCase.verifyLessThanOrEqual(rnorm, a * (1 + e));
            h = cross(r, v, 1);
            hnorm = sqrt(sum(h.^2, 1));
            h_exp = sqrt(mu * a * (1 - e^2));
            testCase.verifyEqual(hnorm, h_exp, 'RelTol', 1e-9);
        end
    end

end
