classdef io_load_yaml_test < matlab.unittest.TestCase
    %IO_LOAD_YAML_TEST Smoke tests for io.load_yaml.

    methods (Test)
        function test_gba_morningpeak_fields(testCase)
            cfg = io.load_yaml("configs/gba_morningpeak.yaml");
            testCase.verifyEqual(string(cfg.scenario.name), "gba_morningpeak");
            testCase.verifyEqual(string(cfg.scenario.region), "GBA");
            testCase.verifyEqual(double(cfg.scenario.duration_days), 7);
            testCase.verifyTrue(contains(string(cfg.scenario.epoch_utc), "2026-04-26"));
            testCase.verifyEqual(double(cfg.orbit_common.inc_deg), 80.0, 'AbsTol', 1e-9);
            testCase.verifyEqual(double(cfg.orbit_common.ecc), 0.001, 'AbsTol', 1e-12);
            testCase.verifyEqual(double(cfg.sensor.half_angle_deg), 60.0, 'AbsTol', 1e-9);
        end
    end

end
