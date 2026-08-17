classdef paper_independent_verification_test < matlab.unittest.TestCase
    %PAPER_INDEPENDENT_VERIFICATION_TEST  Core science checks without paper_results JSON.

    properties
        Root
    end

    methods (TestMethodSetup)
        function setup(testCase)
            testCase.Root = fileparts(fileparts(mfilename('fullpath')));
            cd(testCase.Root);
            setup_paths();
        end
    end

    methods (Test)

        function test_dop_known_geometry(testCase)
            user_ecef = [6378137; 0; 0];
            el = deg2rad(45);
            az = [0; 90; 180; 270] * pi / 180;
            Rsl = 20e6;
            sat_ecef = zeros(3, 4);
            llh = orbit.ecef2geodetic(user_ecef);
            R_ecef2enu = local_R_ecef2enu(llh(1), llh(2));
            for k = 1:4
                u_enu = [cos(el) * cos(az(k)); cos(el) * sin(az(k)); sin(el)];
                u_ecef = R_ecef2enu' * u_enu;
                sat_ecef(:, k) = user_ecef + Rsl * u_ecef;
            end

            opts = struct('system_id', repmat("G", 4, 1), ...
                'clock_per_system', true, 'frame', "ENU");
            H = navperf.geometry_matrix(sat_ecef, user_ecef, opts);

            Href = zeros(4, 4);
            for k = 1:4
                u_enu = [cos(el) * cos(az(k)); cos(el) * sin(az(k)); sin(el)];
                Href(k, :) = [-u_enu(:)', 1];
            end
            expected_pdop = navperf.compute_DOP(Href).PDOP;
            got = navperf.compute_DOP(H).PDOP;
            testCase.verifyEqual(got, expected_pdop, 'RelTol', 1e-6);
        end

        function test_rgt_known_values(testCase)
            a_geo = orbit.rgt_semi_major_axis(1, 1, deg2rad(0));
            testCase.verifyEqual(a_geo / 1e3, 42164, 'RelTol', 0.02);

            a_leo = orbit.rgt_semi_major_axis(14, 1, deg2rad(55));
            h_leo = (a_leo - 6378137) / 1000;
            testCase.verifyGreaterThan(h_leo, 400);
            testCase.verifyLessThan(h_leo, 2000);

            a13 = orbit.rgt_semi_major_axis(13, 1, deg2rad(55));
            a14 = orbit.rgt_semi_major_axis(14, 1, deg2rad(55));
            a15 = orbit.rgt_semi_major_axis(15, 1, deg2rad(55));
            testCase.verifyGreaterThan(a13, a14);
            testCase.verifyGreaterThan(a14, a15);
        end

        function test_visibility_changes_with_position(testCase)
            a_test = 7000e3;
            refTime = datetime(2026, 1, 1, 'TimeZone', 'UTC');
            walker1 = validate.build_walker_delta(1, 1, 1, 0, a_test, 0, deg2rad(55), 0, refTime);

            grid_equator = struct('lat', 0, 'lon', 0, 'alt', 0);
            grid_pole = struct('lat', deg2rad(89), 'lon', 0, 'alt', 0);
            t_test = refTime + hours(0:23);
            accOpts = struct('min_elevation_deg', 10, 'sensor_half_angle_deg', 60, ...
                'use_RGT_periodicity', false);

            acc_eq = coverage.compute_access(walker1, grid_equator, t_test, accOpts);
            acc_po = coverage.compute_access(walker1, grid_pole, t_test, accOpts);

            vis_eq = sum(acc_eq.visible(:));
            vis_po = sum(acc_po.visible(:));
            testCase.verifyNotEqual(vis_eq, vis_po, ...
                'LEO visibility count should differ between equator and high latitude');
        end

        function test_more_satellites_improves_or_maintains_dop(testCase)
            H4 = [0.5, 0.3, 0.8, 1;
                -0.6, 0.4, 0.7, 1;
                0.3, -0.7, 0.6, 1;
                -0.4, -0.5, 0.8, 1];
            H4(:, 1:3) = H4(:, 1:3) ./ vecnorm(H4(:, 1:3), 2, 2);
            dop4 = navperf.compute_DOP(H4);

            h5 = [0.7, -0.2, 0.7, 1];
            h5(1:3) = h5(1:3) / norm(h5(1:3));
            H5 = [H4; h5];
            dop5 = navperf.compute_DOP(H5);

            testCase.verifyLessThanOrEqual(dop5.PDOP, dop4.PDOP + 1e-10);
        end

        function test_walker_different_params_different_output(testCase)
            a = 7237e3;
            refTime = datetime(2026, 1, 1, 'TimeZone', 'UTC');
            w1 = validate.build_walker_delta(6, 2, 3, 1, a, 0, deg2rad(55), 0, refTime);
            w2 = validate.build_walker_delta(6, 3, 2, 1, a, 0, deg2rad(55), 0, refTime);
            w3 = validate.build_walker_delta(6, 2, 3, 0, a, 0, deg2rad(55), 0, refTime);

            testCase.verifyFalse(isequaln(w1, w2), 'Different P should produce different constellations');
            testCase.verifyFalse(isequaln(w1, w3), 'Different F should produce different constellations');
        end

        function test_rnfc_different_params_different_output(testCase)
            candidates = rnfc.enumerate_all(6, [14, 1]);
            testCase.assumeGreaterThanOrEqual(numel(candidates), 2, 'Need >=2 RNFC candidates');
            a = 7237e3;
            orb = struct('a', a, 'e', 0, 'i', deg2rad(55), 'argp', 0);
            c1 = rnfc.params_to_constellation(candidates(1), orb);
            c2 = rnfc.params_to_constellation(candidates(2), orb);
            testCase.verifyFalse(isequaln(c1, c2), ...
                'Different RNFC candidates should produce different constellations');
        end

        function test_bds_pdop_independent_calculation(testCase)
            files = dir(fullfile(testCase.Root, 'data', 'gnss_almanac', 'BRDM*.rnx'));
            testCase.assumeFalse(isempty(files), 'BRDM file not available for independent verification');

            brdm_path = fullfile(files(1).folder, files(1).name);
            almRaw = navperf.load_gnss_almanac(brdm_path, "BDS");
            epochs = [almRaw.epoch_utc];
            refTime = dateshift(min(epochs(isfinite(epochs))), 'start', 'hour');
            refTime.TimeZone = 'UTC';
            almUnique = navperf.select_unique_almanac_records(almRaw, refTime);
            alm = navperf.filter_healthy_almanac(navperf.filter_bds3_prn(almUnique));
            testCase.assumeFalse(isempty(alm), 'No healthy BDS almanac');

            t_arr = refTime + hours(0:23);
            latDeg = [25, 35, 45];
            lonDeg = [100, 110, 120];
            [LonG, LatG] = meshgrid(lonDeg, latDeg);
            grid = struct('lat', deg2rad(LatG(:)), 'lon', deg2rad(LonG(:)), ...
                'alt', zeros(numel(LatG), 1));

            gnssOpts = struct('min_elevation_deg', 10, 'precision', 'single', 'store_sat_ecef', true);
            vis = navperf.gnss_visibility(alm, grid, t_arr, gnssOpts);
            t_use = vis.t_arr;

            Ngrid = numel(grid.lat);
            Nt = numel(t_use);
            accEmpty = struct('visible', false(Ngrid, 0, Nt), ...
                'elevation', nan(Ngrid, 0, Nt, 'single'), 't_arr', t_use, ...
                'meta', struct('sat_ecef', zeros(3, 0, Nt, 'single')));

            dopOpts = struct('system_id_GNSS', repmat("BDS", numel(alm), 1), ...
                'clock_per_system', true, 'frame', "ENU", 'use_parallel', false);
            dop = navperf.dop_timeseries(accEmpty, vis, grid, t_use, dopOpts);

            pdop_vals = dop.PDOP(isfinite(dop.PDOP));
            testCase.verifyGreaterThan(mean(pdop_vals), 1.0);
            testCase.verifyLessThan(mean(pdop_vals), 3.0);
            testCase.verifyEqual(mean(pdop_vals), 1.695, 'AbsTol', 0.3);
        end
    end
end

function R = local_R_ecef2enu(lat, lon)
sl = sin(lon);
cl = cos(lon);
sla = sin(lat);
cla = cos(lat);
R = [-sl, cl, 0; ...
    -sla * cl, -sla * sl, cla; ...
    cla * cl, cla * sl, sla];
end
