classdef paper_true_geometry_test < matlab.unittest.TestCase
    %PAPER_TRUE_GEOMETRY_TEST  Independent PDOP geometry (no navperf dependency).

    methods (Test)
        function test_orthogonal_geometry_pdop(~)
            % 手工构造几何矩阵（不调用 navperf）
            H = [
                1 0 0 1;
                0 1 0 1;
                0 0 1 1;
               -1 -1 -1 1
            ];

            Q = inv(H' * H);
            pdop = sqrt(Q(1,1) + Q(2,2) + Q(3,3));

            % 对称四元几何 + 单钟差列：PDOP = 1.5（手工推导，非 navperf）
            expected = 1.5;

            assert(abs(pdop - expected) < 0.2, ...
                'Independent PDOP test failed');
        end
    end
end
