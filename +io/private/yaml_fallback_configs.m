function cfg = yaml_fallback_configs(raw)
%YAML_FALLBACK_CONFIGS  Regex subset for project configs when no YAML engine.

cfg = struct();
tok = regexp(raw, 'scenario:\s*\r?\n\s*name:\s*(\S+)', 'tokens', 'once');
if isempty(tok)
    tok = regexp(raw, 'name:\s*gba_morningpeak', 'match', 'once');
    if ~isempty(tok)
        cfg.scenario = struct('name', "gba_morningpeak");
    end
else
    cfg.scenario = struct('name', string(tok{1}));
end
tok = regexp(raw, 'region:\s*(\S+)', 'tokens', 'once');
if ~isempty(tok) && isfield(cfg, 'scenario')
    cfg.scenario.region = string(tok{1});
end
tok = regexp(raw, 'epoch_utc:\s*"([^"]+)"', 'tokens', 'once');
if ~isempty(tok) && isfield(cfg, 'scenario')
    cfg.scenario.epoch_utc = string(tok{1});
end
tok = regexp(raw, 'duration_days:\s*(\d+)', 'tokens', 'once');
if ~isempty(tok) && isfield(cfg, 'scenario')
    cfg.scenario.duration_days = str2double(tok{1});
end
inc = regexp(raw, 'inc_deg:\s*([\d.]+)', 'tokens', 'once');
if ~isempty(inc)
    if ~isfield(cfg, 'orbit_common')
        cfg.orbit_common = struct();
    end
    cfg.orbit_common.inc_deg = str2double(inc{1});
end
ecc = regexp(raw, 'ecc:\s*([\d.]+)', 'tokens', 'once');
if ~isempty(ecc) && isfield(cfg, 'orbit_common')
    cfg.orbit_common.ecc = str2double(ecc{1});
end
half = regexp(raw, 'half_angle_deg:\s*([\d.]+)', 'tokens', 'once');
if ~isempty(half)
    if ~isfield(cfg, 'sensor')
        cfg.sensor = struct();
    end
    cfg.sensor.half_angle_deg = str2double(half{1});
end

end
