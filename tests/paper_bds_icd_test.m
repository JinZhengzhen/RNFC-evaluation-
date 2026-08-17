classdef paper_bds_icd_test < matlab.unittest.TestCase

    properties (Constant)
        BrdmRel = fullfile('data', 'gnss_almanac', 'BRDM00DLR_S_20251250000_01D_MN.rnx')
    end

    methods (TestClassSetup)
        function setupPaths(testCase) %#ok<MANU>
            root = fileparts(fileparts(mfilename('fullpath')));
            addpath(root);
            if isfile(fullfile(root, 'setup_paths.m'))
                run(fullfile(root, 'setup_paths.m'));
            end
        end
    end

    methods (Test)
        function test_bds_meo_position_at_toe(testCase)
            eph = local_find_prn(testCase, 19, "MEO");
            t_toe = local_toe_datetime(eph);
            r = navperf.bds_broadcast_position(eph, t_toe);
            r_s = navperf.bds_almanac_simplified(eph, t_toe);
            rho = norm(r);
            testCase.verifyGreaterThan(rho, 2.75e7);
            testCase.verifyLessThan(rho, 2.85e7);
            testCase.verifyGreaterThan(norm(r - r_s), 100, ...
                'ICD vs legacy simplified should differ by >100 m at toe.');
        end

        function test_bds_geo_position_at_toe(testCase)
            eph = local_find_prn(testCase, 59, "GEO");
            if isempty(eph)
                eph = local_find_prn(testCase, 60, "GEO");
            end
            t_toe = local_toe_datetime(eph);
            r = navperf.bds_broadcast_position(eph, t_toe);
            rho = norm(r);
            testCase.verifyGreaterThan(rho, 4.15e7);
            testCase.verifyLessThan(rho, 4.30e7);
            ephMeo = eph;
            ephMeo.orbit_type = 'MEO';
            r_meo_branch = navperf.bds_broadcast_position(ephMeo, t_toe);
            testCase.verifyGreaterThan(norm(r - r_meo_branch), 1000, ...
                'GEO branch must differ from forced MEO branch.');
        end

        function test_bds_geo_vs_meo_branch(testCase)
            eph = local_find_prn(testCase, 19, "MEO");
            t_toe = local_toe_datetime(eph);
            r_meo = navperf.bds_broadcast_position(eph, t_toe);
            ephGeo = eph;
            ephGeo.orbit_type = 'GEO';
            r_geo = navperf.bds_broadcast_position(ephGeo, t_toe);
            testCase.verifyGreaterThan(norm(r_meo - r_geo), 1);
        end

        function test_kepler_equation_convergence(testCase)
            for eVal = [0.01, 0.001]
                Ek = 0.5;
                Mk = 1.2;
                for iter = 1:20
                    Ek_new = Mk + eVal * sin(Ek);
                    if abs(Ek_new - Ek) < 1e-15
                        break
                    end
                    Ek = Ek_new;
                end
                testCase.verifyLessThan(abs(Ek_new - Ek), 1e-15);
                testCase.verifyLessThanOrEqual(iter, 20);
            end
        end

        function test_harmonic_corrections_nonzero(testCase)
            eph = local_find_prn(testCase, 19, "MEO");
            testCase.verifyNotEqual(eph.Delta_n, 0);
            testCase.verifyNotEqual(eph.Crc, 0);
            t_toe = local_toe_datetime(eph);
            d = local_harmonic_deltas(eph, t_toe);
            testCase.verifyGreaterThan(abs(d.delta_r), 10);
            testCase.verifyLessThan(abs(d.delta_r), 500);
        end

        function test_week_second_rollover(testCase)
            eph = local_find_prn(testCase, 19, "MEO");
            t_toe = local_toe_datetime(eph);
            t_ref = t_toe + seconds(1000);
            r_ref = navperf.bds_broadcast_position(eph, t_ref);
            r_week = navperf.bds_broadcast_position(eph, t_ref + days(7));
            testCase.verifyLessThan(norm(r_ref - r_week), 1, ...
                'tk differing by 604800 s should yield the same ECEF position.');
        end

        function test_full_icd_vs_simplified_position(testCase)
            eph = local_find_prn(testCase, 19, "MEO");
            t_toe = local_toe_datetime(eph);
            r_icd = navperf.bds_broadcast_position(eph, t_toe);
            r_simp = navperf.bds_almanac_simplified(eph, t_toe);
            testCase.verifyLessThan(norm(r_icd - r_simp), 300);
            t_late = t_toe + hours(12);
            r_icd_l = navperf.bds_broadcast_position(eph, t_late);
            r_simp_l = navperf.bds_almanac_simplified(eph, t_late);
            testCase.verifyGreaterThan(norm(r_icd_l - r_simp_l), 1000);
        end

        function test_conditional_gain_empty_returns_nan(testCase)
            gain = rand(4, 3);
            gain(:) = NaN;
            visCount = [0, 0, 0; 1, 1, 1; 0, 0, 0; 0, 0, 0];
            cond = local_conditional_gain_like_s06(gain, visCount);
            testCase.verifyTrue(isnan(cond.vis_0));
            testCase.verifyEqual(cond.vis_0_n, 0);
        end

        function test_walker_candidates_no_duplicate(testCase)
            specs = local_walker_specs_like_s06();
            keys = strcat(string([specs.P]), "_", string([specs.S]), "_", string([specs.F]));
            testCase.verifyEqual(numel(keys), numel(unique(keys)));
        end

        function test_load_bds_ephemeris_fields(testCase)
            alm = local_load_brdm(testCase);
            meo = alm(strcmp({alm.orbit_type}, 'MEO'));
            testCase.verifyNotEmpty(meo);
            testCase.verifyNotEqual(meo(1).Delta_n, 0);
            testCase.verifyNotEqual(meo(1).Crc, 0);
            testCase.verifyTrue(any(strcmp({alm.orbit_type}, 'GEO')));
        end
    end
