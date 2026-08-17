classdef coverage_compute_access_test < matlab.unittest.TestCase
    %COVERAGE_COMPUTE_ACCESS_TEST  Access geometry, RGT tiling, and shape contracts.

    properties (Constant)
        mu = 3.986004418e14
        a_geo = 42164172 % m
    end

    methods (Test)
        function test_GEO_Beijing_el_band(testCase)
            % Engineering band consistent with orbit_topocentric_test / GEO at 115°E.
            epoch = datetime(2024, 6, 1, 12, 0, 0, 'TimeZone', 'UTC');
            R0 = orbit.eci2ecef_matrix(epoch);
            r_ecef = [testCase.a_geo * cosd(115); testCase.a_geo * sind(115); 0];
            r_eci = R0(:, :, 1).' * r_ecef;
            w = cross([0; 0; 1], r_eci);
            v_eci = sqrt(testCase.mu / norm(r_eci)) * (w / norm(w));
            coe = orbit.cart2kep(r_eci, v_eci, testCase.mu);

            c = struct();
            c.sats = struct('coe', coe, 'id', 1);
            c.epoch_utc = epoch;
            c.common = struct();
            c.meta = struct('type', "TEST_GEO");

            grid = struct( ...
                'lat', deg2rad(39.9087), ...
                'lon', deg2rad(116.3975), ...
                'alt', 50, ...
                'weights', 1, ...
                'name', "bj");

            dt = minutes(1);
            t_arr = epoch + dt * (0:360).'; % 6 h + 1 sample
            o = struct( ...
                'min_elevation_deg', 5, ...
                'sensor_half_angle_deg', 60, ...
                'use_RGT_periodicity', false, ...
                'precision', "double");

            [acc, sky] = coverage.compute_access(c, grid, t_arr, o);
            testCase.verifyTrue(isempty(fieldnames(sky)));
            testCase.verifySize(acc.visible, [1, 1, numel(t_arr)]);
            elv = acc.elevation(~isnan(acc.elevation));
            testCase.verifyGreaterThan(numel(elv), 100);
            testCase.verifyGreaterThan(min(elv), deg2rad(40));
            testCase.verifyLessThan(max(elv), deg2rad(50));
        end

        function test_RGT_twelve_hours_matches_with_without_flag(testCase)
            epoch = datetime(2025, 1, 1, 0, 0, 0, 'TimeZone', 'UTC');
            a = 7e6;
            e = 0.001;
            inc = deg2rad(80);
            coe = struct('a', a, 'e', e, 'i', inc, 'RAAN', 0.1, 'argp', 0.2, 'M', 0.3);
            c = struct();
            c.sats(1) = struct('coe', coe, 'id', 1);
            c.epoch_utc = epoch;
            c.common = struct();
            c.meta = struct('type', "TEST");

            grid = struct('lat', deg2rad(10), 'lon', deg2rad(20), 'alt', 0, 'weights', 1, 'name', "p");
            t_arr = epoch + seconds((0:719).'); % 12 h @ 1 min
            base = struct('min_elevation_deg', 10, 'sensor_half_angle_deg', 60, ...
                'precision', "double", 'Np', 89, 'Nd', 6);
            o_on = base;
            o_on.use_RGT_periodicity = true;
            o_off = base;
            o_off.use_RGT_periodicity = false;

            [a1, ~] = coverage.compute_access(c, grid, t_arr, o_on);
            [a2, ~] = coverage.compute_access(c, grid, t_arr, o_off);
            testCase.verifyEqual(a1.visible, a2.visible);
            testCase.verifyEqual(a1.elevation, a2.elevation, 'AbsTol', 1e-9);
        end

        function test_visible_implies_elevation_above_mask(testCase)
            c = coverage_compute_access_test.toy_constellation();
            epoch = c.epoch_utc;
            grid = struct('lat', deg2rad(1), 'lon', deg2rad(2), 'alt', 0, 'weights', 1, 'name', "g");
            t_arr = epoch + seconds((0:2000).'); % long arc to hit visible windows
            o = struct('min_elevation_deg', 15, 'sensor_half_angle_deg', 60, ...
                'use_RGT_periodicity', false, 'precision', "double");
            [acc, ~] = coverage.compute_access(c, grid, t_arr, o);
            mask = deg2rad(15);
            v = acc.visible;
            e = acc.elevation;
            if any(v(:))
                testCase.verifyTrue(all(e(v) > mask));
            end
            testCase.verifyTrue(all(isnan(e(~v))));
        end

        function test_output_shapes(testCase)
            c = coverage_compute_access_test.toy_constellation_4sats();
            epoch = c.epoch_utc;
            Ngrid = 10;
            grid = struct( ...
                'lat', linspace(deg2rad(-5), deg2rad(5), Ngrid).', ...
                'lon', linspace(deg2rad(99), deg2rad(101), Ngrid).', ...
                'alt', zeros(Ngrid, 1), ...
                'weights', ones(Ngrid, 1), ...
                'name', "multi");
            Nt = 20;
            t_arr = epoch + seconds((0:Nt - 1).');
            o = struct('min_elevation_deg', 5, 'use_RGT_periodicity', false, 'precision', "single");
            [acc, ~] = coverage.compute_access(c, grid, t_arr, o);
            testCase.verifySize(acc.visible, [Ngrid, 4, Nt]);
            testCase.verifySize(acc.elevation, [Ngrid, 4, Nt]);
        end

        function test_benchmark_moderate_grid(testCase) %#ok<MANU>
            c = coverage_compute_access_test.constellation_20sats();
            epoch = c.epoch_utc;
            rng(0);
            Ngrid = 1000;
            grid = struct( ...
                'lat', deg2rad(-10 + 20 * rand(Ngrid, 1)), ...
                'lon', deg2rad(99 + 4 * rand(Ngrid, 1)), ...
                'alt', zeros(Ngrid, 1), ...
                'weights', ones(Ngrid, 1), ...
                'name', "bench");
            Nt = 1440;
            t_arr = epoch + minutes((0:Nt - 1).');
            o = struct('min_elevation_deg', 10, 'sensor_half_angle_deg', 60, ...
                'use_RGT_periodicity', false, 'precision', "single");
            tic;
            coverage.compute_access(c, grid, t_arr, o);
            elapsed = toc;
            testCase.verifyLessThan(elapsed, 60);
            fprintf('[benchmark] Ngrid=1000 Nsat=20 Nt=1440 compute_access: %.3f s\n', elapsed);
        end

        function test_empty_sats_errors(testCase)
            c = struct('sats', struct('coe', {}, 'id', {}), 'epoch_utc', ...
                datetime(2020, 1, 1, 0, 0, 0, 'TimeZone', 'UTC'));
            g = struct('lat', 0.1, 'lon', 0.2, 'alt', 0, 'weights', 1, 'name', "x");
            t = c.epoch_utc + seconds(0);
            o = struct('use_RGT_periodicity', false);
            testCase.verifyError(@() coverage.compute_access(c, g, t, o), ...
                'TWRNFC:coverage:InvalidInput');
        end

        function test_non_UTC_time_errors(testCase)
            c = coverage_compute_access_test.toy_constellation();
            g = struct('lat', 0.1, 'lon', 0.2, 'alt', 0, 'weights', 1, 'name', "x");
            t_bad = datetime(2024, 6, 1, 12, 0, 0, 'TimeZone', 'America/New_York');
            t_bad = t_bad(:);
            o = struct('use_RGT_periodicity', false);
            testCase.verifyError(@() coverage.compute_access(c, g, t_bad, o), ...
                'TWRNFC:coverage:InvalidTime');
        end
    end

    methods (Static)
        function c = toy_constellation()
            epoch = datetime(2025, 6, 1, 0, 0, 0, 'TimeZone', 'UTC');
            coe = struct('a', 7e6, 'e', 0.01, 'i', deg2rad(50), ...
                'RAAN', 0.5, 'argp', 0.4, 'M', 0.3);
            c = struct();
            c.sats = struct('coe', coe, 'id', 1);
            c.epoch_utc = epoch;
            c.common = struct();
            c.meta = struct('type', "TOY");
        end

        function c = toy_constellation_4sats()
            epoch = datetime(2025, 6, 1, 0, 0, 0, 'TimeZone', 'UTC');
            c = struct();
            c.epoch_utc = epoch;
            c.common = struct();
            c.meta = struct('type', "TOY4");
            for k = 1:4
                c.sats(k) = struct('coe', struct( ...
                    'a', 7e6, 'e', 0.01, 'i', deg2rad(50 + k), ...
                    'RAAN', 0.1 * k, 'argp', 0.2 * k, 'M', 0.3 * k), 'id', k);
            end
        end

        function c = constellation_20sats()
            epoch = datetime(2025, 6, 1, 0, 0, 0, 'TimeZone', 'UTC');
            c = struct('epoch_utc', epoch, 'common', struct(), 'meta', struct('type', "B20"));
            for k = 1:20
                c.sats(k) = struct('coe', struct( ...
                    'a', 6.9e6 + 1e3 * k, 'e', 0.002 * mod(k, 3), ...
                    'i', deg2rad(52 + 0.5 * k), ...
                    'RAAN', 0.07 * k, 'argp', 0.03 * k, 'M', 0.11 * k), ...
                    'id', k);
            end
        end
    end

end
