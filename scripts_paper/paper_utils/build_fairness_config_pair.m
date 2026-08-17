function [cfgWalker, cfgRnfc] = build_fairness_config_pair(data_asset_id, evaluator_version, hybrid_dop_opts, grid, t_walker, t_rnfc)
%BUILD_FAIRNESS_CONFIG_PAIR  Independent Walker/RNFC fairness configs (no cross-assignment).
%
%   [cfgWalker, cfgRnfc] = build_fairness_config_pair(...)
%
%   Each arm config is built in a separate code path so assert_fairness compares
%   two independently constructed structs, not a single baseline copied twice.

cfgWalker = local_build_one_arm('walker', data_asset_id, evaluator_version, hybrid_dop_opts, grid, t_walker);
cfgRnfc = local_build_one_arm('rnfc', data_asset_id, evaluator_version, hybrid_dop_opts, grid, t_rnfc);
end

function cfg = local_build_one_arm(arm, data_asset_id, evaluator_version, hybrid_dop_opts, grid, t_arr)
cfg = struct();
cfg.data_asset_id = char(string(data_asset_id));
cfg.evaluator_version = char(string(evaluator_version));
cfg.clock_model = local_clock_model_from_hybrid(hybrid_dop_opts);
cfg.grid_lat = grid.lat(:);
cfg.grid_lon = grid.lon(:);
cfg.grid_alt = grid.alt(:);
cfg.t_arr = t_arr(:);
cfg.arm = char(arm); %#ok<STRNU> not compared by assert_fairness
end

function cm = local_clock_model_from_hybrid(hybrid_dop_opts)
cm = struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true);
if isstruct(hybrid_dop_opts) && isfield(hybrid_dop_opts, 'clock_per_system')
    cm.clock_per_system = logical(hybrid_dop_opts.clock_per_system);
end
end
