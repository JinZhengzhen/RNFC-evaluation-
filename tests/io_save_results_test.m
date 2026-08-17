classdef io_save_results_test < matlab.unittest.TestCase
    %IO_SAVE_RESULTS_TEST Smoke tests for io.save_results.

    properties
        ProjRoot
    end

    methods (TestMethodSetup)
        function setupPaths(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
        end
    end

    methods (TestMethodTeardown)
        function cleanOutputs(testCase)
            b = fullfile(testCase.ProjRoot, 'results', 'io_save_results_ut');
            for ext = {'.mat', '.csv', '_meta.json'}
                f = strcat(b, ext{1});
                if isfile(f)
                    delete(f);
                end
            end
        end
    end

    methods (Test)
        function test_format_all_writes_readable_bundle(testCase)
            r = struct('alpha', 3.5, 'note', "ok");
            io.save_results(r, "results/io_save_results_ut", ...
                struct('format', 'all', 'config_path', 'configs/gba_morningpeak.yaml'));
            base = fullfile(testCase.ProjRoot, 'results', 'io_save_results_ut');
            testCase.verifyTrue(isfile([base, '.mat']));
            testCase.verifyTrue(isfile([base, '.csv']));
            testCase.verifyTrue(isfile([base, '_meta.json']));
            S = load([base, '.mat'], 'bundle');
            testCase.verifyEqual(S.bundle.results.alpha, 3.5);
            mj = fileread([base, '_meta.json']);
            testCase.verifySubstring(mj, '"git_hash"');
            testCase.verifySubstring(mj, '"matlab_version"');
            testCase.verifySubstring(mj, 'gba_morningpeak.yaml');
        end

        function test_format_csv_only(testCase)
            r = struct('x', 1);
            io.save_results(r, "results/io_save_results_ut", struct('format', 'csv'));
            base = fullfile(testCase.ProjRoot, 'results', 'io_save_results_ut');
            testCase.verifyTrue(isfile([base, '.csv']));
            tab = readtable([base, '.csv'], 'FileType', 'text');
            testCase.verifyGreaterThan(height(tab), 0);
        end
    end

end
