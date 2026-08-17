classdef coverage_fom_revisit_test < matlab.unittest.TestCase
    %COVERAGE_FOM_REVISIT_TEST  Revisit gap FOM from merged visibility.

    methods (Test)
        function test_all_visible_zero_gaps(testCase)
            Nt = 20;
            Ngrid = 2;
            Nsat = 3;
            vis = true(Ngrid, Nsat, Nt);
            t = datetime(2020, 1, 1, 0, 0, (0:Nt - 1).', 'TimeZone', 'UTC');
            acc = struct('visible', vis, 'elevation', nan(Ngrid, Nsat, Nt), 't_arr', t, 'meta', struct());
            t_sec = seconds(t - t(1));
            w = [0.25; 0.75];
            fom = coverage.fom_revisit(acc, t_sec, w);
            testCase.verifyEqual(fom.MRT_per_point, zeros(Ngrid, 1), 'AbsTol', 0);
            testCase.verifyEqual(fom.ART_per_point, zeros(Ngrid, 1), 'AbsTol', 0);
            testCase.verifyEqual(fom.MRT_region, 0, 'AbsTol', 0);
            testCase.verifyEqual(fom.ART_region, 0, 'AbsTol', 0);
            testCase.verifyEqual(fom.max_gap_per_point, fom.MRT_per_point);
        end

        function test_all_invisible_full_span(testCase)
            Nt = 5;
            vis = false(1, 2, Nt);
            t = datetime(2021, 6, 1, 0, 0, (0:Nt - 1).', 'TimeZone', 'UTC');
            acc = struct('visible', vis, 't_arr', t, 'meta', struct());
            t_sec = seconds(t - t(1));
            fom = coverage.fom_revisit(acc, t_sec, 1);
            exp_gap = seconds(t(end) - t(1));
            testCase.verifyEqual(fom.MRT_per_point(1), exp_gap, 'RelTol', 1e-9);
            testCase.verifyEqual(fom.ART_per_point(1), exp_gap, 'RelTol', 1e-9);
        end

        function test_single_interior_gap_duration(testCase)
            % [1 1 0×5 1 1] at Δt=60 s: last vis index 2, next vis index 8 → gap t(8)−t(2)=360 s.
            vis1 = [true, true, false(1, 5), true, true];
            Nt = numel(vis1);
            vis = reshape(vis1, [1, 1, Nt]);
            t = datetime(2019, 1, 1, 12, 0, 0, 'TimeZone', 'UTC') + seconds((0:Nt - 1).' * 60);
            acc = struct('visible', vis, 't_arr', t, 'meta', struct());
            t_sec = seconds(t - t(1));
            fom = coverage.fom_revisit(acc, t_sec, 1);
            testCase.verifyEqual(fom.MRT_per_point(1), 360, 'AbsTol', 1e-6);
            testCase.verifyEqual(fom.ART_per_point(1), 360, 'AbsTol', 1e-6);
        end

        function test_ISS_like_ART_in_paper_range(testCase)
            % Physics-generated access: ISS-like LEO, single mid-latitude site (He et al. Case-style).
            epoch = datetime(2025, 6, 1, 0, 0, 0, 'TimeZone', 'UTC');
            R_E = 6378137;
            a = R_E + 418e3;
            coe = struct('a', a, 'e', 0.0001, 'i', deg2rad(51.6), ...
                'RAAN', deg2rad(25), 'argp', 0, 'M', deg2rad(10));
            c = struct();
            c.sats = struct('coe', coe, 'id', 1);
            c.epoch_utc = epoch;
            c.common = struct();
            c.meta = struct('type', "ISS_like");

            grid = struct( ...
                'lat', deg2rad(40), ...
                'lon', deg2rad(116), ...
                'alt', 0, ...
                'weights', 1, ...
                'name', "site");

            dt = seconds(20);
            dur = hours(4);
            Nt = max(2, round(dur / dt));
            t_arr = epoch + dt * (0:Nt - 1).';
            o = struct('min_elevation_deg', 10, 'use_RGT_periodicity', false, 'precision', "single");
            acc = coverage.compute_access(c, grid, t_arr, o);
            t_sec = seconds(acc.t_arr - acc.t_arr(1));
            fom = coverage.fom_revisit(acc, t_sec, 1);

            % Mean invisible gap for one LEO pass structure: order ~0.5–2 h for this scenario [1].
            testCase.verifyGreaterThan(fom.ART_per_point(1), 600);
            testCase.verifyLessThan(fom.ART_per_point(1), 2.2 * 3600);
            testCase.verifyGreaterThanOrEqual(fom.MRT_per_point(1), fom.ART_per_point(1));
        end
    end
end
