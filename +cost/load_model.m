function model = load_model(configPath)
%LOAD_MODEL  Load early-stage life-cycle cost assumptions.
%
%   model = cost.load_model("configs/cost_model.yaml") returns a struct with
%   low/mid/high parameters. The YAML file is kept as the auditable BOE
%   artifact; this loader falls back to conservative defaults if a lightweight
%   MATLAB YAML backend cannot parse every nested field.

arguments
    configPath (1,1) string = "configs/cost_model.yaml"
end

model = local_defaults();
model.config_path = configPath;

try
    raw = fileread(configPath);
catch
    return
end

model.currency.cny_per_usd_mid = local_scalar(raw, 'cny_per_usd_mid', model.currency.cny_per_usd_mid);
model.satellite.mass_kg = local_triplet(raw, 'mass_kg', model.satellite.mass_kg);
model.satellite.unit_cost_musd = local_triplet(raw, 'unit_cost_musd', model.satellite.unit_cost_musd);
model.launch.price_per_kg_usd = local_triplet(raw, 'price_per_kg_usd', model.launch.price_per_kg_usd);
model.launch.fixed_cost_per_launch_musd = local_triplet(raw, 'fixed_cost_per_launch_musd', model.launch.fixed_cost_per_launch_musd);
model.launch.sats_per_launch = local_triplet(raw, 'sats_per_launch', model.launch.sats_per_launch);
model.deployment.plane_deployment_cost_musd = local_triplet(raw, 'plane_deployment_cost_musd', model.deployment.plane_deployment_cost_musd);
model.deployment.phasing_cost_per_sat_musd = local_triplet(raw, 'phasing_cost_per_sat_musd', model.deployment.phasing_cost_per_sat_musd);
model.operations.annual_ops_per_sat_musd = local_triplet(raw, 'annual_ops_per_sat_musd', model.operations.annual_ops_per_sat_musd);
model.operations.annual_ops_per_plane_musd = local_triplet(raw, 'annual_ops_per_plane_musd', model.operations.annual_ops_per_plane_musd);
model.operations.mission_lifetime_years = local_triplet(raw, 'mission_lifetime_years', model.operations.mission_lifetime_years);
model.replenishment.replacement_fraction_per_lifecycle = local_triplet(raw, 'replacement_fraction_per_lifecycle', model.replenishment.replacement_fraction_per_lifecycle);

end

function model = local_defaults()
trip = @(lo, mid, hi) struct('low', lo, 'mid', mid, 'high', hi);
model = struct();
model.currency = struct('base', "USD_2026", 'cny_per_usd_mid', 7.2);
model.satellite = struct('mass_kg', trip(50, 100, 200), 'unit_cost_musd', trip(1.5, 3.0, 8.0));
model.launch = struct('price_per_kg_usd', trip(5000, 8000, 15000), ...
    'fixed_cost_per_launch_musd', trip(0.3, 1.0, 3.0), 'sats_per_launch', trip(8, 12, 16));
model.deployment = struct('plane_deployment_cost_musd', trip(0.10, 0.35, 1.00), ...
    'phasing_cost_per_sat_musd', trip(0.02, 0.05, 0.15));
model.operations = struct('annual_ops_per_sat_musd', trip(0.03, 0.08, 0.20), ...
    'annual_ops_per_plane_musd', trip(0.02, 0.06, 0.15), 'mission_lifetime_years', trip(3, 5, 7));
model.replenishment = struct('replacement_fraction_per_lifecycle', trip(0.05, 0.15, 0.30));
model.references = ["NASA CEH", "NASA PCEC", "ESA Cost Engineering", "SpaceX Rideshare"];
end

function val = local_scalar(raw, key, defaultVal)
tok = regexp(raw, key + "\s*:\s*([-+]?\d+\.?\d*)", 'tokens', 'once');
if isempty(tok)
    val = defaultVal;
else
    val = str2double(tok{1});
end
end

function out = local_triplet(raw, key, fallback)
pat = key + "\s*:\s*\{[^\}]*low:\s*([-+]?\d+\.?\d*)[^\}]*mid:\s*([-+]?\d+\.?\d*)[^\}]*high:\s*([-+]?\d+\.?\d*)";
tok = regexp(raw, pat, 'tokens', 'once');
if isempty(tok)
    out = fallback;
else
    out = struct('low', str2double(tok{1}), 'mid', str2double(tok{2}), 'high', str2double(tok{3}));
end
end
