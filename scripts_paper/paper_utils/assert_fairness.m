function fairness = assert_fairness(config_A, config_B)
%ASSERT_FAIRNESS  Machine-enforced RNFC vs Walker parity checks (error on failure).
%
%   fairness = assert_fairness(config_A, config_B)
%
%   Each config struct must include (when applicable):
%     data_asset_id, evaluator_version, clock_model, t_arr
%     grid  (.lat .lon .alt)  OR  grid_lat, grid_lon, grid_alt (vectors)
%     evaluator (optional; else evaluator_version must match)
%
%   Throws assert_fairness:FAILED / TWRNFC:paper:FairnessViolation on mismatch.

config_A = local_normalizeFairnessConfig(config_A);
config_B = local_normalizeFairnessConfig(config_B);

fairness = struct();
checks = { ...
    'data_asset_id', @() local_sameString(config_A, config_B, 'data_asset_id'); ...
    'evaluator_version', @() local_sameString(config_A, config_B, 'evaluator_version'); ...
    'evaluator', @() local_sameEvaluator(config_A, config_B); ...
    'clock_model', @() local_sameClockModel(config_A, config_B); ...
    'grid', @() local_sameGrid(config_A, config_B); ...
    't_arr', @() local_sameTimeArray(config_A, config_B) ...
    };

allPass = true;
for k = 1:size(checks, 1)
    name = checks{k, 1};
    [ok, detail] = checks{k, 2}();
    fairness.(name) = struct('pass', ok, 'detail', detail);
    if ~ok
        allPass = false;
        warning('FAIRNESS FAIL: %s mismatch', name);
    end
end
fairness.all_pass = allPass;
fairness.timestamp = char(datetime('now', 'TimeZone', 'UTC', 'Format', "yyyy-MM-dd'T'HH:mm:ss'Z'"));

if ~allPass
    error('assert_fairness:FAILED', ...
        'Fairness check FAILED. RNFC and Walker must use identical conditions.');
end
end

function c = local_normalizeFairnessConfig(c)
if isfield(c, 'grid_lat')
    c.grid = struct('lat', c.grid_lat(:), 'lon', c.grid_lon(:), 'alt', c.grid_alt(:));
end
if isfield(c, 'clock_model') && (ischar(c.clock_model) || isstring(c.clock_model))
    c.clock_model = struct('clock_model_id', char(c.clock_model), 'clock_per_system', true);
end
end

function [ok, detail] = local_sameString(a, b, fieldName)
detail = struct('field', fieldName, 'rnfc', "", 'walker', "");
if ~isfield(a, fieldName) || ~isfield(b, fieldName)
    ok = false;
    detail.reason = 'missing_field';
    return
end
va = string(a.(fieldName));
vb = string(b.(fieldName));
detail.rnfc = char(va);
detail.walker = char(vb);
ok = (strlength(strtrim(va)) > 0) && va == vb;
if ~ok
    detail.reason = 'value_mismatch';
end
end

function [ok, detail] = local_sameEvaluator(a, b)
detail = struct('rnfc', "", 'walker', "");
if isfield(a, 'evaluator') && isfield(b, 'evaluator')
    fa = func2str(a.evaluator);
    fb = func2str(b.evaluator);
    detail.rnfc = fa;
    detail.walker = fb;
    ok = strcmp(fa, fb);
    if ~ok
        detail.reason = 'function_mismatch';
    end
    return
end
[ok, detail] = local_sameString(a, b, 'evaluator_version');
end

function [ok, detail] = local_sameClockModel(a, b)
detail = struct('rnfc', struct(), 'walker', struct());
if ~isfield(a, 'clock_model') || ~isfield(b, 'clock_model')
    ok = false;
    detail.reason = 'missing_clock_model';
    return
end
ca = a.clock_model;
cb = b.clock_model;
if ischar(ca) || isstring(ca) || ischar(cb) || isstring(cb)
    ok = strcmp(string(ca), string(cb));
    detail.rnfc = char(string(ca));
    detail.walker = char(string(cb));
    if ~ok
        detail.reason = 'clock_model_string_mismatch';
    end
    return
end
detail.rnfc = ca;
detail.walker = cb;
ok = isequal(ca, cb);
if ~ok
    detail.reason = 'clock_model_mismatch';
end
end

function [ok, detail] = local_sameGrid(a, b)
detail = struct();
if ~isfield(a, 'grid') || ~isfield(b, 'grid')
    ok = false;
    detail.reason = 'missing_grid';
    return
end
ga = a.grid;
gb = b.grid;
for f = ["lat", "lon", "alt"]
    if ~isfield(ga, f) || ~isfield(gb, f)
        ok = false;
        detail.reason = 'missing_grid_field';
        return
    end
end
ok = isequal(ga.lat(:), gb.lat(:)) && isequal(ga.lon(:), gb.lon(:)) && isequal(ga.alt(:), gb.alt(:));
detail.n_points_rnfc = numel(ga.lat);
detail.n_points_walker = numel(gb.lat);
if ~ok
    detail.reason = 'grid_mismatch';
end
end

function [ok, detail] = local_sameTimeArray(a, b)
detail = struct();
if ~isfield(a, 't_arr') || ~isfield(b, 't_arr')
    ok = false;
    detail.reason = 'missing_t_arr';
    return
end
ta = a.t_arr(:);
tb = b.t_arr(:);
detail.n_epochs_rnfc = numel(ta);
detail.n_epochs_walker = numel(tb);
if ~isempty(ta)
    detail.start_rnfc = char(ta(1));
    detail.end_rnfc = char(ta(end));
end
if ~isempty(tb)
    detail.start_walker = char(tb(1));
    detail.end_walker = char(tb(end));
end
ok = (numel(ta) == numel(tb)) && isequal(ta, tb);
if ~ok
    detail.reason = 't_arr_mismatch';
end
end
