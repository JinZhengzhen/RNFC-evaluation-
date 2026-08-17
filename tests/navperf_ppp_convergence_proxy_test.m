classdef navperf_ppp_convergence_proxy_test < matlab.unittest.TestCase
    %NAVPERF_PPP_CONVERGENCE_PROXY_TEST  LOS motion vs. stationary proxies.

    methods (Test)
        function test_moving_LEO_nonzero_proxy(testCase)
            Ngrid = 1;
            Nsat = 1;
            Nt = 30;
            t_arr = datetime(2024, 8, 1, 0, 0, 0, 'TimeZone', 'UTC') + seconds((0:Nt - 1).');
            user = [6378137; 0; 0];
            sat_ecef = zeros(3, Nsat, Nt);
            for k = 1:Nt
                sat_ecef(:, 1, k) = user + 7e6 * [cos(k / 5); sin(k / 5); 0.3];
            end
            vis = struct( ...
                'visible', true(Ngrid, Nsat, Nt), ...
                't_arr', t_arr, ...
                'meta', struct('sat_ecef', sat_ecef, 'user_ecef', repmat(user, 1, Ngrid)));
            c = navperf.ppp_convergence_proxy(vis, [], t_arr);
            testCase.verifyGreaterThan(c.proxy(1), 1e-6);
        end

        function test_stationary_near_zero(testCase)
            Ngrid = 1;
            Nsat = 1;
            Nt = 10;
            t_arr = datetime(2025, 1, 1, 0, 0, 0, 'TimeZone', 'UTC') + minutes((0:Nt - 1).');
            user = [6378137; 0; 0];
            sat_ecef = repmat(user + [0; 0; 2e7], 1, 1, Nt);
            vis = struct( ...
                'visible', true(Ngrid, Nsat, Nt), ...
                't_arr', t_arr, ...
                'meta', struct('sat_ecef', sat_ecef, 'user_ecef', repmat(user, 1, Ngrid)));
            c = navperf.ppp_convergence_proxy(vis, [], t_arr);
            testCase.verifyLessThan(c.proxy(1), 1e-10);
        end
    end
end
