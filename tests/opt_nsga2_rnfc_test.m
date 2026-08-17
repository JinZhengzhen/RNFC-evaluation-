classdef opt_nsga2_rnfc_test < matlab.unittest.TestCase
    %OPT_NSGA2_RNFC_TEST  gamultiobj smoke + Pareto vs exhaustive (toy space).

    methods (Test)
        function test_small_run_nonempty(testCase)
            testCase.assumeNotEmpty(which('gamultiobj'));

            rng(42, 'twister');
            bounds = struct( ...
                'Np', 11, 'Nd', 6, 'I_deg', 80, 'alpha_deg', 60, ...
                'N_s', [10, 14], 'F_d', 5, 'NOmega', 8);
            ds = opt.build_design_space(bounds);
            obj3 = @(p) [double(p.Ns), double(p.Fd), double(p.NOmega)];
            opts = struct('population_size', 20, 'generations', 5, ...
                'pareto_fraction', 0.35, 'use_parallel', false);
            [pf, ppar, ~] = opt.nsga2_rnfc(ds, obj3, opts);
            testCase.verifyNotEmpty(pf);
            testCase.verifyEqual(size(pf, 1), size(ppar, 1));
        end

        function test_pareto_subset_of_exhaustive_front(testCase)
            testCase.assumeNotEmpty(which('gamultiobj'));

            rng(7, 'twister');
            bounds = struct( ...
                'Np', 11, 'Nd', 6, 'I_deg', 80, 'alpha_deg', 60, ...
                'N_s', [10, 12], 'F_d', 5, 'NOmega', 8);
            ds = opt.build_design_space(bounds);
            obj3 = @(p) [double(p.Ns), double(p.Fd), double(p.NOmega)];

            plist = opt.enumerate_design_params(ds);
            Y = zeros(numel(plist), 3);
            for i = 1:numel(plist)
                Y(i, :) = obj3(plist(i));
            end
            idx_nd = pareto_front_indices(Y);

            opts = struct('population_size', 25, 'generations', 8, ...
                'use_parallel', false, 'penalty', 1e9);
            [pf, ~, ~] = opt.nsga2_rnfc(ds, obj3, opts);

            for r = 1:size(pf, 1)
                y = pf(r, :);
                if all(y >= 1e8)
                    continue
                end
                testCase.verifyTrue(is_on_pareto_of_set(y, Y), ...
                    sprintf('Row %d not on exhaustive Pareto hull.', r));
            end
            testCase.verifyTrue(size(pf, 1) >= 1);
            testCase.verifyGreaterThanOrEqual(numel(idx_nd), 1);
        end
    end

end

function tf = is_on_pareto_of_set(y, Y)
% True if no row of Y strictly dominates y (standard Pareto membership in minimization).

tf = true;
for i = 1:size(Y, 1)
    if all(Y(i, :) <= y + 1e-9) && any(Y(i, :) < y - 1e-9)
        tf = false;
        return
    end
end
end

function idx = pareto_front_indices(Y)
n = size(Y, 1);
keep = true(n, 1);
for i = 1:n
    for j = 1:n
        if i == j
            continue
        end
        if all(Y(j, :) <= Y(i, :) + 1e-9) && any(Y(j, :) < Y(i, :) - 1e-9)
            keep(i) = false;
            break
        end
    end
end
idx = find(keep);
end
