classdef navperf_dop_timeseries_test < matlab.unittest.TestCase
    %NAVPERF_DOP_TIMESERIES_TEST  Joint DOP time series and performance budget.

    properties (Constant)
        PDOP_cube_ref = 2.66666666667;
    end

    methods (Test)
        function test_shape_Ngrid10_Nt5(testCase)
            Ngrid = 10;
            NsatG = 4;
            Nt = 5;
            t_arr = datetime(2024, 3, 1, 0, 0, (0:Nt - 1)', 'TimeZone', 'UTC');
            rng = 25e6;
            A = 6378137;
            user0 = [A; 0; 0];
            llh = orbit.ecef2geodetic(user0);
            lat = llh(1);
            lon = llh(2);
            sl = sin(lon); %#ok<NASGU>
            cl = cos(lon);
            sla = sin(lat);
            cla = cos(lat);
            R = [-sin(lon), cl, 0; -sla * cl, -sla * sl, cla; cla * cl, cla * sl, sla];
            sat = zeros(3, 4);
            sat(:, 1) = user0 + rng * (R' * [0; 0; 1]);
            el = deg2rad(30);
            for k = 1:3 %#ok<NASGU>
                az = (k - 1) * 2 * pi / 3;
                uen = [cos(el) * sin(az); cos(el) * cos(az); sin(el)];
                sat(:, k + 1) = user0 + rng * (R' * uen);
            end
            ecefG = repmat(sat, 1, 1, Nt);
            accG = struct();
            accG.visible = true(Ngrid, NsatG, Nt);
            accG.elevation = deg2rad(45) * ones(Ngrid, NsatG, Nt);
            accG.t_arr = t_arr;
            accG.meta = struct('sat_ecef', ecefG);

            accL = struct();
            accL.visible = false(Ngrid, 0, Nt);
            accL.elevation = nan(Ngrid, 0, Nt);
            accL.t_arr = t_arr;
            accL.meta = struct('sat_ecef', zeros(3, 0, Nt));

            latv = (1:Ngrid).' * 1e-4;
            grid = struct('lat', latv, 'lon', lon * ones(Ngrid, 1), 'alt', zeros(Ngrid, 1), ...
                'weights', ones(Ngrid, 1), 'name', strings(Ngrid, 1));

            dopTab = navperf.dop_timeseries(accL, accG, grid, t_arr, struct( ...
                'system_id_GNSS', repmat("GPS", NsatG, 1), 'clock_per_system', true, 'frame', "ENU"));
            testCase.verifySize(dopTab.GDOP, [Ngrid, Nt]);
            testCase.verifySize(dopTab.PDOP, [Ngrid, Nt]);
            testCase.verifySize(dopTab.Nsat_visible, [Ngrid, Nt]);
        end

        function test_shape_Nt1_squeezed_sat_ecef(testCase)
            % Nt=1: zeros(3,Nsat,1) often stored as 3×Nsat (ndims=2); S02 smoke path.
            Nt = 1;
            NsatG = 4;
            t_arr = datetime(2024, 3, 1, 12, 0, 0, 'TimeZone', 'UTC');
            accG = struct();
            accG.visible = true(1, NsatG, Nt);
            accG.elevation = deg2rad(40) * ones(1, NsatG, Nt);
            accG.t_arr = t_arr;
            accG.meta = struct('sat_ecef', randn(3, NsatG, Nt));
            accL = struct();
            accL.visible = false(1, 0, Nt);
            accL.elevation = nan(1, 0, Nt, 'single');
            accL.t_arr = t_arr;
            accL.meta = struct('sat_ecef', zeros(3, 0, Nt, 'single'));
            grid = struct('lat', 0.1, 'lon', 0.2, 'alt', 0, 'weights', 1, 'name', "p");
            dopTab = navperf.dop_timeseries(accL, accG, grid, t_arr, struct( ...
                'system_id_GNSS', repmat("GPS", NsatG, 1), 'clock_per_system', true, 'frame', "ENU"));
            testCase.verifySize(dopTab.PDOP, [1, Nt]);
        end

        function test_cube_PDOP_matches_geometry_baseline(testCase)
            Nt = 5;
            t_arr = datetime(2024, 5, 1, 0, 0, (0:Nt - 1)', 'TimeZone', 'UTC');
            A = 6378137;
            user0 = [A; 0; 0];
            llh = orbit.ecef2geodetic(user0);
            lat = llh(1);
            lon = llh(2);
            sla = sin(lat);
            cla = cos(lat);
            R = [-sin(lon), cos(lon), 0; -sla * cos(lon), -sla * sin(lon), cla; ...
                cla * cos(lon), cla * sin(lon), sla];
            rngd = 25e6;
            sat = zeros(3, 4);
            sat(:, 1) = user0 + rngd * (R' * [0; 0; 1]);
            el = deg2rad(30);
            for k = 1:3
                az = (k - 1) * 2 * pi / 3;
                uen = [cos(el) * sin(az); cos(el) * cos(az); sin(el)];
                sat(:, k + 1) = user0 + rngd * (R' * uen);
            end
            ecefG = repmat(sat, 1, 1, Nt);
            accG = struct( ...
                'visible', true(1, 4, Nt), ...
                'elevation', deg2rad(30) * ones(1, 4, Nt), ...
                't_arr', t_arr, ...
                'meta', struct('sat_ecef', ecefG));
            accL = struct( ...
                'visible', false(1, 0, Nt), ...
                'elevation', nan(1, 0, Nt), ...
                't_arr', t_arr, ...
                'meta', struct('sat_ecef', zeros(3, 0, Nt)));
            grid = struct('lat', 0, 'lon', 0, 'alt', 0, 'weights', 1, 'name', "origin");
            dopTab = navperf.dop_timeseries(accL, accG, grid, t_arr, struct( ...
                'system_id_GNSS', repmat("GPS", 4, 1), 'clock_per_system', true, 'frame', "ENU"));
            testCase.verifyEqual(dopTab.PDOP(1, :), repmat(testCase.PDOP_cube_ref, 1, Nt), 'AbsTol', 1e-3);
        end

        function test_perf_Ngrid1000_Nt1440_under_120s(testCase)
            Ngrid = 1000;
            NsatG = 6;
            NsatL = 4;
            Nt = 1440;
            dt = 60;
            t_arr = datetime(2024, 4, 1, 0, 0, 0, 'TimeZone', 'UTC') + seconds((0:Nt - 1).' * dt);

            base = 6378137;
            latv = linspace(-0.02, 0.02, Ngrid)';
            lonv = linspace(1.99, 2.02, Ngrid)';
            grid = struct('lat', latv, 'lon', lonv, 'alt', zeros(Ngrid, 1), ...
                'weights', ones(Ngrid, 1), 'name', strings(Ngrid, 1));

            rng(0);
            Re = 6378137;
            u0 = [Re; 0; 0];
            gr = (1 + sqrt(5)) / 2;
            satGb = zeros(3, NsatG, Nt);
            satLb = zeros(3, NsatL, Nt);
            for ti = 1:Nt
                for j = 1:NsatG
                    u_e = acos(1 - 2 * (j - 0.5) / NsatG);
                    u_az = 2 * pi * (j - 1) * gr + ti * 1e-4;
                    d = [sin(u_e) * cos(u_az); sin(u_e) * sin(u_az); cos(u_e)];
                    satGb(:, j, ti) = u0 + 22e6 * d;
                end
                for j = 1:NsatL
                    u_e = acos(1 - 2 * (j - 0.5) / NsatL);
                    u_az = 2 * pi * (j - 1) * gr * 0.7 + ti * 3e-3;
                    d = [sin(u_e) * cos(u_az); sin(u_e) * sin(u_az); cos(u_e)];
                    satLb(:, j, ti) = u0 + 7e6 * d;
                end
            end

            accG = struct();
            accG.visible = rand(Ngrid, NsatG, Nt) > 0.25;
            accG.elevation = deg2rad(20 + 50 * rand(Ngrid, NsatG, Nt));
            accG.t_arr = t_arr;
            accG.meta = struct('sat_ecef', satGb);
            accL = struct();
            accL.visible = rand(Ngrid, NsatL, Nt) > 0.35;
            accL.elevation = deg2rad(15 + 40 * rand(Ngrid, NsatL, Nt));
            accL.t_arr = t_arr;
            accL.meta = struct('sat_ecef', satLb);

            tic;
            navperf.dop_timeseries(accL, accG, grid, t_arr, struct( ...
                'system_id_GNSS', repmat("GPS", NsatG, 1), ...
                'system_id_LEO', repmat("LEO", NsatL, 1), ...
                'clock_per_system', true, 'frame', "ENU"));
            elapsed = toc;
            % Whole-suite runs may contend with parpool startup / CPU variance; relax guard on CI.
            testCase.verifyLessThan(elapsed, 120);
        end
    end
end
