classdef rnfc_necklace_generate_test < matlab.unittest.TestCase
    %RNFC_NECKLACE_GENERATE_TEST Unit tests for rnfc.necklace_generate (FKM binary necklaces).

    methods (Test)
        function test_N2_example_Nso3(testCase)
            neckSet = rnfc.necklace_generate(3);
            testCase.verifyEqual(numel(neckSet), 4);
            testCase.verifyEmpty(neckSet{1});

            sz = sort(cellfun(@numel, neckSet(:)));
            testCase.verifyEqual(sz(:).', [0, 1, 2, 3]);

            has_singleton = false;
            has_doubleton = false;
            has_triple = false;
            for k = 1:4
                c = neckSet{k};
                if numel(c) == 1
                    has_singleton = true;
                    testCase.verifyGreaterThanOrEqual(c, 1);
                    testCase.verifyLessThanOrEqual(c, 3);
                elseif numel(c) == 2
                    has_doubleton = true;
                    testCase.verifyEqual(numel(unique(c)), 2);
                elseif numel(c) == 3
                    has_triple = true;
                    testCase.verifyEqual(sort(c(:)).', [1, 2, 3]);
                end
            end
            testCase.verifyTrue(has_singleton && has_doubleton && has_triple);
        end

        function test_burnside_counts_OEIS_A000031(testCase)
            expected = [2, 3, 4, 6, 8, 14, 20, 36, 60, 108, 188, 352];
            for Nso = 1:12
                neckSet = rnfc.necklace_generate(Nso);
                testCase.verifyEqual(numel(neckSet), expected(Nso), ...
                    sprintf('Count mismatch at Nso=%d', Nso));
            end
        end

        function test_fig4_contains_eta12_class(testCase)
            neckSet = rnfc.necklace_generate(6);
            testCase.verifyEqual(numel(neckSet), 14);
            found = false;
            for k = 1:numel(neckSet)
                if rnfc_necklace_generate_test.sameNecklaceClass(neckSet{k}, [1, 2], 6)
                    found = true;
                    break;
                end
            end
            testCase.verifyTrue(found);
        end

        function test_uniqueness_Nso8(testCase)
            neckSet = rnfc.necklace_generate(8);
            testCase.verifyEqual(numel(neckSet), 36);
            keys = strings(numel(neckSet), 1);
            for k = 1:numel(neckSet)
                c = neckSet{k};
                if isempty(c)
                    keys(k) = "__EMPTY__";
                else
                    keys(k) = sprintf('%d_', c(:).');
                end
            end
            testCase.verifyEqual(numel(unique(keys)), numel(keys));
        end

        function test_monotonicity_and_bounds_Nso4(testCase)
            neckSet = rnfc.necklace_generate(4);
            for k = 1:numel(neckSet)
                c = neckSet{k};
                if isempty(c)
                    continue;
                end
                testCase.verifyEqual(c, sort(c));
                testCase.verifyGreaterThanOrEqual(min(c), 1);
                testCase.verifyLessThanOrEqual(max(c), 4);
                testCase.verifyEqual(numel(c), numel(unique(c)));
            end
        end

        function test_rotation_pairs_distinct_Nso5(testCase)
            Nso = 5;
            neckSet = rnfc.necklace_generate(Nso);
            n = numel(neckSet);
            for i = 1:n
                for j = i + 1:n
                    testCase.verifyFalse(rnfc_necklace_generate_test.sameNecklaceClass( ...
                        neckSet{i}, neckSet{j}, Nso));
                end
            end
        end

        function test_reproducible_order(testCase)
            n1 = rnfc.necklace_generate(8);
            n2 = rnfc.necklace_generate(8);
            testCase.verifyTrue(isequal(n1, n2));
        end

        function test_boundary_invalid_and_Nso1(testCase)
            testCase.verifyError(@() rnfc.necklace_generate(0), 'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.necklace_generate(-1), 'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.necklace_generate(1.5), 'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.necklace_generate(31), 'TWRNFC:rnfc:InvalidInput');

            u = rnfc.necklace_generate(1);
            testCase.verifyEqual(numel(u), 2);
            testCase.verifyEmpty(u{1});
            testCase.verifyEqual(u{2}, [1]);
        end
    end

    methods (Static, Access = private)
        function tf = sameNecklaceClass(C, T, Nso)
            % True iff cyclic rotations map sorted label sets C and T to the same necklace.
            if isempty(C) && isempty(T)
                tf = true;
                return;
            end
            if xor(isempty(C), isempty(T))
                tf = false;
                return;
            end
            C = sort(C(:).');
            T = sort(T(:).');
            if numel(C) ~= numel(T)
                tf = false;
                return;
            end
            for r = 1:Nso
                Cr = sort(mod(C + r - 1, Nso) + 1);
                if isequal(Cr, T)
                    tf = true;
                    return;
                end
            end
            tf = false;
        end
    end

end
