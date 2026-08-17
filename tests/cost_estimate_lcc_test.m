classdef cost_estimate_lcc_test < matlab.unittest.TestCase
    %COST_ESTIMATE_LCC_TEST  Contract tests for parametric LCC model.

    methods (Test)
        function test_plane_count_increases_cost(testCase)
            model = cost.load_model("configs/cost_model.yaml");
            d8 = struct('design_type',"RNFC",'Ns',80,'Nplane',8,'altitude_km',500,'repeat_days',1);
            d80 = struct('design_type',"RNFC",'Ns',80,'Nplane',80,'altitude_km',500,'repeat_days',1);
            c8 = cost.estimate_lcc(d8, model);
            c80 = cost.estimate_lcc(d80, model);
            testCase.verifyGreaterThan(c80.lcc_usd_2026_mid, c8.lcc_usd_2026_mid);
            testCase.verifyGreaterThan(c80.deployment_segment_mid, c8.deployment_segment_mid);
        end

        function test_satellite_count_increases_cost(testCase)
            model = cost.load_model("configs/cost_model.yaml");
            d20 = struct('design_type',"RNFC",'Ns',20,'Nplane',5,'altitude_km',500,'repeat_days',1);
            d80 = struct('design_type',"RNFC",'Ns',80,'Nplane',5,'altitude_km',500,'repeat_days',1);
            c20 = cost.estimate_lcc(d20, model);
            c80 = cost.estimate_lcc(d80, model);
            testCase.verifyGreaterThan(c80.lcc_usd_2026_mid, c20.lcc_usd_2026_mid);
        end

        function test_low_mid_high_order(testCase)
            model = cost.load_model("configs/cost_model.yaml");
            d = struct('design_type',"Walker",'Ns',60,'Nplane',12,'altitude_km',500,'repeat_days',6);
            c = cost.estimate_lcc(d, model);
            testCase.verifyLessThanOrEqual(c.lcc_usd_2026_low, c.lcc_usd_2026_mid);
            testCase.verifyLessThanOrEqual(c.lcc_usd_2026_mid, c.lcc_usd_2026_high);
        end
    end
end
