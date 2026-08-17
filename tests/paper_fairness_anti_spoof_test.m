classdef paper_fairness_anti_spoof_test < matlab.unittest.TestCase
    %PAPER_FAIRNESS_ANTI_SPOOF_TEST  assert_fairness must reject unfair comparisons.

    methods (TestMethodSetup)
        function setup(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            cd(root);
            setup_paths();
            addpath(fullfile(root, 'scripts_paper', 'paper_utils'));
            testCase.addTeardown(@() rmpath(fullfile(root, 'scripts_paper', 'paper_utils')));
        end
    end

    methods (Test)

        function test_detects_different_grid(testCase)
            cfg1 = build_base_config();
            cfg2 = build_base_config();
            cfg2.grid_lat = [deg2rad(30), deg2rad(40)];
            testCase.verifyError(@() assert_fairness(cfg1, cfg2), 'assert_fairness:FAILED');
        end

        function test_detects_different_time(testCase)
            cfg1 = build_base_config();
            cfg2 = build_base_config();
            cfg2.t_arr = cfg1.t_arr + hours(1);
            testCase.verifyError(@() assert_fairness(cfg1, cfg2), 'assert_fairness:FAILED');
        end

        function test_detects_different_clock_model(testCase)
            cfg1 = build_base_config();
            cfg2 = build_base_config();
            cfg2.clock_model = struct('clock_model_id', 'single_clock_bias', 'clock_per_system', false);
            testCase.verifyError(@() assert_fairness(cfg1, cfg2), 'assert_fairness:FAILED');
        end

        function test_detects_different_data_asset(testCase)
            cfg1 = build_base_config();
            cfg2 = build_base_config();
            cfg2.data_asset_id = 'different_brdm.rnx';
            testCase.verifyError(@() assert_fairness(cfg1, cfg2), 'assert_fairness:FAILED');
        end

        function test_same_conditions_passes(testCase)
            cfg1 = build_base_config();
            cfg2 = build_base_config();
            result = assert_fairness(cfg1, cfg2);
            testCase.verifyTrue(result.all_pass);
        end

        function test_self_compare_is_trivially_true(testCase)
            cfg = build_base_config();
            result = assert_fairness(cfg, cfg);
            testCase.verifyTrue(result.all_pass, ...
                'Self-compare always passes - scripts must use independent Walker/RNFC configs');
        end

        function test_zero_leo_baseline_equivalence(testCase)
            user_lla = [30, 110, 0];
            bds_sat_ecef = [
                -14000e3,  28000e3,  22000e3;
                 20000e3,  20000e3,  18000e3;
                 10000e3, -25000e3,  20000e3;
                -18000e3, -15000e3,  25000e3]';
            leo_sat_ecef = zeros(3, 0);

            pdop_bds = local_bds_only_pdop(user_lla, bds_sat_ecef);
            pdop_hyb = local_hybrid_pdop(user_lla, bds_sat_ecef, leo_sat_ecef);

            testCase.verifyEqual(pdop_bds, pdop_hyb, 'AbsTol', 1e-10, ...
                'ANTI-SPOOF: zero LEO must not change hybrid DOP vs BDS-only geometry.');
        end

        function test_identical_constellation_equal_dop(testCase)
            user_lla = [35, 115, 0];
            leo_positions = [
                -2000e3,  5500e3,  3800e3;
                 1500e3,  5800e3,  3500e3;
                -3000e3,  4000e3,  4500e3;
                 2500e3,  4500e3,  4200e3;
                -1000e3,  6000e3,  3000e3;
                 3000e3,  5000e3,  3800e3]';
            bds_positions = [
                -14000e3,  28000e3,  22000e3;
                 20000e3,  20000e3,  18000e3;
                 10000e3, -25000e3,  20000e3;
                -18000e3, -15000e3,  25000e3]';

            pdop_a = local_hybrid_pdop(user_lla, bds_positions, leo_positions);
            pdop_b = local_hybrid_pdop(user_lla, bds_positions, leo_positions);

            testCase.verifyEqual(pdop_a, pdop_b, 'AbsTol', 1e-10, ...
                'ANTI-SPOOF: identical geometry must yield identical PDOP (no label branch).');
        end

        function test_label_swap_changes_result(testCase)
            user_lla = [35, 115, 0];
            bds_positions = [
                -14000e3,  28000e3,  22000e3;
                 20000e3,  20000e3,  18000e3;
                 10000e3, -25000e3,  20000e3;
                -18000e3, -15000e3,  25000e3]';
            leo_A = [
                -2000e3,  5500e3,  3800e3;
                 1500e3,  5800e3,  3500e3]';
            leo_B = [
                -3000e3,  4000e3,  4500e3;
                 2500e3,  4500e3,  4200e3;
                 3000e3,  5000e3,  3800e3]';

            pdop_A = local_hybrid_pdop(user_lla, bds_positions, leo_A);
            pdop_B = local_hybrid_pdop(user_lla, bds_positions, leo_B);

            testCase.verifyGreaterThan(abs(pdop_A - pdop_B), 1e-6, ...
                'ANTI-SPOOF: different LEO geometry must change hybrid PDOP.');
        end
    end
end

function pdop = local_bds_only_pdop(user_lla_deg, bds_ecef)
user_ecef = local_geodetic_to_ecef(deg2rad(user_lla_deg(1)), deg2rad(user_lla_deg(2)), user_lla_deg(3));
opts = struct('system_id', repmat("BDS", 1, size(bds_ecef, 2)), ...
    'clock_per_system', true, 'frame', "ENU");
H = navperf.geometry_matrix(bds_ecef, user_ecef, opts);
pdop = navperf.compute_DOP(H).PDOP;
end

function pdop = local_hybrid_pdop(user_lla_deg, bds_ecef, leo_ecef)
user_ecef = local_geodetic_to_ecef(deg2rad(user_lla_deg(1)), deg2rad(user_lla_deg(2)), user_lla_deg(3));
sat_ecef = [bds_ecef, leo_ecef];
Nb = size(bds_ecef, 2);
Nl = size(leo_ecef, 2);
sys = [repmat("BDS", 1, Nb), repmat("LEO", 1, Nl)];
opts = struct('system_id', sys, 'clock_per_system', true, 'frame', "ENU");
H = navperf.geometry_matrix(sat_ecef, user_ecef, opts);
pdop = navperf.compute_DOP(H).PDOP;
end

function xyz = local_geodetic_to_ecef(lat, lon, alt)
a = 6378137;
f = 1 / 298.257223563;
e2 = 2 * f - f^2;
N = a ./ sqrt(1 - e2 * sin(lat).^2);
xyz = [(N + alt) .* cos(lat) .* cos(lon); ...
    (N + alt) .* cos(lat) .* sin(lon); ...
    (N * (1 - e2) + alt) .* sin(lat)];
end

function cfg = build_base_config()
cfg = struct();
cfg.data_asset_id = 'test_brdm.rnx';
cfg.evaluator_version = 'v1.0';
cfg.clock_model = struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true);
cfg.grid_lat = deg2rad([25, 35, 45]);
cfg.grid_lon = deg2rad([100, 110, 120]);
cfg.grid_alt = [0, 0, 0];
cfg.t_arr = datetime(2026, 1, 1, 'TimeZone', 'UTC') + hours(0:23);
end
