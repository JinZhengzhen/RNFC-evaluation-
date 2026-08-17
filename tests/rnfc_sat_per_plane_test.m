classdef rnfc_sat_per_plane_test < matlab.unittest.TestCase
    %RNFC_SAT_PER_PLANE_TEST Unit tests for rnfc.sat_per_plane (He et al. 2025 Eq. (13)).

    methods (Test)
        function test_fig4_example(testCase)
            % arg=31, gcd(6,31)=1, Nso=6/1=6 (Fig. 4).
            Nso = rnfc.sat_per_plane(8, 2, 5, 3, 6);
            testCase.verifyEqual(Nso, 6, 'AbsTol', 0);
        end

        function test_fh_examples(testCase)
            testCase.verifyEqual(rnfc.sat_per_plane(8, 2, 5, 0, 6), 3, 'AbsTol', 0);
            testCase.verifyEqual(rnfc.sat_per_plane(8, 2, 5, 1, 6), 2, 'AbsTol', 0);
            testCase.verifyEqual(rnfc.sat_per_plane(8, 2, 5, 2, 6), 3, 'AbsTol', 0);
        end

        function test_full_nfc_degenerate(testCase)
            testCase.verifyEqual(rnfc.sat_per_plane(11, 1, 5, 0, 6), 6, 'AbsTol', 0);
        end

        function test_random_divisibility_nd(testCase)
            rng_stream = RandStream('mt19937ar', 'Seed', 42);
            for k = 1:100
                Nd = randi(rng_stream, [2, 40]);
                Fd = randi(rng_stream, [1, 25]);
                Fn = randi(rng_stream, [1, Fd]);
                tries = 0;
                while gcd(Fn, Fd) ~= 1 && tries < 400
                    Fn = randi(rng_stream, [1, Fd]);
                    tries = tries + 1;
                end
                testCase.verifyEqual(gcd(Fn, Fd), 1, 'AbsTol', 0);
                NOmega = randi(rng_stream, [1, 60]);
                Fh = randi(rng_stream, [0, Nd - 1]);
                Nso = rnfc.sat_per_plane(NOmega, Fn, Fd, Fh, Nd);
                testCase.verifyEqual(mod(Nd, Nso), 0, 'AbsTol', 0);
            end
        end

        function test_boundary_same_as_config_number(testCase)
            testCase.verifyError(@() rnfc.sat_per_plane(8, 4, 6, 0, 6), 'TWRNFC:rnfc:NotCoprime');
            testCase.verifyError(@() rnfc.sat_per_plane(8, 2, 5, -1, 6), 'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.sat_per_plane(8, 2, 5, 6, 6), 'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.sat_per_plane(0, 2, 5, 0, 6), 'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.sat_per_plane(8, 2, 5, 0, 0), 'TWRNFC:rnfc:InvalidInput');
            testCase.verifyError(@() rnfc.sat_per_plane(8, 1.2, 5, 0, 6), 'TWRNFC:rnfc:InvalidInput');
        end
    end

end
