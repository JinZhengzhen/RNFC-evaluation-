classdef opt_exhaustive_test < matlab.unittest.TestCase
    %OPT_EXHAUSTIVE_TEST  Enumeration vs enumerate_design_params.

    methods (Test)
        function test_toy_space_count_matches_enum(testCase)
            bounds = struct( ...
                'Np', 11, 'Nd', 6, 'I_deg', 80, 'alpha_deg', 60, ...
                'N_s', [10, 12], 'F_d', 5, 'NOmega', 8);
            ds = opt.build_design_space(bounds);
            plist = opt.enumerate_design_params(ds);
            evalFcn = @(~) rand();
            opts = struct('use_parallel', false, 'max_eval', inf, 'verbose', false);
            [~, allRes] = opt.exhaustive(ds, evalFcn, opts);
            testCase.verifyEqual(numel(allRes), numel(plist));
        end

        function test_empty_candidates_returns_empty(testCase)
            bounds = struct( ...
                'Np', 11, 'Nd', 6, 'I_deg', 80, 'alpha_deg', 60, ...
                'N_s', [10, 12], 'F_d', 7);
            ds = opt.build_design_space(bounds);
            testCase.verifyTrue(opt.enumerate_design_params(ds, 'countOnly', true) == 0);
            opts = struct('use_parallel', false, 'verbose', false);
            [best, allRes] = opt.exhaustive(ds, @(p) p.Ns, opts);
            testCase.verifyTrue(isempty(allRes));
            testCase.verifyTrue(isempty(best.params));
            testCase.verifyTrue(isinf(best.score));
        end
    end

end
