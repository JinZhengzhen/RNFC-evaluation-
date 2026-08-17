classdef paper_s06_campaign_test < matlab.unittest.TestCase
    %PAPER_S06_CAMPAIGN_TEST  Validate Phase 8-VERIFY reference S06 pilot campaign run.

    properties (Constant)
        ReferenceRunId = '20260518T143948Z_pilot_campaign';
    end

    properties
        ProjRoot
        RunRoot
        ExpectedGrid
    end

    methods (TestMethodSetup)
        function setup(testCase)
            testCase.ProjRoot = fileparts(fileparts(mfilename('fullpath')));
            testCase.RunRoot = fullfile(testCase.ProjRoot, 'data', 'paper_results', ...
                testCase.ReferenceRunId);
            summaryPath = fullfile(testCase.RunRoot, 'campaign_summary.json');
            testCase.verifyTrue(isfile(summaryPath), ...
                sprintf('Reference S06 run missing: %s', testCase.ReferenceRunId));
            s = jsondecode(fileread(summaryPath));
            testCase.ExpectedGrid = s.parameters.grid_size;
        end
    end

    methods (Test)
        function test_campaign_summary(testCase)
            path = fullfile(testCase.RunRoot, 'campaign_summary.json');
            testCase.verifyTrue(isfile(path));
            s = jsondecode(fileread(path));
            testCase.verifyEqual(string(s.result_level), "pilot_diagnostic");
            testCase.verifyEqual(string(s.campaign_id), string(testCase.ReferenceRunId));
            nCand = numel(s.candidates);
            testCase.verifyGreaterThanOrEqual(nCand, 8);
            for k = 1:nCand
                testCase.verifyLessThan(s.candidates(k).params.h_km, 2000);
                testCase.verifyGreaterThanOrEqual(s.candidates(k).params.h_km, 400);
            end
        end

        function test_fairness_pairs(testCase)
            f = jsondecode(fileread(fullfile(testCase.RunRoot, 'fairness_check.json')));
            testCase.verifyGreaterThanOrEqual(f.n_pairs, 3);
            testCase.verifyTrue(f.all_pass);
        end

        function test_bds_baseline_reasonable(testCase)
            s = jsondecode(fileread(fullfile(testCase.RunRoot, 'campaign_summary.json')));
            bds = s.bds_baseline.pdop_mean;
            testCase.verifyGreaterThan(bds, 1.0);
            testCase.verifyLessThan(bds, 3.5);
            testCase.verifyEqual(s.bds_baseline.pdop_mean, bds, 'AbsTol', 0.15);
        end

        function test_conditional_gain_vis0(testCase)
            s = jsondecode(fileread(fullfile(testCase.RunRoot, 'campaign_summary.json')));
            for k = 1:numel(s.candidates)
                v0 = s.candidates(k).conditional_gain.vis_0;
                testCase.verifyLessThan(abs(v0), 0.05, ...
                    sprintf('candidate %s vis_0 gain should be ~0', s.candidates(k).id));
            end
        end

        function test_detailed_temporal_slots(testCase)
            t = jsondecode(fileread(fullfile(testCase.RunRoot, 'detailed_temporal.json')));
            testCase.verifyEqual(numel(t.time_slot_names), 6);
            testCase.verifyGreaterThanOrEqual(numel(t.candidates), 8);
            for k = 1:numel(t.candidates)
                testCase.verifyTrue(isfield(t.candidates(k).slots, 'evening_comm_1700_1900'));
            end
        end

        function test_detailed_spatial_grid(testCase)
            sp = jsondecode(fileread(fullfile(testCase.RunRoot, 'detailed_spatial.json')));
            testCase.verifyEqual(numel(sp.grid_points), testCase.ExpectedGrid);
            testCase.verifyGreaterThanOrEqual(numel(sp.candidates), 8);
            nPg = numel(sp.candidates(1).per_grid);
            testCase.verifyEqual(nPg, testCase.ExpectedGrid);
        end

        function test_readme_and_manifest(testCase)
            testCase.verifyTrue(isfile(fullfile(testCase.RunRoot, 'PILOT_DIAGNOSIS_README.md')));
            m = jsondecode(fileread(fullfile(testCase.RunRoot, 'result_manifest.json')));
            testCase.verifyEqual(string(m.result_level), "pilot_diagnostic");
            testCase.verifyFalse(m.official);
        end

        function test_pdop_full_matrix_saved(testCase)
            matPath = fullfile(testCase.RunRoot, 'pdop_full_matrix.mat');
            testCase.verifyTrue(isfile(matPath));
            S = load(matPath, 'pdop');
            testCase.verifyTrue(isstruct(S.pdop));
            ids = fieldnames(S.pdop);
            testCase.verifyGreaterThanOrEqual(numel(ids), 8);
            M = S.pdop.(ids{1});
            testCase.verifyEqual(size(M, 1), testCase.ExpectedGrid);
        end
    end
end
