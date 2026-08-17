classdef paper_data_asset_level_test < matlab.unittest.TestCase

    methods (Test)
        function test_single_day_brdm_forbids_engineering_and_official(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            txt = fileread(fullfile(root, 'docs', 'DATA_ASSET_MANIFEST.md'));
            testCase.verifyTrue(contains(txt, 'gnss_brdm_2025_125_01d_single_day'));
            testCase.verifyTrue(contains(txt, 'pilot_diagnostic'));
            testCase.verifyTrue(contains(txt, 'engineering'));
            testCase.verifyTrue(contains(txt, 'official_publication_grade'));
            s = jsondecode(fileread(fullfile(root, 'docs', 'schemas', 'data_asset_manifest.schema.json')));
            forbid = string(s.single_day_brdm_policy.forbidden_result_levels);
            testCase.verifyTrue(any(forbid == "engineering"));
            testCase.verifyTrue(any(forbid == "official_publication_grade"));
        end
    end
end
