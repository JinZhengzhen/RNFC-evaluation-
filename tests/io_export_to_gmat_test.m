classdef io_export_to_gmat_test < matlab.unittest.TestCase
    %IO_EXPORT_TO_GMAT_TEST Smoke tests for io.export_to_gmat.

    properties
        ProjRoot
    end

    methods (TestMethodSetup)
        function setupPaths(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
        end
    end

    methods (TestMethodTeardown)
        function cleanScript(testCase)
            f = fullfile(testCase.ProjRoot, 'results', 'gmat_export_ut.script');
            if isfile(f)
                delete(f);
            end
        end
    end

    methods (Test)
        function test_script_blocks(testCase)
            p = struct( ...
                'Ns', 10, 'Np', 11, 'Nd', 6, 'NOmega', 8, ...
                'Fn', 2, 'Fd', 5, 'Fh', 3, ...
                'eta', [1, 2], 'k_shift', 3, ...
                'epoch_utc', datetime(2026, 4, 26, 0, 0, 0, 'TimeZone', 'UTC'));
            io.export_to_gmat(p, "results/gmat_export_ut");
            f = fullfile(testCase.ProjRoot, 'results', 'gmat_export_ut.script');
            testCase.verifyTrue(isfile(f));
            txt = fileread(f);
            testCase.verifySubstring(txt, 'Create Spacecraft SC1');
            testCase.verifySubstring(txt, 'Create Spacecraft SC10');
            testCase.verifySubstring(txt, 'CoordinateSystem = EarthFixed');
            testCase.verifySubstring(txt, 'Create Propagator DefaultProp');
            testCase.verifySubstring(txt, 'Create ReportFile Rpt');
            testCase.verifySubstring(txt, 'SC1.EarthFixed.X');
        end
    end

end
