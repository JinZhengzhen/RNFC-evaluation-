classdef rnfc_enumerate_all_test < matlab.unittest.TestCase
    %RNFC_ENUMERATE_ALL_TEST Part A tests for rnfc.enumerate_all (Fig. 5 skeleton).

    methods (Test)
        function test_small_Ns4_complete_properties(testCase)
            constSet = rnfc.enumerate_all(4, [11, 6]);
            testCase.verifyTrue(isstruct(constSet));

            for i = 1:numel(constSet)
                p = constSet(i);
                testCase.verifyEqual(p.Ns, 4);
                testCase.verifyEqual(p.Np, 11);
                testCase.verifyEqual(p.Nd, 6);
                testCase.verifyEqual(p.Fd * numel(p.eta), 4);
                testCase.verifyTrue(rnfc.consistency_check(p.eta, p.k_shift, p.Fd, ...
                    rnfc.config_number(p.NOmega, p.Fn, p.Fd, p.Fh, p.Nd), ...
                    rnfc.sat_per_plane(p.NOmega, p.Fn, p.Fd, p.Fh, p.Nd)));
            end
        end

        function test_Ns10_contains_fig4_example(testCase)
            % Fig. 4 geometry: compare (Ω,M) multiset fingerprint (dedupe-safe).
            constSet = rnfc.enumerate_all(10, [11, 6]);
            fpFig = rnfc_enumerate_all_test.omegaFingerprintSingle(rnfc_enumerate_all_test.fig4_reference_params());
            fps = rnfc_enumerate_all_test.omegaFingerprints(constSet);
            testCase.verifyTrue(any(fps == fpFig));
        end

        function test_field_integrity_Ns10(testCase)
            constSet = rnfc.enumerate_all(10, [11, 6]);
            req = {'Ns', 'Np', 'Nd', 'NOmega', 'Fn', 'Fd', 'Fh', 'eta', 'k_shift'};
            for i = 1:numel(constSet)
                p = constSet(i);
                for r = 1:numel(req)
                    testCase.verifyTrue(isfield(p, req{r}));
                end
                testCase.verifyTrue(isfinite(p.Ns));
                testCase.verifyTrue(isfinite(p.Np));
                testCase.verifyTrue(isfinite(p.Nd));
                testCase.verifyTrue(isfinite(p.NOmega));
                testCase.verifyTrue(isfinite(p.Fn));
                testCase.verifyTrue(isfinite(p.Fd));
                testCase.verifyTrue(isfinite(p.Fh));
                testCase.verifyTrue(isfinite(p.k_shift));
                testCase.verifyTrue(all(isfinite(p.eta)));
            end
        end

        function test_build_omega_M_on_first_entry(testCase)
            constSet = rnfc.enumerate_all(10, [11, 6]);
            testCase.verifyGreaterThan(numel(constSet), 0);
            [OmegaM, meta] = rnfc.build_omega_M(constSet(1)); %#ok<NASGU>
            testCase.verifySize(OmegaM, [2, constSet(1).Ns]);
        end

        function test_opts_Nso_max_subset(testCase)
            fullSet = rnfc.enumerate_all(4, [11, 6]);
            partSet = rnfc.enumerate_all(4, [11, 6], struct('Nso_max', 2));
            testCase.verifyLessThanOrEqual(numel(partSet), numel(fullSet));
        end

        function test_boundary_errors_and_empty(testCase)
            testCase.verifyError(@() rnfc.enumerate_all(3, [11, 6]), 'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.enumerate_all(10, [4, 6]), 'TWRNFC:rnfc:NotCoprime');

            emptySet = rnfc.enumerate_all(10, [11, 6], struct('Nso_max', 0));
            testCase.verifyEqual(numel(emptySet), 0);
            fn = fieldnames(emptySet);
            testCase.verifyEqual(numel(fn), 9);
        end

        function test_fig6_case_reasonable_config_count(testCase)
            % §IV-A Fig. 6 scale: weak cardinality band (exact RNFC count not stated in paper).
            constSet = rnfc.enumerate_all(20, [89, 6], 'deduplicate', true);
            n = numel(constSet);
            testCase.verifyGreaterThan(n, 50);
            testCase.verifyLessThan(n, 5000);
        end

        function test_deduplicate_reduces_or_preserves_and_unique_fingerprints(testCase)
            constSet_dedup = rnfc.enumerate_all(4, [11, 6], 'deduplicate', true);
            constSet_full = rnfc.enumerate_all(4, [11, 6], 'deduplicate', false);
            testCase.verifyLessThanOrEqual(numel(constSet_dedup), numel(constSet_full));

            fp = rnfc_enumerate_all_test.omegaFingerprints(constSet_dedup);
            testCase.verifyEqual(numel(unique(fp)), numel(fp));
        end

        function test_fig4_still_present_after_dedup(testCase)
            constSet = rnfc.enumerate_all(10, [11, 6], 'deduplicate', true);
            fpFig = rnfc_enumerate_all_test.omegaFingerprintSingle(rnfc_enumerate_all_test.fig4_reference_params());
            fps = rnfc_enumerate_all_test.omegaFingerprints(constSet);
            testCase.verifyTrue(any(fps == fpFig));
        end

        function test_fig8_raan_fraction_candidates_exist(testCase)
            constSet = rnfc.enumerate_all(20, [89, 6], 'deduplicate', true);
            ratio = arrayfun(@(p) p.NOmega / p.Np, constSet);
            candidates = constSet(ratio >= 0.55 & ratio <= 0.65);
            testCase.verifyGreaterThan(numel(candidates), 0);
        end
    end

    methods (Static, Access = private)
        function p = fig4_reference_params()
            % Known admissible Fig. 4 tuple (η is necklace representative in class {1,2}).
            p = struct('Ns', 10, 'Np', 11, 'Nd', 6, 'NOmega', 8, ...
                'Fn', 2, 'Fd', 5, 'Fh', 3, 'eta', [5, 6], 'k_shift', 3);
        end

        function s = omegaFingerprintSingle(p)
            [OmegaM, ~] = rnfc.build_omega_M(p);
            sorted = sortrows(OmegaM.');
            sorted = round(sorted, 9);
            s = string(jsonencode(sorted));
        end

        function fp = omegaFingerprints(S)
            n = numel(S);
            fp = strings(n, 1);
            for k = 1:n
                [OmegaM, ~] = rnfc.build_omega_M(S(k));
                sorted = sortrows(OmegaM.');
                sorted = round(sorted, 9);
                fp(k) = string(jsonencode(sorted));
            end
        end

    end

end