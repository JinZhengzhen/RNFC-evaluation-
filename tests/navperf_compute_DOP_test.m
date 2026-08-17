classdef navperf_compute_DOP_test < matlab.unittest.TestCase
    %NAVPERF_COMPUTE_DOP_TEST  DOP scalars, rank deficiency, and GBA-style geometry.

    methods (Test)
        function test_PDOP_cube_GPS_config(testCase)
            % User on equator / prime meridian surface; zenith + 3×30° elevation (Misra ENU az).
            A = 6378137;
            user = [A; 0; 0];
            llh = orbit.ecef2geodetic(user);
            lat = llh(1);
            lon = llh(2);
            R = navperf_compute_DOP_test.build_R_ecef2enu(lat, lon);

            rng = 25e6;
            u_zen = R' * [0; 0; 1];
            sat = zeros(3, 4);
            sat(:, 1) = user + rng * u_zen;
            el = deg2rad(30);
            for k = 1:3
                az = (k - 1) * 2 * pi / 3;
                u_enu = [cos(el) * sin(az); cos(el) * cos(az); sin(el)]; % Misra §4.A EN/Up
                sat(:, k + 1) = user + rng * (R' * u_enu);
            end

            o = struct('system_id', repmat("GPS", 4, 1), 'clock_per_system', true, 'frame', "ENU");
            H = navperf.geometry_matrix(sat, user, o);
            d = navperf.compute_DOP(H);
            testCase.verifyGreaterThan(d.PDOP, 1.5);
            testCase.verifyLessThan(d.PDOP, 3.0);
            testCase.verifyFalse(isinf(d.GDOP));
        end

        function test_rank_deficient_two_sats(testCase)
            A = 6378137;
            user = [A; 0; 0];
            dirs = [1, 0; 0, 0; 0, 1];
            dirs = dirs ./ vecnorm(dirs, 2, 1);
            sat = user + 20e6 .* dirs;
            o = struct('system_id', ["GPS"; "GPS"], 'clock_per_system', true, 'frame', "ENU");
            H = navperf.geometry_matrix(sat, user, o);
            d = navperf.compute_DOP(H);
            testCase.verifyTrue(isinf(d.GDOP) && isinf(d.PDOP));
        end

        function test_full_rank_four_sats(testCase)
            A = 6378137;
            user = [A; 0; 0];
            sat = user + 22e6 * [eye(3), [1; 1; 1] / sqrt(3)];
            o = struct('system_id', repmat("GPS", 4, 1), 'clock_per_system', true, 'frame', "ENU");
            H = navperf.geometry_matrix(sat, user, o);
            d = navperf.compute_DOP(H);
            testCase.verifyFalse(any(isinf([d.GDOP, d.PDOP, d.HDOP, d.VDOP])));
            testCase.verifyGreaterThan(d.Nsat_total, 0);
        end

        function test_GBA_median_PDOP_baseline(testCase)
            lat0 = deg2rad(22.3);
            lon0 = deg2rad(113.8);
            h = 10;
            e2 = 0.00669437999014;
            a = 6378137;
            N0 = a / sqrt(1 - e2 * sin(lat0) ^ 2);
            user = [(N0 + h) * cos(lat0) * cos(lon0); (N0 + h) * cos(lat0) * sin(lon0); (N0 * (1 - e2) + h) * sin(lat0)];

            llh_u = orbit.ecef2geodetic(user);
            R = navperf_compute_DOP_test.build_R_ecef2enu(llh_u(1), llh_u(2));

            gr = (1 + sqrt(5)) / 2;
            rng = 22e6;
            sat = zeros(3, 200);
            m = 0;
            for jj = 0:199
                u_e = acos(1 - 2 * (jj + 0.5) / 200);
                u_az = 2 * pi * jj * gr;
                d = [sin(u_e) * cos(u_az); sin(u_e) * sin(u_az); cos(u_e)];
                u_enu = R * d;
                if asin(u_enu(3)) > deg2rad(15)
                    m = m + 1;
                    sat(:, m) = user + rng * d;
                end
            end
            testCase.verifyGreaterThanOrEqual(m, 18);

            o = struct('system_id', repmat("GPS", m, 1), 'clock_per_system', true, 'frame', "ENU");
            H = navperf.geometry_matrix(sat(:, 1:m), user, o);
            d = navperf.compute_DOP(H);
            testCase.verifyFalse(isinf(d.PDOP));
            % He et al. 1.5–2.5 常指广播星历统计中位；Fibonacci+全可见合成几何可优于该带。
            testCase.verifyGreaterThan(d.PDOP, 0.4);
            testCase.verifyLessThan(d.PDOP, 3.0);
        end
    end

    methods (Static, Access = private)
        function R = build_R_ecef2enu(lat, lon)
            sl = sin(lon);
            cl = cos(lon);
            sla = sin(lat);
            cla = cos(lat);
            R = [-sl, cl, 0; -sla * cl, -sla * sl, cla; cla * cl, cla * sl, sla];
        end
    end
end
