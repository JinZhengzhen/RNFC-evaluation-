classdef rnfc_stratified_sample_indices_test < matlab.unittest.TestCase
    %RNFC_STRATIFIED_SAMPLE_INDICES_TEST  Deterministic S03a sampling.

    methods (Test)
        function test_min_per_Fd_wins_over_max_configs(testCase)
            C = rnfc_stratified_sample_indices_test.makeConfigs([3, 10, 12], [1, 2, 4]);
            [idx, plan] = rnfc.stratified_sample_indices(C, struct( ...
                'mode', "stratified", 'max_configs', 8, 'min_per_Fd', 5));
            T = struct2table(plan);

            testCase.verifyEqual(numel(unique(idx)), numel(idx));
            testCase.verifyEqual(numel(idx), 13); % 3 + 5 + 5, exceeding max by design.
            testCase.verifyEqual(sum(T.Fd == 1), 3);
            testCase.verifyEqual(sum(T.Fd == 2), 5);
            testCase.verifyEqual(sum(T.Fd == 4), 5);
            testCase.verifyTrue(all(T.n_layer_sampled(T.Fd == 2) == 5));
        end

        function test_deterministic_repeat(testCase)
            C = rnfc_stratified_sample_indices_test.makeConfigs([8, 8, 8], [1, 2, 8]);
            opts = struct('mode', "stratified", 'max_configs', 18, ...
                'min_per_Fd', 5, 'seed', 20260504);
            [idx1, plan1] = rnfc.stratified_sample_indices(C, opts);
            [idx2, plan2] = rnfc.stratified_sample_indices(C, opts);

            testCase.verifyEqual(idx1, idx2);
            testCase.verifyEqual(struct2table(plan1), struct2table(plan2));
        end

        function test_quantile_spread_within_large_layer(testCase)
            C = rnfc_stratified_sample_indices_test.makeConfigs(20, 5);
            [~, plan] = rnfc.stratified_sample_indices(C, struct( ...
                'mode', "stratified", 'max_configs', 5, 'min_per_Fd', 5));
            ratios = [plan.NOmega_ratio].';

            testCase.verifyLessThanOrEqual(min(ratios), 0.1);
            testCase.verifyGreaterThanOrEqual(max(ratios), 0.9);
            testCase.verifyGreaterThan(numel(unique(round(ratios, 3))), 3);
        end

        function test_all_mode_returns_everything(testCase)
            C = rnfc_stratified_sample_indices_test.makeConfigs([4, 5], [1, 3]);
            [idx, plan] = rnfc.stratified_sample_indices(C, struct('mode', "all"));

            testCase.verifyEqual(idx, (1:numel(C)).');
            testCase.verifyEqual(numel(plan), numel(C));
            testCase.verifyTrue(all(string({plan.selection_reason}.') == "all"));
        end
    end

    methods (Static, Access = private)
        function C = makeConfigs(counts, fds)
            counts = counts(:).';
            fds = fds(:).';
            n = sum(counts);
            blank = struct('Ns', 60, 'Np', 89, 'Nd', 6, 'NOmega', 1, ...
                'Fn', 1, 'Fd', 1, 'Fh', 0, 'eta', 1, 'k_shift', 0);
            C = repmat(blank, n, 1);
            ix = 0;
            for g = 1:numel(counts)
                for k = 1:counts(g)
                    ix = ix + 1;
                    C(ix).Fd = fds(g);
                    C(ix).NOmega = max(1, round(1 + (k - 1) * 88 / max(1, counts(g) - 1)));
                    C(ix).eta = 1:max(1, C(ix).Ns / C(ix).Fd);
                end
            end
        end
    end
end
