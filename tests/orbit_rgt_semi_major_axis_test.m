classdef orbit_rgt_semi_major_axis_test < matlab.unittest.TestCase
    %ORBIT_RGT_SEMI_MAJOR_AXIS_TEST Unit tests for orbit.rgt_semi_major_axis.

    methods (Test)
        function test_kepler_baseline_no_j2(testCase)
            MU_EARTH = 3.986004418e14; % m^3/s^2, WGS84
            OMEGA_EARTH = 7.2921150e-5; % rad/s

            Np = 89;
            Nd = 6;
            i_inc = deg2rad(80);
            a_kep = (MU_EARTH * Nd^2 / (Np^2 * OMEGA_EARTH^2))^(1/3);
            a = orbit.rgt_semi_major_axis(Np, Nd, i_inc, 'include_J2', false);
            testCase.verifyEqual(a, a_kep, 'AbsTol', 1e-6);
        end

        function test_rnfc_paper_benchmark(testCase)
            R_EARTH = 6378137.0; % m
            Np = 89;
            Nd = 6;
            i_inc = deg2rad(80);
            a = orbit.rgt_semi_major_axis(Np, Nd, i_inc);
            altitude_km = (a - R_EARTH) / 1e3;
            fprintf('Test 2 altitude (89/6 i=80°): %.3f km\n', altitude_km);
            testCase.verifyGreaterThanOrEqual(a, 6.920e6);
            testCase.verifyLessThanOrEqual(a, 6.940e6);
            testCase.verifyGreaterThanOrEqual(altitude_km, 540);
            testCase.verifyLessThanOrEqual(altitude_km, 560);
        end

        function test_rgt_residual_consistency(testCase)
            MU_EARTH = 3.986004418e14; % m^3/s^2, WGS84
            OMEGA_EARTH = 7.2921150e-5; % rad/s

            Np = 89;
            Nd = 6;
            i_inc = deg2rad(80);
            a = orbit.rgt_semi_major_axis(Np, Nd, i_inc);
            n = sqrt(MU_EARTH / a^3);
            dO = orbit.J2_node_rate(a, 0, i_inc);
            dM = orbit.J2_mean_motion_correction(a, 0, i_inc);
            dW = orbit.J2_argp_rate(a, 0, i_inc);
            residual = Np * (OMEGA_EARTH - dO - dW) - Nd * (n + dM);
            rel = abs(residual) / (Nd * (n + dM));
            testCase.verifyLessThan(rel, 1e-12);
        end

        function test_inclination_sweep(testCase)
            R_EARTH = 6378137.0; % m
            a_eq = orbit.rgt_semi_major_axis(89, 6, 0);
            a_80 = orbit.rgt_semi_major_axis(89, 6, deg2rad(80));
            a_pol = orbit.rgt_semi_major_axis(89, 6, pi/2);
            alt_eq = (a_eq - R_EARTH) / 1e3;
            alt_80 = (a_80 - R_EARTH) / 1e3;
            alt_pol = (a_pol - R_EARTH) / 1e3;
            fprintf('Inclination sweep: eq=%.1f, 80°=%.1f, polar=%.1f km\n', ...
                alt_eq, alt_80, alt_pol);
            testCase.verifyGreaterThanOrEqual(alt_eq, 400);
            testCase.verifyLessThanOrEqual(alt_eq, 750);
            testCase.verifyGreaterThanOrEqual(alt_80, 400);
            testCase.verifyLessThanOrEqual(alt_80, 750);
            testCase.verifyGreaterThanOrEqual(alt_pol, 400);
            testCase.verifyLessThanOrEqual(alt_pol, 750);
            testCase.verifyGreaterThan(abs(a_eq - a_80) / a_eq, 1e-6);
            testCase.verifyGreaterThan(abs(a_eq - a_pol) / a_eq, 1e-6);
            testCase.verifyGreaterThan(abs(a_80 - a_pol) / a_80, 1e-6);
        end

        function test_convergence_robustness(testCase)
            a = orbit.rgt_semi_major_axis(15, 1, deg2rad(45), 'max_iter', 8);
            testCase.verifyGreaterThanOrEqual(a, 6.93e6);
            testCase.verifyLessThanOrEqual(a, 6.95e6);
        end

        function test_boundary_and_exceptions(testCase)
            testCase.verifyError(@() orbit.rgt_semi_major_axis(0, 1, 0), ...
                'TWRNFC:orbit:InvalidRepeatFactor');
            testCase.verifyError(@() orbit.rgt_semi_major_axis(89, 89, 0), ...
                'TWRNFC:orbit:InvalidRepeatFactor');
            testCase.verifyError(@() orbit.rgt_semi_major_axis(89, 6, -0.1), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.rgt_semi_major_axis(89, 6, pi + 0.1), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.rgt_semi_major_axis(89, 6, 0.1, 'eccentricity', 1.0), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.rgt_semi_major_axis(89, 6, 0.1, 'eccentricity', -0.1), ...
                'TWRNFC:orbit:InvalidElement');
            testCase.verifyError(@() orbit.rgt_semi_major_axis(89, 6, deg2rad(80), 'max_iter', 1), ...
                'TWRNFC:orbit:RGTNoConverge');
            testCase.verifyError(@() orbit.rgt_semi_major_axis(1000, 1, 0, 'include_J2', false), ...
                'TWRNFC:orbit:SubterraneanOrbit');
        end

        function test_kepler_vs_j2_difference(testCase)
            i_inc = deg2rad(80);
            a_kep = orbit.rgt_semi_major_axis(89, 6, i_inc, 'include_J2', false);
            a_j2 = orbit.rgt_semi_major_axis(89, 6, i_inc, 'include_J2', true);
            testCase.verifyGreaterThan(abs(a_kep - a_j2), 1e3);
            testCase.verifyLessThan(abs(a_kep - a_j2), 1e5);
        end
    end

end