end

%% --- Local helpers ---

function alm = local_load_brdm(testCase)
root = fileparts(fileparts(mfilename('fullpath')));
f = fullfile(root, testCase.BrdmRel);
testCase.verifyTrue(isfile(f), sprintf('BRDM fixture missing: %s', f));
alm = navperf.load_gnss_almanac(f, 'BDS');
end

function eph = local_find_prn(testCase, prn, orbitWant)
alm = local_load_brdm(testCase);
ix = find([alm.prn] == prn, 1, 'first');
testCase.verifyNotEmpty(ix, sprintf('PRN %d not in BRDM', prn));
eph = alm(ix);
if nargin >= 3 && strlength(orbitWant) > 0
    testCase.verifyEqual(string(eph.orbit_type), orbitWant);
end
end

function t = local_toe_datetime(eph)
if isfield(eph, 'epoch_utc') && ~isnat(eph.epoch_utc)
    t = eph.epoch_utc;
else
    t = eph.toe_utc;
end
if isempty(t.TimeZone)
    t.TimeZone = 'UTC';
end
end

function d = local_harmonic_deltas(eph, t_utc)
mu = 3.986004418e14;
a = eph.sqrtA^2;
e = eph.e;
toe_dt = local_toe_datetime(eph);
tk = seconds(t_utc - toe_dt);
n0 = sqrt(mu / a^3);
n = n0 + eph.Delta_n;
Mk = eph.M0 + n * tk;
Ek = Mk;
for iter = 1:20
    Ek_new = Mk + e * sin(Ek);
    if abs(Ek_new - Ek) < 1e-15
        break
    end
    Ek = Ek_new;
end
sinEk = sin(Ek);
cosEk = cos(Ek);
den = 1 - e * cosEk;
sin_vk = sqrt(1 - e^2) * sinEk / den;
cos_vk = (cosEk - e) / den;
vk = atan2(sin_vk, cos_vk);
phi_k = vk + eph.omega;
two_phi = 2 * phi_k;
d = struct();
d.delta_u = eph.Cuc * cos(two_phi) + eph.Cus * sin(two_phi);
d.delta_r = eph.Crc * cos(two_phi) + eph.Crs * sin(two_phi);
d.delta_i = eph.Cic * cos(two_phi) + eph.Cis * sin(two_phi);
end

function cond = local_conditional_gain_like_s06(gain, visCount)
cond = struct();
for nVis = 0:3
    if nVis < 3
        mask = visCount == nVis;
        key = sprintf('vis_%d', nVis);
    else
        mask = visCount >= 3;
        key = 'vis_ge3';
    end
    g = gain(mask);
    g = g(isfinite(g));
    if isempty(g)
        cond.(key) = NaN;
        cond.([key '_n']) = 0;
    else
        cond.(key) = mean(g);
        cond.([key '_n']) = numel(g);
    end
end
end

function specs = local_walker_specs_like_s06()
specs(1) = struct('P', 4, 'S', 6, 'F', 1);
specs(2) = struct('P', 6, 'S', 4, 'F', 1);
specs(3) = struct('P', 3, 'S', 8, 'F', 1);
specs(4) = struct('P', 4, 'S', 6, 'F', 0);
specs(5) = struct('P', 8, 'S', 3, 'F', 1);
end
