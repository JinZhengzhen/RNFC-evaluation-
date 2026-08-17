classdef opt_build_design_space_test < matlab.unittest.TestCase
    %OPT_BUILD_DESIGN_SPACE_TESTS  Stage-4 design space (He 2025 §III-B).

    methods (Test)
        function test_basic_scalar_Ns(testCase)
            bounds = struct('Np', 89, 'Nd', 6, 'I_deg', 80, 'alpha_deg', 60, 'N_s', 20);
            ds = opt.build_design_space(bounds);
            testCase.verifyEqual(ds.N_s_range, [20, 20]);
            testCase.verifyFalse(isempty(ds.F_d_candidates));
            testCase.verifyEqual(ds.NOmega_candidates, 1:89);
        end

        function test_Ns_range_and_coprime_Fn(testCase)
            bounds = struct('Np', 89, 'Nd', 6, 'I_deg', 80, 'alpha_deg', 60, 'N_s', [15, 25]);
            ds = opt.build_design_space(bounds);
            testCase.verifyEqual(ds.N_s_range, [15, 25]);
            for iFd = 1:numel(ds.F_d_candidates)
                Fd = ds.F_d_candidates(iFd);
                fn = ds.F_n_map(Fd);
                testCase.verifyTrue(all(arrayfun(@(x) gcd(x, Fd) == 1, fn)));
            end
        end

        function test_Np_Nd_not_coprime_errors(testCase)
            bounds = struct('Np', 4, 'Nd', 6, 'I_deg', 80, 'alpha_deg', 60, 'N_s', 10);
            testCase.verifyError(@() opt.build_design_space(bounds), 'TWRNFC:opt:NotCoprime');
        end
    end

end
