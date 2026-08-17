classdef orbit_topocentric_test < matlab.unittest.TestCase
    %ORBIT_TOPOCENTRIC_TEST Unit tests for orbit.topocentric (ENU az/el/rng from ECEF).

    methods (Test)
        function test_zenith_beijing(testCase)
            % Test 1 — satellite directly above observer (+600 km radial).
            lat = deg2rad(39.9);
            lon = deg2rad(116.4);
            alt_obs = 0;
            llh = [lat; lon; alt_obs];

            A_WGS84 = 6378137.0;
            F_WGS84 = 1 / 298.257223563;
            E_SQ = F_WGS84 * (2 - F_WGS84);
            N_lat = A_WGS84 / sqrt(1 - E_SQ * sin(lat) ^ 2);
            r_obs = [ ...
                    (N_lat + alt_obs) * cos(lat) * cos(lon); ...
                    (N_lat + alt_obs) * cos(lat) * sin(lon); ...
                    (N_lat * (1 - E_SQ) + alt_obs) * sin(lat)];
            % Local ellipsoid outward normal (matches ENU row 3 / Vallado §3.4); NOT geocentric r_obs/‖r_obs‖.
            cla = cos(lat);
            sla = sin(lat);
            u_up = [cla * cos(lon); cla * sin(lon); sla];
            r_sat = r_obs + 600e3 * u_up;

            [az, el, rng] = orbit.topocentric(r_sat, llh);

            testCase.verifySize(az, [1, 1]);
            testCase.verifyLessThan(abs(el - pi / 2), 1e-9);
            testCase.verifyLessThan(abs(rng - 600e3), 1e-3);
        end

        function test_horizon_equator_east(testCase)
            % Test 2 — eastern horizon at equator / Greenwich (prompt geometry).
            lat = 0;
            lon = 0;
            alt_obs = 0;
            llh = [lat; lon; alt_obs];

            A_WGS84 = 6378137.0;
            F_WGS84 = 1 / 298.257223563;
            E_SQ = F_WGS84 * (2 - F_WGS84);
            N_lat = A_WGS84 / sqrt(1 - E_SQ * sin(lat) ^ 2);
            r_obs = [ ...
                    (N_lat + alt_obs) * cos(lat) * cos(lon); ...
                    (N_lat + alt_obs) * cos(lat) * sin(lon); ...
                    (N_lat * (1 - E_SQ) + alt_obs) * sin(lat)];
            r_sat = r_obs + [0; 1000e3; 0];

            [az, el, rng] = orbit.topocentric(r_sat, llh);

            testCase.verifyLessThan(abs(el), 1e-9);
            testCase.verifyLessThan(abs(az - pi / 2), 1e-9);
            testCase.verifyLessThan(abs(rng - 1000e3), 1e-3);
        end

        function test_geo_beijing_engineering_band(testCase)
            % Test 3 — GEO at 115°E viewed from Beijing (engineering tolerance bands).
            llh = [deg2rad(39.9087); deg2rad(116.3975); 50];
            a_geo = 42164172;
            r_sat = [a_geo * cos(deg2rad(115)); a_geo * sin(deg2rad(115)); 0];

            [az, el, rng] = orbit.topocentric(r_sat, llh);

            testCase.verifyGreaterThanOrEqual(el, deg2rad(40));
            testCase.verifyLessThanOrEqual(el, deg2rad(50));
            testCase.verifyGreaterThan(rng, 3.7e7);
            testCase.verifyLessThan(rng, 4.0e7);
            testCase.verifyGreaterThanOrEqual(az, deg2rad(180));
            testCase.verifyLessThanOrEqual(az, deg2rad(220));
        end

        function test_equatorial_lon_symmetry(testCase)
            % Test 4 — symmetric longitudes about observer meridian at equator.
            llh = [0; 0; 0];

            A_WGS84 = 6378137.0;
            F_WGS84 = 1 / 298.257223563;
            E_SQ = F_WGS84 * (2 - F_WGS84);

            function r = geodetic_to_ecef(lat_g, lon_g, alt_g)
                Nloc = A_WGS84 / sqrt(1 - E_SQ * sin(lat_g) ^ 2);
                r = [ ...
                        (Nloc + alt_g) * cos(lat_g) * cos(lon_g); ...
                        (Nloc + alt_g) * cos(lat_g) * sin(lon_g); ...
                        (Nloc * (1 - E_SQ) + alt_g) * sin(lat_g)];
            end

            alt_sat = 600e3;
            r1 = geodetic_to_ecef(0, deg2rad(1), alt_sat);
            r2 = geodetic_to_ecef(0, deg2rad(-1), alt_sat);
            r_sat = [r1, r2];

            [az, el, ~] = orbit.topocentric(r_sat, llh);

            testCase.verifyLessThan(abs(el(1) - el(2)), 1e-12);
            ok_wrap = abs(mod(az(1) + az(2), 2 * pi)) < 1e-9 || ...
                abs(mod(az(1) + az(2) - 2 * pi, 2 * pi)) < 1e-9 || ...
                abs(az(1) - (2 * pi - az(2))) < 1e-9;
            testCase.verifyTrue(ok_wrap);
        end

        function test_below_horizon_far_side(testCase)
            % Test 5 — satellite beyond Earth center from observer (large negative elevation).
            lat = deg2rad(39.9);
            lon = deg2rad(116.4);
            llh = [lat; lon; 0];

            A_WGS84 = 6378137.0;
            F_WGS84 = 1 / 298.257223563;
            E_SQ = F_WGS84 * (2 - F_WGS84);
            N_lat = A_WGS84 / sqrt(1 - E_SQ * sin(lat) ^ 2);
            r_obs = [ ...
                    (N_lat + 0) * cos(lat) * cos(lon); ...
                    (N_lat + 0) * cos(lat) * sin(lon); ...
                    (N_lat * (1 - E_SQ) + 0) * sin(lat)];
            r_sat = -1.5 * r_obs;

            [~, el, rng] = orbit.topocentric(r_sat, llh);

            testCase.verifyLessThan(el, -pi / 4);
            testCase.verifyGreaterThan(rng, 1e7);
        end

        function test_vectorized_iss_chain(testCase)
            % Test 6 — ISS mean-elements → ECI → ECEF → topocentric (integration).
            MU_EARTH = 3.986004418e14;
            coe0 = struct('a', 6783137, 'e', 0.0006, 'i', deg2rad(51.6), ...
                'RAAN', 0, 'argp', 0, 'M', 0);
            t_arr = ((0:149).' .* 600); % s, 150 × 600 s (~25 h) — ensures ISS visibility vs Beijing (Phase 1 chain).
            Nt = numel(t_arr);

            coe_t = orbit.propagate_J2_mean(coe0, t_arr);

            r_eci = zeros(3, Nt);
            % LOOP-JUSTIFIED: kep2cart expects scalar COE struct; batch assembly for integration test only.
            for k = 1:Nt
                coe_k = struct( ...
                    'a', coe_t.a(1, k), ...
                    'e', coe_t.e(1, k), ...
                    'i', coe_t.i(1, k), ...
                    'RAAN', coe_t.RAAN(1, k), ...
                    'argp', coe_t.argp(1, k), ...
                    'M', coe_t.M(1, k));
                [r_eci(:, k), ~] = orbit.kep2cart(coe_k, MU_EARTH);
            end

            t0 = datetime(2025, 4, 26, 0, 0, 0, 'TimeZone', 'UTC');
            r_ecef = zeros(3, Nt);
            % LOOP-JUSTIFIED: GMST advances each minute — fixed matrix would freeze Earth vs ISS geometry.
            for k = 1:Nt
                t_k = t0 + seconds(t_arr(k));
                R_k = squeeze(orbit.eci2ecef_matrix(t_k));
                r_ecef(:, k) = R_k * r_eci(:, k);
            end

            llh_beijing = [deg2rad(39.9087); deg2rad(116.3975); 50];
            [az, el, rng] = orbit.topocentric(r_ecef, llh_beijing);

            testCase.verifySize(az, [1, Nt]);
            testCase.verifySize(el, [1, Nt]);
            testCase.verifySize(rng, [1, Nt]);

            testCase.verifyGreaterThanOrEqual(el, -pi / 2 * ones(size(el)));
            testCase.verifyLessThanOrEqual(el, pi / 2 * ones(size(el)));
            testCase.verifyGreaterThanOrEqual(az, zeros(size(az)));
            testCase.verifyLessThan(az, 2 * pi * ones(size(az)) + 1e-12);

            testCase.verifyGreaterThan(sum(el > 0), 0);
            testCase.verifyGreaterThan(sum(el < 0), 0);

            % Full-window range spans Earth-fixed geometry (prompt upper bound applies to visible arc).
            vis = el > 0;
            testCase.verifyGreaterThan(min(rng(vis)), 400e3);
            testCase.verifyLessThan(max(rng(vis)), 3000e3);
            testCase.verifyGreaterThan(min(rng), 300e3);
            testCase.verifyLessThan(max(rng), 2e7);
        end

        function test_boundary_invalid_shape_and_nan(testCase)
            % Test 7 — validation paths (argument dimensions vs InvalidState).
            llh_ok = [0; 0; 0];

            testCase.verifyError(@() orbit.topocentric([1; 2], llh_ok), ...
                'MATLAB:validation:IncompatibleSize');

            testCase.verifyError(@() orbit.topocentric(zeros(3, 2), [0; 0]), ...
                'MATLAB:validation:IncompatibleSize');

            rs = zeros(3, 2);
            rs(2, 2) = NaN;
            testCase.verifyError(@() orbit.topocentric(rs, llh_ok), 'TWRNFC:orbit:InvalidState');

            testCase.verifyError(@() orbit.topocentric(zeros(3, 1), [pi / 2 + 0.1; 0; 0]), ...
                'TWRNFC:orbit:InvalidElement');

            testCase.verifyError(@() orbit.topocentric(zeros(3, 1), [0; 0; 2e7]), ...
                'TWRNFC:orbit:InvalidElement');
        end

        function test_coincidence_zenith_stub(testCase)
            % Degenerate rng < 1 m → documented zenith convention (non-exception).
            llh = [deg2rad(10); deg2rad(20); 30];

            A_WGS84 = 6378137.0;
            F_WGS84 = 1 / 298.257223563;
            E_SQ = F_WGS84 * (2 - F_WGS84);
            lat = llh(1);
            lon = llh(2);
            alt_obs = llh(3);
            N_lat = A_WGS84 / sqrt(1 - E_SQ * sin(lat) ^ 2);
            r_obs = [ ...
                    (N_lat + alt_obs) * cos(lat) * cos(lon); ...
                    (N_lat + alt_obs) * cos(lat) * sin(lon); ...
                    (N_lat * (1 - E_SQ) + alt_obs) * sin(lat)];
            [az, el, rng] = orbit.topocentric(r_obs, llh);

            testCase.verifyEqual(az, 0, 'AbsTol', 0);
            testCase.verifyEqual(el, pi / 2, 'AbsTol', 1e-15);
            testCase.verifyEqual(rng, 0, 'AbsTol', 0);
        end

        function test_enu_roundtrip_consistency(testCase)
            % Test 8 — spherical ENU reconstruction matches rotated relative vector (AbsTol 1e-6 m).
            rng_seed = 42;
            rng_math = RandStream.create('mt19937ar', 'Seed', rng_seed);

            lat = (rng_math.rand - 0.5) * pi;
            lon = (rng_math.rand - 0.5) * 2 * pi;
            alt_obs = 500 * rng_math.rand;
            llh = [lat; lon; alt_obs];

            east_true = 1e6 * (rng_math.rand(1, 5) - 0.5);
            north_true = 1e6 * (rng_math.rand(1, 5) - 0.5);
            up_true = 1e6 * (rng_math.rand(1, 5) - 0.5);

            sla = sin(lat);
            cla = cos(lat);
            sl = sin(lon);
            cl = cos(lon);
            R_ecef2enu = [-sl, cl, 0; -sla * cl, -sla * sl, cla; cla * cl, cla * sl, sla];

            r_rel_ecef = R_ecef2enu \ [east_true; north_true; up_true];

            A_WGS84 = 6378137.0;
            F_WGS84 = 1 / 298.257223563;
            E_SQ = F_WGS84 * (2 - F_WGS84);
            N_lat = A_WGS84 / sqrt(1 - E_SQ * sin(lat) ^ 2);
            r_obs = [ ...
                    (N_lat + alt_obs) * cos(lat) * cos(lon); ...
                    (N_lat + alt_obs) * cos(lat) * sin(lon); ...
                    (N_lat * (1 - E_SQ) + alt_obs) * sin(lat)];
            r_sat = r_rel_ecef + r_obs;

            [az, el, rng] = orbit.topocentric(r_sat, llh);

            E_back = rng .* cos(el) .* sin(az);
            N_back = rng .* cos(el) .* cos(az);
            U_back = rng .* sin(el);

            testCase.verifyEqual([E_back; N_back; U_back], [east_true; north_true; up_true], ...
                'AbsTol', 1e-6);
        end
    end

end
