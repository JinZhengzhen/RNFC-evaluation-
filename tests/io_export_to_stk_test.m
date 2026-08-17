classdef io_export_to_stk_test < matlab.unittest.TestCase
    %IO_EXPORT_TO_STK_TEST Smoke tests for io.export_to_stk.

    properties
        ProjRoot
    end

    methods (TestMethodSetup)
        function setupPaths(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
        end
    end

    methods (TestMethodTeardown)
        function cleanSat(testCase)
            f = fullfile(testCase.ProjRoot, 'results', 'stk_export_ut.sat');
            if isfile(f)
                delete(f);
            end
        end
    end

    methods (Test)
        function test_sat_classical_syntax(testCase)
            params = struct( ...
                'Ns', 10, 'Np', 11, 'Nd', 6, 'NOmega', 8, ...
                'Fn', 2, 'Fd', 5, 'Fh', 3, ...
                'eta', [1, 2], 'k_shift', 3);
            orbit_common = struct( ...
                'a', 7000000, 'e', 0.001, 'i', deg2rad(80), 'argp', 0);
            c = rnfc.params_to_constellation(params, orbit_common);
            t_arr = datetime(2026, 4, 26, 0, 0, 0, 'TimeZone', 'UTC') + hours(0:1).';
            io.export_to_stk(c, t_arr, "results/stk_export_ut");
            f = fullfile(testCase.ProjRoot, 'results', 'stk_export_ut.sat');
            testCase.verifyTrue(isfile(f));
            txt = fileread(f);
            testCase.verifySubstring(txt, 'stk.v.11.0');
            testCase.verifySubstring(txt, 'BEGIN Classical');
            testCase.verifySubstring(txt, 'SemiMajorAxis');
            testCase.verifySubstring(txt, 'MeanAnomaly');
            testCase.verifyEqual(numel(regexp(txt, 'BEGIN Satellite')), 10);
        end
    end

end
