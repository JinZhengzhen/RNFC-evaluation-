classdef orbit_propagate_J2_mean_test < matlab.unittest.TestCase
    %ORBIT_PROPAGATE_J2_MEAN_TEST Unit tests for orbit.propagate_J2_mean.

    methods (Test)
        function test_identity_t0(testCase)
            coe0 = struct('a', 6783137, 'e', 0.0006, 'i', deg2rad(51.6), ...
                'RAAN', 0, 'argp', 0, 'M', 0);
            t_arr = 0;
            coe_t = orbit.propagate_J2_mean(coe0, t_arr);
            testCase.verifyEqual(coe_t.a, coe0.a, 'AbsTol', 0);
            testCase.verifyEqual(coe_t.e, coe0.e, 'AbsTol', 0);
            testCase.verifyEqual(coe_t.i, coe0.i, 'AbsTol', 0);
            testCase.verifyEqual(coe_t.RAAN, coe0.RAAN, 'AbsTol', 0);
            testCase.verifyEqual(coe_t.argp, coe0.argp, 'AbsTol', 0);
            testCase.verifyEqual(coe_t.M, coe0.M, 'AbsTol', 0);
        end

        function test_kepler_only_consistency(testCase)
            MU_EARTH = 3.986004418e14; % m^3/s^2, WGS84
            coe0 = struct('a', 6783137, 'e', 0.0006, 'i', deg2rad(51.6), ...
                'RAAN', 0, 'argp', 0, 'M', 0);
            t_arr = [0; 100; 1000; 10000];
            coe_t = orbit.propagate_J2_mean(coe0, t_arr, 'include_J2', false);
            n = sqrt(MU_EARTH / coe0.a^3);
            M_exp = mod(coe0.M + n * t_arr(:).', 2 * pi);

            testCase.verifyEqual(coe_t.a, repmat(coe0.a, 1, numel(t_arr)), 'AbsTol', 0);
            testCase.verifyEqual(coe_t.e, repmat(coe0.e, 1, numel(t_arr)), 'AbsTol', 0);
            testCase.verifyEqual(coe_t.i, repmat(coe0.i, 1, numel(t_arr)), 'AbsTol', 0);
            testCase.verifyEqual(coe_t.RAAN, repmat(coe0.RAAN, 1, numel(t_arr)), 'AbsTol', 0);
            testCase.verifyEqual(coe_t.argp, repmat(coe0.argp, 1, numel(t_arr)), 'AbsTol', 0);
            testCase.verifyEqual(coe_t.M, M_exp, 'AbsTol', 1e-10);
        end

        function test_j2_rate_consistency(testCase)
            MU_EARTH = 3.986004418e14; % m^3/s^2, WGS84
            coe0 = struct('a', 6783137, 'e', 0.0006, 'i', deg2rad(51.6), ...
                'RAAN', 0, 'argp', 0, 'M', 0);
            t_arr = 3600;
            dO = orbit.J2_node_rate(coe0.a, coe0.e, coe0.i);
            dW = orbit.J2_argp_rate(coe0.a, coe0.e, coe0.i);
            dM_J2 = orbit.J2_mean_motion_correction(coe0.a, coe0.e, coe0.i);
            n = sqrt(MU_EARTH / coe0.a^3);
            coe_t = orbit.propagate_J2_mean(coe0, t_arr);
            testCase.verifyEqual(angle_diff(coe_t.RAAN, coe0.RAAN) / t_arr, dO, 'AbsTol', 1e-15);
            testCase.verifyEqual(angle_diff(coe_t.argp, coe0.argp) / t_arr, dW, 'AbsTol', 1e-15);
            deltaM = mod(coe_t.M - coe0.M, 2 * pi);
            expected = mod((n + dM_J2) * t_arr, 2 * pi);
            testCase.verifyEqual(deltaM, expected, 'AbsTol', 1e-15);
        end

        function test_rgt_periodicity(testCase)
            a_rgt = orbit.rgt_semi_major_axis(89, 6, deg2rad(80));
            coe0 = struct('a', a_rgt, 'e', 0, 'i', deg2rad(80), ...
                'RAAN', 0, 'argp', 0, 'M', 0);
            Tr = orbit.repeat_period(89, 6);
            t_arr = [0; Tr];
            coe_t = orbit.propagate_J2_mean(coe0, t_arr);
            MU_EARTH = 3.986004418e14; % m^3/s^2, WGS84
            dM = orbit.J2_mean_motion_correction(a_rgt, 0, deg2rad(80));
            n = sqrt(MU_EARTH / a_rgt^3);
            expected = mod((n + dM) * Tr, 2 * pi);
            deltaM = mod(coe_t.M(:, 2) - coe_t.M(:, 1), 2 * pi);
            testCase.verifyEqual(deltaM, expected, 'AbsTol', 1e-6);
        end

        function test_14day_iss_raan(testCase)
            coe0 = struct('a', 6783137, 'e', 0.0006, 'i', deg2rad(51.6), ...
                'RAAN', 0, 'argp', 0, 'M', 0);
            t_arr = (0:600:14*86400).';
            coe_t = orbit.propagate_J2_mean(coe0, t_arr);
            dO = orbit.J2_node_rate(coe0.a, coe0.e, coe0.i);
            expected = mod(dO * t_arr(end), 2 * pi);
            testCase.verifyEqual(coe_t.RAAN(end), expected, 'AbsTol', 1e-6);
            testCase.verifySize(coe_t.RAAN, [1 numel(t_arr)]);
            testCase.verifyTrue(all(isfinite(coe_t.RAAN(:))));
        end

        function test_vectorization_batch(testCase)
            coe0 = struct();
            coe0.a = [6783137; 6978137; 7000000; 42164172];
            coe0.e = [0.0006; 0.001; 0.01; 0];
            coe0.i = [deg2rad(51.6); deg2rad(97.787); pi/2; 0];
            coe0.RAAN = [0; 0; 0; 0];
            coe0.argp = [0; 0; 0; 0];
            coe0.M = [0; 0; 0; 0];
            t_arr = (0:100:10000).';

            coe_t = orbit.propagate_J2_mean(coe0, t_arr);
            testCase.verifySize(coe_t.a, [4 numel(t_arr)]);
            testCase.verifyEqual(coe_t.a, repmat(coe0.a, 1, numel(t_arr)), 'AbsTol', 0);

            t_end = t_arr(end);
            dO1 = orbit.J2_node_rate(coe0.a(1), coe0.e(1), coe0.i(1));
            dO2 = orbit.J2_node_rate(coe0.a(2), coe0.e(2), coe0.i(2));
            rate1 = angle_diff(coe_t.RAAN(1, end), coe_t.RAAN(1, 1)) / t_end;
            rate2 = angle_diff(coe_t.RAAN(2, end), coe_t.RAAN(2, 1)) / t_end;
            testCase.verifyEqual(rate1, dO1, 'AbsTol', 1e-12);
            testCase.verifyEqual(rate2, dO2, 'AbsTol', 1e-12);
        end

        function test_angle_normalization(testCase)
            coe0 = struct('a', 6783137, 'e', 0.0006, 'i', deg2rad(51.6), ...
                'RAAN', 0, 'argp', 0, 'M', 0);
            t_arr = 86400 * 365;
            coe_t = orbit.propagate_J2_mean(coe0, t_arr);
            testCase.verifyTrue(all(coe_t.RAAN(:) >= 0 & coe_t.RAAN(:) < 2*pi));
            testCase.verifyTrue(all(coe_t.argp(:) >= 0 & coe_t.argp(:) < 2*pi));
            testCase.verifyTrue(all(coe_t.M(:) >= 0 & coe_t.M(:) < 2*pi));
        end

        function test_boundary_and_exceptions(testCase)
            coe0 = struct('a', 6783137, 'e', 0.0006, 'i', deg2rad(51.6), ...
                'RAAN', 0, 'argp', 0, 'M', 0);
            t_arr = [0; 100];
            coe_missing = rmfield(coe0, 'M');
            testCase.verifyError(@() orbit.propagate_J2_mean(coe_missing, t_arr), ...
                'TWRNFC:orbit:InvalidCOE');
            coe_bad = coe0; coe_bad.a = 1.0;
            testCase.verifyError(@() orbit.propagate_J2_mean(coe_bad, t_arr), ...
                'TWRNFC:orbit:InvalidElement');
            coe_bad = coe0; coe_bad.e = 1.0;
            testCase.verifyError(@() orbit.propagate_J2_mean(coe_bad, t_arr), ...
                'TWRNFC:orbit:InvalidElement');
            t_bad = [0; NaN];
            testCase.verifyError(@() orbit.propagate_J2_mean(coe0, t_bad), ...
                'TWRNFC:orbit:InvalidTime');
            testCase.verifyError(@() orbit.propagate_J2_mean(coe0, t_arr, 'include_drag', true), ...
                'TWRNFC:orbit:NotImplemented');
        end
    end

end

function d = angle_diff(a, b)
d = mod(a - b + pi, 2 * pi) - pi;
end
