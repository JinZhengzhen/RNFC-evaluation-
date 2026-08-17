classdef rnfc_build_omega_M_test < matlab.unittest.TestCase
    %RNFC_BUILD_OMEGA_M_TEST Fig. 4 / Eq. (20) tests for rnfc.build_omega_M.

    methods (Test)
        function test_fig4_paper_small_example(testCase)
            params = struct( ...
                'Ns', 10, 'Np', 11, 'Nd', 6, 'NOmega', 8, ...
                'Fn', 2, 'Fd', 5, 'Fh', 3, ...
                'eta', [1, 2], 'k_shift', 3);
            [OmegaM, meta] = rnfc.build_omega_M(params);

            testCase.verifySize(OmegaM, [2, 10]);
            testCase.verifyTrue(all(OmegaM(1, :) >= 0 & OmegaM(1, :) < 2 * pi));
            testCase.verifyTrue(all(OmegaM(2, :) >= 0 & OmegaM(2, :) < 2 * pi));

            testCase.verifyLessThan(abs(OmegaM(1, 1) - 0), 1e-12);
            testCase.verifyLessThan(abs(OmegaM(2, 1) - 0), 1e-12);

            testCase.verifyLessThan(abs(OmegaM(1, 2) - 0), 1e-12);
            testCase.verifyLessThan(abs(OmegaM(2, 2) - pi / 3), 1e-12);

            testCase.verifyLessThan(abs(OmegaM(1, 3) - 16 * pi / 55), 1e-12);
            testCase.verifyLessThan(abs(OmegaM(2, 3) - 4 * pi / 5), 1e-12);

            testCase.verifyLessThan(abs(OmegaM(1, 4) - 16 * pi / 55), 1e-12);
            testCase.verifyLessThan(abs(OmegaM(2, 4) - 17 * pi / 15), 1e-12);

            testCase.verifyEqual(meta.Nso, 6);
            testCase.verifyEqual(meta.Nc, 3);
            testCase.verifyEqual(meta.Nnso, 2);
            testCase.verifyEqual(meta.Ns_check, 10);
            testCase.verifyEqual(meta.sym_eta, rnfc.necklace_symmetry([1, 2], 6));
        end

        function test_full_NFC_NOmega_equals_Np_RAAN_ladder(testCase)
            params = struct( ...
                'Ns', 10, 'Np', 11, 'Nd', 6, 'NOmega', 11, ...
                'Fn', 1, 'Fd', 5, 'Fh', 1, ...
                'eta', [1, 2], 'k_shift', 0);
            [OmegaM, ~] = rnfc.build_omega_M(params);

            vals = (0:(params.Fd - 1)) * (2 * pi / params.Fd);
            tol = 1e-10;
            for v = vals
                mask = abs(OmegaM(1, :) - v) < tol;
                testCase.verifyEqual(sum(mask), numel(params.eta));
            end
        end

        function test_params_to_constellation_matches_OmegaM(testCase)
            params = struct( ...
                'Ns', 10, 'Np', 11, 'Nd', 6, 'NOmega', 8, ...
                'Fn', 2, 'Fd', 5, 'Fh', 3, ...
                'eta', [1, 2], 'k_shift', 3);
            [OmegaM, ~] = rnfc.build_omega_M(params);
            orbit_common = struct('a', 7e6, 'e', 0.001, 'i', deg2rad(80), 'argp', 0);
            const = rnfc.params_to_constellation(params, orbit_common);

            RAAN_row = arrayfun(@(s) s.coe.RAAN, const.sats);
            M_row = arrayfun(@(s) s.coe.M, const.sats);
            testCase.verifyTrue(max(abs(RAAN_row - OmegaM(1, :))) < 1e-15);
            testCase.verifyTrue(max(abs(M_row - OmegaM(2, :))) < 1e-15);
        end

        function test_inconsistent_k_shift_errors(testCase)
            params = struct( ...
                'Ns', 10, 'Np', 11, 'Nd', 6, 'NOmega', 8, ...
                'Fn', 2, 'Fd', 5, 'Fh', 3, ...
                'eta', [1, 2], 'k_shift', 1);
            testCase.verifyError(@() rnfc.build_omega_M(params), 'TWRNFC:rnfc:InconsistentNecklace');
        end

        function test_Ns_mismatch_errors(testCase)
            params = struct( ...
                'Ns', 11, 'Np', 11, 'Nd', 6, 'NOmega', 8, ...
                'Fn', 2, 'Fd', 5, 'Fh', 3, ...
                'eta', [1, 2], 'k_shift', 3);
            testCase.verifyError(@() rnfc.build_omega_M(params), 'TWRNFC:rnfc:InvalidInput');
        end

        function test_angle_wrap_bounds(testCase)
            params = struct( ...
                'Ns', 10, 'Np', 11, 'Nd', 6, 'NOmega', 8, ...
                'Fn', 2, 'Fd', 5, 'Fh', 3, ...
                'eta', [1, 2], 'k_shift', 3);
            OmegaM = rnfc.build_omega_M(params);
            testCase.verifyTrue(all(OmegaM(:) >= 0));
            testCase.verifyTrue(all(OmegaM(:) < 2 * pi));
        end

        function test_boundary_invalid_inputs(testCase)
            base = struct( ...
                'Ns', 10, 'Np', 11, 'Nd', 6, 'NOmega', 8, ...
                'Fn', 2, 'Fd', 5, 'Fh', 3, ...
                'eta', [1, 2], 'k_shift', 3);

            p = rmfield(base, 'Fh');
            testCase.verifyError(@() rnfc.build_omega_M(p), 'TWRNFC:rnfc:InvalidInput');

            b = base;
            b.Fn = 2;
            b.Fd = 4;
            testCase.verifyError(@() rnfc.build_omega_M(b), 'TWRNFC:rnfc:NotCoprime');

            b = base;
            b.NOmega = 0;
            testCase.verifyError(@() rnfc.build_omega_M(b), 'TWRNFC:rnfc:InvalidInput');

            b = base;
            b.NOmega = 12;
            testCase.verifyError(@() rnfc.build_omega_M(b), 'TWRNFC:rnfc:InvalidInput');

            b = base;
            b.eta = [1, 7];
            testCase.verifyError(@() rnfc.build_omega_M(b), 'TWRNFC:rnfc:InvalidInput');

            b = base;
            b.Np = 12;
            b.Nd = 6;
            testCase.verifyError(@() rnfc.build_omega_M(b), 'TWRNFC:rnfc:NotCoprime');
        end
    end

end
