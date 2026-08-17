classdef paper_gate_forbidden_paths_test < matlab.unittest.TestCase
    %PAPER_GATE_FORBIDDEN_PATHS_TEST  scripts_paper must not contain forbidden literals.

    properties
        ProjRoot
        PaperDir
    end

    methods (TestMethodSetup)
        function setup(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            testCase.PaperDir = fullfile(testCase.ProjRoot, 'scripts_paper');
        end
    end

    methods (Test)
        function test_s01_has_no_latest_txt_literal(testCase)
            txt = fileread(fullfile(testCase.PaperDir, 'S01_paper_dry_run.m'));
            testCase.verifyFalse(contains(txt, 'latest.txt'));
        end

        function test_s01_has_no_legacy_results_path(testCase)
            txt = fileread(fullfile(testCase.PaperDir, 'S01_paper_dry_run.m'));
            testCase.verifyFalse(contains(txt, 'data/results'));
            testCase.verifyFalse(contains(txt, 'data\results'));
        end

        function test_s01_pipeline_entry_is_scripts_paper(testCase)
            txt = fileread(fullfile(testCase.PaperDir, 'S01_paper_dry_run.m'));
            testCase.verifyTrue(contains(txt, 'scripts_paper/S01_paper_dry_run.m'));
        end

        function test_s01_no_publication_grade_true(testCase)
            txt = fileread(fullfile(testCase.PaperDir, 'S01_paper_dry_run.m'));
            testCase.verifyEmpty(regexpi(txt, 'publication_grade\s*=\s*true'));
            testCase.verifyEmpty(regexpi(txt, 'publication_grade'',''?\s*,\s*true'));
        end

        function test_schema_forbids_official_levels(testCase)
            s = jsondecode(fileread(fullfile(testCase.ProjRoot, 'docs', 'schemas', 'result_manifest.schema.json')));
            testCase.verifyTrue(isfield(s, 'forbidden_result_levels_precheck'));
            lv = string(s.forbidden_result_levels_precheck);
            testCase.verifyTrue(any(lv == "official_publication_grade"));
        end
    end
end
