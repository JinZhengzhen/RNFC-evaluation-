classdef io_experiment_archive_test < matlab.unittest.TestCase
    %IO_EXPERIMENT_ARCHIVE_TEST  Experiment archive provenance tests.

    properties
        ProjRoot
        TestRoot
    end

    methods (TestMethodSetup)
        function setupPaths(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            testCase.TestRoot = fullfile(testCase.ProjRoot, 'results', 'test_experiments');
            if isfolder(testCase.TestRoot)
                rmdir(testCase.TestRoot, 's');
            end
        end
    end

    methods (TestMethodTeardown)
        function cleanOutputs(testCase)
            if isfolder(testCase.TestRoot)
                rmdir(testCase.TestRoot, 's');
            end
            for f = ["latest.txt", "index.csv"]
                p = fullfile(testCase.ProjRoot, 'results', f);
                if isfile(p)
                    delete(p);
                end
            end
        end
    end

    methods (Test)
        function test_create_experiment_writes_manifest_and_index(testCase)
            exp = io.create_experiment("paper demo", struct( ...
                'root_dir', "results/test_experiments", ...
                'experiment_id', "unit_paper_demo", ...
                'mode', "debug", ...
                'region', "GBA", ...
                'duration_days', 14, ...
                'config_path', "configs/gba_dualpeak.yaml", ...
                'notes', "unit test"));

            testCase.verifyEqual(exp.id, "unit_paper_demo");
            testCase.verifyTrue(isfolder(exp.root));
            testCase.verifyTrue(isfile(exp.manifest_path));
            testCase.verifyTrue(isfile(exp.config_snapshot_path));
            testCase.verifyTrue(isfile(exp.figure_manifest_path));
            testCase.verifyTrue(isfolder(fullfile(exp.root, 'paper_figures')));
            testCase.verifyTrue(isfolder(fullfile(exp.root, 'source_data')));

            latest = strtrim(fileread(fullfile(testCase.ProjRoot, 'results', 'latest.txt')));
            testCase.verifyEqual(latest, 'unit_paper_demo');
            idx = readtable(fullfile(testCase.ProjRoot, 'results', 'index.csv'), 'TextType', 'string');
            testCase.verifyEqual(idx.experiment_id(end), "unit_paper_demo");
            testCase.verifyEqual(idx.region(end), "GBA");
        end

        function test_duplicate_experiment_errors(testCase)
            opts = struct('root_dir', "results/test_experiments", ...
                'experiment_id', "unit_duplicate", 'config_path', "configs/gba_dualpeak.yaml");
            io.create_experiment("dup", opts);
            testCase.verifyError(@() io.create_experiment("dup", opts), ...
                'TWRNFC:io:ExperimentExists');
        end

        function test_record_figure_appends_manifest(testCase)
            exp = io.create_experiment("fig", struct( ...
                'root_dir', "results/test_experiments", ...
                'experiment_id', "unit_fig_manifest", ...
                'config_path', "configs/gba_dualpeak.yaml"));
            io.record_figure(exp, "FigDemo", ...
                "source_data/demo.mat", ...
                "debug_figures/demo.pdf", ...
                "debug_figures/demo.png", ...
                "Synthetic GNSS debug figure");

            T = readtable(exp.figure_manifest_path, 'TextType', 'string');
            testCase.verifyEqual(height(T), 1);
            testCase.verifyEqual(T.figure_id(1), "FigDemo");
            testCase.verifyEqual(T.source_experiment(1), "unit_fig_manifest");
            testCase.verifySubstring(T.caption_note(1), "Synthetic");
        end
    end
end
