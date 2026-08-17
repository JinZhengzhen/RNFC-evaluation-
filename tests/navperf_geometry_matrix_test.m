classdef navperf_geometry_matrix_test < matlab.unittest.TestCase
    %NAVPERF_GEOMETRY_MATRIX_TEST  Geometry matrix construction (ENU / multi-clock).

    methods (Test)
        function test_LEO_GPS_shape_and_PDOP_improves(testCase)
            A = 6378137;
            user = A * [cosd(39.9) * cosd(116.4); cosd(39.9) * sind(116.4); sind(39.9)];
            rng(42);
            dirs = randn(3, 8);
            dirs = dirs ./ vecnorm(dirs, 2, 1);
            sat = user + 2.2e7 .* dirs;
            sys = [repmat("GPS", 4, 1); repmat("LEO", 4, 1)];
            o = struct('system_id', sys, 'clock_per_system', true, 'frame', "ENU");
            H8 = navperf.geometry_matrix(sat, user, o);
            testCase.verifySize(H8, [8, 5]);

            o4 = struct('system_id', sys(1:4), 'clock_per_system', true, 'frame', "ENU");
            H4 = navperf.geometry_matrix(sat(:, 1:4), user, o4);
            testCase.verifySize(H4, [4, 4]);

            d8 = navperf.compute_DOP(H8);
            d4 = navperf.compute_DOP(H4);
            testCase.verifyLessThan(d8.PDOP, d4.PDOP);
        end

        function test_common_clock_one_column(testCase)
            user = [6378137; 0; 0];
            sat = user + 20e6 * eye(3);
            sat = [sat, user + 20e6 * [1; 1; 0] / sqrt(2)];
            o = struct('system_id', repmat("GPS", 4, 1), 'clock_per_system', false, 'frame', "ECEF");
            H = navperf.geometry_matrix(sat, user, o);
            testCase.verifySize(H, [4, 4]);
            testCase.verifyEqual(H(:, 4), ones(4, 1));
        end
    end
end
