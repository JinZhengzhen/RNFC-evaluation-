classdef rnfc_params_to_constellation_test < matlab.unittest.TestCase
    %RNFC_PARAMS_TO_CONSTELLATION_TEST Unit tests for rnfc.params_to_constellation.

    methods (Test)
        function test_fig4_example_build(testCase)
            % Fig. 4 (He et al. 2025): Ns = Fd * numel(eta) = 5 * 2 = 10 (Eq. (20) indexing).
            params = struct( ...
                'Ns', 10, 'Np', 11, 'Nd', 6, 'NOmega', 8, ...
                'Fn', 2, 'Fd', 5, 'Fh', 3, ...
                'eta', [1, 2], 'k_shift', 3);
            orbit_common = struct( ...
                'a', 7000000, 'e', 0.001, 'i', deg2rad(80), 'argp', 0);

            const = rnfc.params_to_constellation(params, orbit_common);

            testCase.verifyEqual(numel(const.sats), 10);
            testCase.verifyEqual([const.sats.id], 1:10);

            for k = 1:10
                testCase.verifyEqual(const.sats(k).coe.a, 7000000);
                testCase.verifyEqual(const.sats(k).coe.e, 0.001);
                testCase.verifyEqual(const.sats(k).coe.i, deg2rad(80));
                testCase.verifyEqual(const.sats(k).coe.argp, 0);
            end

            testCase.verifyEqual(const.meta.type, 'RNFC');
            testCase.verifyLessThan(abs(const.meta.Nrange_ratio - 8 / 11), 1e-12);
            testCase.verifyEqual(const.epoch_utc.TimeZone, 'UTC');
        end

        function test_kep2cart_integration_first_satellite(testCase)
            params = struct( ...
                'Ns', 10, 'Np', 11, 'Nd', 6, 'NOmega', 8, ...
                'Fn', 2, 'Fd', 5, 'Fh', 3, ...
                'eta', [1, 2], 'k_shift', 3);
            orbit_common = struct( ...
                'a', 7000000, 'e', 0.001, 'i', deg2rad(80), 'argp', 0);
            const = rnfc.params_to_constellation(params, orbit_common);

            mu = 3.986004418e14;
            [r, ~] = orbit.kep2cart(const.sats(1).coe, mu);

            testCase.verifySize(r, [3, 1]);
            testCase.verifyTrue(all(isfinite(r)));
            nr = norm(r);
            testCase.verifyGreaterThan(nr, const.sats(1).coe.a * 0.99);
            testCase.verifyLessThan(nr, const.sats(1).coe.a * 1.01);
        end

        function test_Nrange_ratio_values(testCase)
            orbit_common = struct('a', 7000000, 'e', 0.001, 'i', deg2rad(80), 'argp', 0);

            params_a = struct( ...
                'Ns', 5, 'Np', 11, 'Nd', 6, 'NOmega', 8, ...
                'Fn', 2, 'Fd', 5, 'Fh', 3, ...
                'eta', [1], 'k_shift', 3);
            ca = rnfc.params_to_constellation(params_a, orbit_common);
            testCase.verifyLessThan(abs(ca.meta.Nrange_ratio - 8 / 11), 1e-12);

            params_b = struct( ...
                'Ns', 5, 'Np', 11, 'Nd', 6, 'NOmega', 11, ...
                'Fn', 1, 'Fd', 5, 'Fh', 1, ...
                'eta', [1], 'k_shift', 0);
            cb = rnfc.params_to_constellation(params_b, orbit_common);
            testCase.verifyEqual(cb.meta.Nrange_ratio, 1.0);
        end

        function test_boundary_errors(testCase)
            orbit_ok = struct('a', 7000000, 'e', 0.001, 'i', deg2rad(80), 'argp', 0);
            params_ok = struct( ...
                'Ns', 10, 'Np', 11, 'Nd', 6, 'NOmega', 8, ...
                'Fn', 2, 'Fd', 5, 'Fh', 3, ...
                'eta', [1, 2], 'k_shift', 3);

            params_bad = params_ok;
            params_bad = rmfield(params_bad, 'k_shift');
            testCase.verifyError(@() rnfc.params_to_constellation(params_bad, orbit_ok), ...
                'TWRNFC:rnfc:InvalidInput');

            orbit_bad = orbit_ok;
            orbit_bad.a = 6378137;
            testCase.verifyError(@() rnfc.params_to_constellation(params_ok, orbit_bad), ...
                'TWRNFC:rnfc:InvalidElement');

            orbit_bad = orbit_ok;
            orbit_bad.e = 1.0;
            testCase.verifyError(@() rnfc.params_to_constellation(params_ok, orbit_bad), ...
                'TWRNFC:rnfc:InvalidElement');

            orbit_bad = orbit_ok;
            orbit_bad.i = pi + 0.1;
            testCase.verifyError(@() rnfc.params_to_constellation(params_ok, orbit_bad), ...
                'TWRNFC:rnfc:InvalidElement');

            params_bad = params_ok;
            params_bad.Ns = 99;
            testCase.verifyError(@() rnfc.params_to_constellation(params_bad, orbit_ok), ...
                'TWRNFC:rnfc:InvalidInput');
        end
    end

end
