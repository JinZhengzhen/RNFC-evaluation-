classdef rnfc_necklace_symmetry_test < matlab.unittest.TestCase
    %RNFC_NECKLACE_SYMMETRY_TEST Unit tests for rnfc.necklace_symmetry (He et al. 2025 Eq. (15)).

    methods (Test)
        function test_fig4_eta12_Nso6(testCase)
            testCase.verifyEqual(rnfc.necklace_symmetry([1, 2], 6), 6, 'AbsTol', 0);
        end

        function test_full_set(testCase)
            testCase.verifyEqual(rnfc.necklace_symmetry(1:6, 6), 1, 'AbsTol', 0);
        end

        function test_singleton(testCase)
            testCase.verifyEqual(rnfc.necklace_symmetry([1], 6), 6, 'AbsTol', 0);
        end

        function test_uniform_spacing_pairs(testCase)
            testCase.verifyEqual(rnfc.necklace_symmetry([1, 4], 6), 3, 'AbsTol', 0);
            testCase.verifyEqual(rnfc.necklace_symmetry([1, 3, 5], 6), 2, 'AbsTol', 0);
        end

        function test_random_divisibility_property(testCase)
            rng_stream = RandStream('mt19937ar', 'Seed', 42);
            for k = 1:100
                Nso = randi(rng_stream, [3, 12]);
                nn = randi(rng_stream, [1, Nso]);
                eta = sort(randperm(Nso, nn)).';
                sym = rnfc.necklace_symmetry(eta, Nso);
                testCase.verifyEqual(mod(Nso, sym), 0, 'AbsTol', 0);
            end
        end

        function test_boundary_and_unsorted_eta(testCase)
            testCase.verifyError(@() rnfc.necklace_symmetry([1, 7], 6), 'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.necklace_symmetry([1, 1], 6), 'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.necklace_symmetry([], 6), 'TWRNFC:rnfc:InvalidInput');

            s_sorted = rnfc.necklace_symmetry([1, 2], 6);
            s_perm = rnfc.necklace_symmetry([2, 1], 6);
            testCase.verifyEqual(s_perm, s_sorted, 'AbsTol', 0);
        end
    end

end
