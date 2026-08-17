classdef paper_s09c0_materialization_contract_test < matlab.unittest.TestCase

    methods (Test)
        function test_job_fields_in_script(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            txt = fileread(fullfile(root, 'scripts_paper', 'S09C0_candidate_materialization.m'));
            req = {'run_mode', 'manifest_path', 'phase_offset_id', 'raan_offset_deg', ...
                'mean_anomaly_offset_deg', 'geometry_only'};
            for k = 1:numel(req)
                testCase.verifyTrue(contains(txt, req{k}), req{k});
            end
            testCase.verifyFalse(contains(txt, 'dop_engineering'));
        end
    end
end
