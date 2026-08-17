function [row, wbs] = estimate_lcc(design, model)
%ESTIMATE_LCC  Parametric life-cycle cost for constellation trade studies.
%
%   design fields: design_type, Ns, Nplane, altitude_km, repeat_days.
%   Costs are in million USD 2026 (MUSD) for low/mid/high scenarios.

arguments
    design (1,1) struct
    model (1,1) struct = cost.load_model()
end

Ns = local_get(design, 'Ns', NaN);
Nplane = local_get(design, 'Nplane', NaN);
repeatDays = local_get(design, 'repeat_days', NaN);
if ~isfinite(Ns) || Ns <= 0
    error('TWRNFC:cost:InvalidDesign', 'design.Ns must be positive.');
end
if ~isfinite(Nplane) || Nplane <= 0
    error('TWRNFC:cost:InvalidDesign', 'design.Nplane must be positive.');
end

levels = ["low", "mid", "high"];
vals = struct();
wbsRows = repmat(local_blank_wbs(), numel(levels) * 5, 1);
rr = 0;
for k = 1:numel(levels)
    lv = levels(k);
    mass = model.satellite.mass_kg.(lv);
    satUnit = model.satellite.unit_cost_musd.(lv);
    priceKg = model.launch.price_per_kg_usd.(lv);
    fixedLaunch = model.launch.fixed_cost_per_launch_musd.(lv);
    satsPerLaunch = max(1, model.launch.sats_per_launch.(lv));
    planeCost = model.deployment.plane_deployment_cost_musd.(lv);
    phasingCost = model.deployment.phasing_cost_per_sat_musd.(lv);
    opsSat = model.operations.annual_ops_per_sat_musd.(lv);
    opsPlane = model.operations.annual_ops_per_plane_musd.(lv);
    lifeYears = model.operations.mission_lifetime_years.(lv);
    replFrac = model.replenishment.replacement_fraction_per_lifecycle.(lv);

    nLaunch = ceil(Ns / satsPerLaunch);
    space = Ns * satUnit;
    launch = (Ns * mass * priceKg) / 1e6 + nLaunch * fixedLaunch;
    deployment = Nplane * planeCost + Ns * phasingCost + local_repeat_penalty(repeatDays, Nplane);
    operations = lifeYears * (Ns * opsSat + Nplane * opsPlane);
    replenish = Ns * satUnit * replFrac;
    total = space + launch + deployment + operations + replenish;

    vals.("lcc_usd_2026_" + lv) = total;
    vals.("space_segment_" + lv) = space;
    vals.("launch_segment_" + lv) = launch;
    vals.("deployment_segment_" + lv) = deployment;
    vals.("operations_segment_" + lv) = operations;
    vals.("replenishment_segment_" + lv) = replenish;
    vals.("launch_batches_" + lv) = nLaunch;

    rr = rr + 1; wbsRows(rr) = local_wbs("space_segment", lv, space, "Ns * satellite_unit_cost_musd", "analogy/parametric");
    rr = rr + 1; wbsRows(rr) = local_wbs("launch_segment", lv, launch, "Ns*mass*price_per_kg + launch_batches*fixed_cost", "analogy/engineering_build_up");
    rr = rr + 1; wbsRows(rr) = local_wbs("deployment_segment", lv, deployment, "Nplane*plane_cost + Ns*phasing_cost", "engineering_build_up");
    rr = rr + 1; wbsRows(rr) = local_wbs("operations_segment", lv, operations, "lifetime*(Ns*ops_sat + Nplane*ops_plane)", "parametric");
    rr = rr + 1; wbsRows(rr) = local_wbs("replenishment_segment", lv, replenish, "Ns*satellite_unit_cost*replacement_fraction", "parametric");
end

row = struct();
row.design_type = string(local_get(design, 'design_type', "unknown"));
row.Ns = Ns;
row.Nplane = Nplane;
row.altitude_km = local_get(design, 'altitude_km', NaN);
row.repeat_days = repeatDays;
names = fieldnames(vals);
for k = 1:numel(names)
    row.(names{k}) = vals.(names{k});
end
row.cost_index = row.lcc_usd_2026_mid / max(Ns, eps);
row.lcc_cny_2026_low = row.lcc_usd_2026_low * model.currency.cny_per_usd_mid;
row.lcc_cny_2026_mid = row.lcc_usd_2026_mid * model.currency.cny_per_usd_mid;
row.lcc_cny_2026_high = row.lcc_usd_2026_high * model.currency.cny_per_usd_mid;

wbs = struct2table(wbsRows(1:rr));
end

function p = local_repeat_penalty(repeatDays, Nplane)
if ~isfinite(repeatDays) || repeatDays <= 0
    p = 0;
else
    p = 0.02 * Nplane / max(repeatDays, 0.25);
end
end

function v = local_get(s, field, defaultVal)
if isfield(s, field) && ~isempty(s.(field))
    v = s.(field);
else
    v = defaultVal;
end
end

function r = local_blank_wbs()
r = struct('cost_item', "", 'scenario', "", 'cost_musd', NaN, 'formula', "", 'method', "", ...
    'source_type', "assumption", 'note', "Early-stage BOE parameter; replace with mission-specific quotation if available.");
end

function r = local_wbs(item, scenario, val, formula, method)
r = local_blank_wbs();
r.cost_item = string(item);
r.scenario = string(scenario);
r.cost_musd = val;
r.formula = string(formula);
r.method = string(method);
end
