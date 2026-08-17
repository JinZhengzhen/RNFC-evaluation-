classdef tempwin_windowed_ART_test < matlab.unittest.TestCase
    %TEMPWIN_WINDOWED_ART_TEST  τ(t) integral on window.

    methods (Test)
        function test_matches_manual_tau_sum(testCase)
            Nt = 5;
            t_arr = datetime(2024, 1, 1, 8, 0, (0:Nt - 1).', 'TimeZone', 'UTC');
            vis = false(1, 1, Nt);
            vis(1, 1, [1, 3, 5]) = true;
            acc = struct('visible', vis, 't_arr', t_arr, 'meta', struct());
            mask = [false; true; true; true; true];
            t_sec = seconds(t_arr - t_arr(1));
            last_t = t_sec(1);
            tau = zeros(Nt, 1);
            v = squeeze(vis(1, 1, :));
            for k = 1:Nt
                if v(k)
                    last_t = t_sec(k);
                end
                tau(k) = t_sec(k) - last_t;
            end
            w = ones(Nt, 1);
            exp_art = sum(tau .* w .* double(mask)) / sum(w .* double(mask));
            art = tempwin.windowed_ART(acc, mask, t_arr, w);
            testCase.verifyEqual(art(1), exp_art, 'AbsTol', 1e-6);
        end
    end
end
