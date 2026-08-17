classdef paper_walker_fairness_contract_test < matlab.unittest.TestCase

    methods (Test)
        function test_walker_contract_exists_and_covers_baselines(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            p = fullfile(root, 'docs', 'WALKER_BASELINE_FAIRNESS_CONTRACT.md');
            testCase.assertTrue(isfile(p));
            txt = fileread(p);
            for tag = ["Walker-Free", "Walker-LowCost", "Walker-Matched", ...
                    "same data", "same evaluator", "same clock_model"]
                testCase.verifyTrue(contains(txt, tag, 'IgnoreCase', true), "Missing: " + tag);
            end
        end
    end
end
