classdef paper_s08_data_readiness_test < matlab.unittest.TestCase

    methods (Test)
        function test_s08a_declares_readiness_not_engineering(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            txt = fileread(fullfile(root, 'scripts_paper', 'S08a_prepare_multiday_data.m'));
            testCase.verifyTrue(contains(txt, 'engineering_prep'));
            testCase.verifyTrue(contains(txt, 'sha256'));
            testCase.verifyTrue(contains(txt, 'readiness'));
        end
    end
end
