%% S09B_design_matrix_builder.m
% Phase 9B: design matrix builder from Phase 9A RGT lattice (no PDOP/visibility/access).
%
%   Reads explicit Phase 9A run outputs; writes design matrices under data/paper_results/<run_id>/.

function S09B_design_matrix_builder %#ok<DEFNU>

root = fileparts(fileparts(mfilename('fullpath')));
cd(root);
if isempty(getenv('S09B_PRESERVE_MATLAB_PATH'))
    restoredefaultpath;
end
setup_paths();
addpath(fullfile(root, 'scripts_paper', 'paper_utils'));

fprintf('S09B_design_matrix_builder: Phase 9B design matrix\n');

%% --- Defaults ---
defaultPhase9aRunId = '20260518T155127Z_phase9a_rgt_lattice';
inclination_deg = 80;
Ns_values = [24];
primary_Ns = 24;
ecc = 0.001;
argp_deg = 0;
walkerP = [2, 3, 4];
walkerFAllowed = '0;1';
manualPairs = [15, 1; 29, 2; 44, 3; 59, 4; 74, 5; 89, 6];
targetAltLowKm = 800;
targetAltHighKm = 1200;

phase9aRunId = local_resolve_phase9a_run_id(defaultPhase9aRunId);
phase9aDir = local_resolve_phase9a_run_dir(root, phase9aRunId);

runId = string(strtrim(getenv('PAPER_RUN_ID')));
if strlength(runId) == 0
    ts = datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd''T''HHmmss''Z');
    runId = replace(string(ts), ":", "") + "_phase9b_design_matrix";
end

resultLevel = string(strtrim(getenv('PAPER_RESULT_LEVEL')));
if strlength(resultLevel) == 0
    resultLevel = "design_only";
end
resultLevel = lower(resultLevel);

dataAssetId = string(strtrim(getenv('PAPER_DATA_ASSET_ID')));
if strlength(dataAssetId) == 0
    dataAssetId = "design_only_no_brdm";
end

%% --- Load Phase 9A ---
csvPath = fullfile(phase9aDir, 'phase9_rgt_lattice_table.csv');
jsonPath = fullfile(phase9aDir, 'phase9_rgt_lattice_feasibility.json');
if ~isfile(csvPath)
    error('TWRNFC:paper:S09BMissingInput', 'Phase 9A CSV not found: %s', csvPath);
end
if ~isfile(jsonPath)
    error('TWRNFC:paper:S09BMissingInput', 'Phase 9A JSON not found: %s', jsonPath);
end

Tall = readtable(csvPath);
phase9aMeta = jsondecode(fileread(jsonPath));
if isfield(phase9aMeta, 'parameters') && isfield(phase9aMeta.parameters, 'inclination_deg')
    inclination_deg = phase9aMeta.parameters.inclination_deg;
end

validMask = logical(Tall.valid);
Tvalid = Tall(validMask, :);
nValidLattice = height(Tvalid);

%% --- A. valid_lattice_all ---
TblValid = local_rgt_table_with_ids(Tvalid, phase9aRunId);

%% --- B. manual_design_pairs ---
TblManual = local_build_manual_table(Tall, manualPairs, phase9aRunId);

%% --- C. recommended_shortlist ---
[TblShort, shortlistMeta] = local_build_shortlist_table( ...
    Tvalid, TblManual, manualPairs, targetAltLowKm, targetAltHighKm, phase9aRunId);

%% --- Phase offset grid ---
TblPhase = local_build_phase_offset_grid();
nPhaseGrid = height(TblPhase);

%% --- RNFC design matrix (from shortlist) ---
TblRnfc = local_build_rnfc_matrix(TblShort, Ns_values, inclination_deg, ecc, argp_deg);
TblRnfc = local_attach_design_governance(TblRnfc, "RNFC", resultLevel, dataAssetId);

%% --- Walker-LowCost matrix (shortlist x P) ---
TblWalker = local_build_walker_matrix(TblShort, Ns_values, walkerP, walkerFAllowed, ...
    inclination_deg, ecc, argp_deg);
TblWalker = local_attach_design_governance_walker(TblWalker, "Walker-LowCost", resultLevel, dataAssetId);

%% --- Output ---
runRoot = fullfile(root, 'data', 'paper_results', char(runId));
if ~isfolder(runRoot)
    mkdir(runRoot);
end

writetable(TblValid, fullfile(runRoot, 'phase9b_rgt_valid_lattice_all.csv'));
writetable(TblManual, fullfile(runRoot, 'phase9b_rgt_manual_design_pairs.csv'));
writetable(TblShort, fullfile(runRoot, 'phase9b_rgt_recommended_shortlist.csv'));
writetable(TblRnfc, fullfile(runRoot, 'phase9b_rnfc_design_matrix.csv'));
writetable(TblWalker, fullfile(runRoot, 'phase9b_walker_lowcost_matrix.csv'));
writetable(TblPhase, fullfile(runRoot, 'phase9b_phase_offset_grid.csv'));

summaryJson = struct( ...
    'phase_id', 'Phase 9B', ...
    'result_level', char(resultLevel), ...
    'official', false, ...
    'publication_grade', false, ...
    'source_phase9a_run_id', char(phase9aRunId), ...
    'source_phase9a_run_dir', phase9aDir, ...
    'objective', 'Phase 9 design matrices from Phase 9A lattice (no PDOP, visibility, or access)', ...
    'n_valid_lattice_all', nValidLattice, ...
    'n_manual_design_pairs', height(TblManual), ...
    'n_recommended_shortlist', height(TblShort), ...
    'n_rnfc_design_rows', height(TblRnfc), ...
    'n_walker_lowcost_rows', height(TblWalker), ...
    'n_phase_offset_grid', nPhaseGrid, ...
    'Ns_values', Ns_values, ...
    'Walker_P_values', walkerP, ...
    'phase_offset_grid', struct( ...
        'RAAN_global_offset_deg', 0:30:330, ...
        'M_global_offset_deg', 0:30:330), ...
    'shortlist_build', shortlistMeta, ...
    'notes', ['Phase 9B builds RNFC/Walker/phase-grid templates only. ', ...
        'Phase 9C uses recommended_shortlist for RAAN/M scan. ', ...
        'official=false; publication_grade=false.']);

local_write_json(fullfile(runRoot, 'phase9b_design_matrix_summary.json'), summaryJson);
local_write_readme(fullfile(runRoot, 'README.md'), runId, phase9aRunId, summaryJson);

manifest = struct( ...
    'run_id', char(runId), ...
    'result_level', char(resultLevel), ...
    'official', false, ...
    'publication_grade', false, ...
    'data_asset_id', char(dataAssetId), ...
    'evaluator_version', char(navperf.dop_evaluator_version()), ...
    'clock_model', struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true), ...
    'constellation_type', 'design_matrix_only', ...
    'pipeline_entry', 'scripts_paper/S09B_design_matrix_builder.m', ...
    'authorization_status', 'Phase9_parameter_alignment_design_matrix_only', ...
    'forbidden_inputs_used', {{}}, ...
    'legacy_inputs_used', {{}}, ...
    'metrics', struct( ...
        'n_valid_lattice_all', nValidLattice, ...
        'n_manual_design_pairs', height(TblManual), ...
        'n_recommended_shortlist', height(TblShort), ...
        'n_rnfc_design_rows', height(TblRnfc), ...
        'n_walker_lowcost_rows', height(TblWalker), ...
        'n_phase_offset_grid', nPhaseGrid), ...
    'notes', 'Phase 9B design matrix; no BRDM; no numerical navigation results');

result_manifest_writer(manifest, root);

fprintf('  source_phase9a: %s\n', phase9aRunId);
fprintf('  run_root: %s\n', runRoot);
fprintf('  n_valid_lattice=%d n_shortlist=%d n_rnfc=%d n_walker=%d n_phase_grid=%d\n', ...
    nValidLattice, height(TblShort), height(TblRnfc), height(TblWalker), nPhaseGrid);
fprintf('S09B_design_matrix_builder: complete\n');

end

%% --- Phase 9A path resolution ---

function runId = local_resolve_phase9a_run_id(defaultId)

runDir = strtrim(getenv('PHASE9A_RUN_DIR'));
if strlength(runDir) > 0
    [~, name] = fileparts(char(runDir));
    if strlength(name) > 0
        runId = string(name);
        return
    end
end

runIdEnv = strtrim(getenv('PHASE9A_RUN_ID'));
if strlength(runIdEnv) > 0
    runId = string(runIdEnv);
    return
end

runId = string(defaultId);
end

function phase9aDir = local_resolve_phase9a_run_dir(root, phase9aRunId)

runDir = strtrim(getenv('PHASE9A_RUN_DIR'));
if strlength(runDir) > 0
    phase9aDir = char(runDir);
    if ~isfile(fullfile(phase9aDir, 'phase9_rgt_lattice_table.csv'))
        error('TWRNFC:paper:S09BInvalidPhase9aDir', ...
            'PHASE9A_RUN_DIR missing phase9_rgt_lattice_table.csv: %s', phase9aDir);
    end
    return
end

phase9aDir = fullfile(root, 'data', 'paper_results', char(phase9aRunId));
if ~isfile(fullfile(phase9aDir, 'phase9_rgt_lattice_table.csv'))
    error('TWRNFC:paper:S09BMissingPhase9a', ...
        'Phase 9A run not found: %s (set PHASE9A_RUN_ID or PHASE9A_RUN_DIR)', phase9aRunId);
end
end

%% --- Table builders ---

function Tout = local_rgt_table_with_ids(Tin, phase9aRunId)

n = height(Tin);
design_id = strings(n, 1);
for k = 1:n
    design_id(k) = local_design_id(Tin.Np(k), Tin.Nd(k));
end

Tout = table(design_id, Tin.Np, Tin.Nd, Tin.semi_major_axis_m, Tin.altitude_km, ...
    Tin.repeat_days, Tin.orbital_period_min, Tin.orbits_per_day, Tin.inclination_deg, ...
    Tin.ecc, Tin.argp_deg, Tin.valid, ...
    repmat(string(phase9aRunId), n, 1), ...
    'VariableNames', {'design_id', 'Np', 'Nd', 'semi_major_axis_m', 'altitude_km', ...
    'repeat_days', 'orbital_period_min', 'orbits_per_day', 'inclination_deg', ...
    'ecc', 'argp_deg', 'valid', 'source_phase9a_run_id'});
end

function Tman = local_build_manual_table(Tall, manualPairs, phase9aRunId)

nM = size(manualPairs, 1);
design_id = strings(nM, 1);
Np = zeros(nM, 1);
Nd = zeros(nM, 1);
altitude_km = nan(nM, 1);
semi_major_axis_m = nan(nM, 1);
repeat_days = nan(nM, 1);
orbital_period_min = nan(nM, 1);
present_in_phase9a = false(nM, 1);
valid = false(nM, 1);
reject_reason = strings(nM, 1);

for k = 1:nM
    np = manualPairs(k, 1);
    nd = manualPairs(k, 2);
    Np(k) = np;
    Nd(k) = nd;
    design_id(k) = local_design_id(np, nd);
    ix = find(Tall.Np == np & Tall.Nd == nd, 1, 'first');
    if isempty(ix)
        present_in_phase9a(k) = false;
        valid(k) = false;
        reject_reason(k) = "not_in_phase9a_table";
    else
        present_in_phase9a(k) = true;
        valid(k) = logical(Tall.valid(ix));
        altitude_km(k) = Tall.altitude_km(ix);
        semi_major_axis_m(k) = Tall.semi_major_axis_m(ix);
        repeat_days(k) = Tall.repeat_days(ix);
        orbital_period_min(k) = Tall.orbital_period_min(ix);
        if ~valid(k)
            reject_reason(k) = string(Tall.reject_reason(ix));
        else
            reject_reason(k) = "";
        end
    end
end

Tman = table(design_id, Np, Nd, altitude_km, semi_major_axis_m, repeat_days, ...
    orbital_period_min, present_in_phase9a, valid, reject_reason);
end

function [Tshort, meta] = local_build_shortlist_table( ...
    Tvalid, Tman, manualPairs, altLow, altHigh, phase9aRunId)

entries = struct('Np', {}, 'Nd', {}, 'reasons', {}, 'source', {});

for k = 1:size(manualPairs, 1)
    np = manualPairs(k, 1);
    nd = manualPairs(k, 2);
    entries(end + 1) = local_entry(np, nd, "manual_design_pair", "manual_design_pairs"); %#ok<AGROW>
end

for nd = 1:6
    mask = Tvalid.Nd == nd;
    if ~any(mask)
        continue
    end
    sub = Tvalid(mask, :);
    [~, ixL] = min(abs(sub.altitude_km - altLow));
    [~, ixH] = min(abs(sub.altitude_km - altHigh));
    entries(end + 1) = local_entry(sub.Np(ixL), nd, "closest_to_800km_by_Nd", "valid_lattice_all"); %#ok<AGROW>
    entries(end + 1) = local_entry(sub.Np(ixH), nd, "closest_to_1200km_by_Nd", "valid_lattice_all"); %#ok<AGROW>
end

keyMap = containers.Map('KeyType', 'char', 'ValueType', 'any');
order = strings(0, 1);
for k = 1:numel(entries)
    key = sprintf('%d_%d', entries(k).Np, entries(k).Nd);
    if isKey(keyMap, key)
        prev = keyMap(key);
        prev.reasons = [prev.reasons, entries(k).reasons];
        if ~strcmp(prev.source, entries(k).source)
            prev.source = prev.source + ";" + entries(k).source;
        end
        keyMap(key) = prev;
    else
        order(end + 1) = string(key); %#ok<AGROW>
        keyMap(key) = entries(k);
    end
end

nOut = numel(order);
design_id = strings(nOut, 1);
Np = zeros(nOut, 1);
Nd = zeros(nOut, 1);
altitude_km = nan(nOut, 1);
semi_major_axis_m = nan(nOut, 1);
Nd_group = zeros(nOut, 1);
shortlist_reason = strings(nOut, 1);
source = strings(nOut, 1);

for k = 1:nOut
    e = keyMap(char(order(k)));
    Np(k) = e.Np;
    Nd(k) = e.Nd;
    Nd_group(k) = e.Nd;
    design_id(k) = local_design_id(e.Np, e.Nd);
    shortlist_reason(k) = strjoin(unique(string(e.reasons)), ';');
    source(k) = e.source;
    ix = find(Tvalid.Np == e.Np & Tvalid.Nd == e.Nd, 1, 'first');
    if ~isempty(ix)
        altitude_km(k) = Tvalid.altitude_km(ix);
        semi_major_axis_m(k) = Tvalid.semi_major_axis_m(ix);
    else
        ixA = find(Tman.Np == e.Np & Tman.Nd == e.Nd, 1, 'first');
        if ~isempty(ixA)
            altitude_km(k) = Tman.altitude_km(ixA);
            semi_major_axis_m(k) = Tman.semi_major_axis_m(ixA);
        end
    end
end

Tshort = table(design_id, Np, Nd, altitude_km, semi_major_axis_m, Nd_group, ...
    shortlist_reason, source);
meta = struct('n_before_dedupe', numel(entries), 'n_after_dedupe', nOut, ...
    'source_phase9a_run_id', char(phase9aRunId));
end

function e = local_entry(np, nd, reason, source)
e = struct('Np', np, 'Nd', nd, 'reasons', string(reason), 'source', string(source));
end

function Trnfc = local_build_rnfc_matrix(Tshort, Ns_values, i_deg, ecc, argp_deg)

nR = height(Tshort) * numel(Ns_values);
design_id = strings(nR, 1);
constellation_family = strings(nR, 1);
design_set = strings(nR, 1);
Ns = zeros(nR, 1);
Np = zeros(nR, 1);
Nd = zeros(nR, 1);
altitude_km = nan(nR, 1);
semi_major_axis_m = nan(nR, 1);
inclination_deg = zeros(nR, 1);
ecc_col = zeros(nR, 1);
argp_deg_col = zeros(nR, 1);
phase_grid_id = strings(nR, 1);
valid = true(nR, 1);
reject_reason = strings(nR, 1);

r = 0;
for s = 1:height(Tshort)
    for ns = 1:numel(Ns_values)
        r = r + 1;
        design_id(r) = sprintf('RNFC_Ns%d_%s', Ns_values(ns), char(Tshort.design_id(s)));
        constellation_family(r) = "RNFC";
        if contains(Tshort.shortlist_reason(s), "manual_design_pair")
            design_set(r) = "manual_design_pairs";
        else
            design_set(r) = "recommended_shortlist";
        end
        Ns(r) = Ns_values(ns);
        Np(r) = Tshort.Np(s);
        Nd(r) = Tshort.Nd(s);
        altitude_km(r) = Tshort.altitude_km(s);
        semi_major_axis_m(r) = Tshort.semi_major_axis_m(s);
        inclination_deg(r) = i_deg;
        ecc_col(r) = ecc;
        argp_deg_col(r) = argp_deg;
        phase_grid_id(r) = "phase_grid_default";
        valid(r) = isfinite(altitude_km(r)) && isfinite(semi_major_axis_m(r));
        if ~valid(r)
            reject_reason(r) = "missing_orbit_from_shortlist";
        end
    end
end

Trnfc = table(design_id, constellation_family, design_set, Ns, Np, Nd, ...
    altitude_km, semi_major_axis_m, inclination_deg, ecc_col, argp_deg_col, ...
    phase_grid_id, valid, reject_reason, ...
    'VariableNames', {'design_id', 'constellation_family', 'design_set', 'Ns', 'Np', 'Nd', ...
    'altitude_km', 'semi_major_axis_m', 'inclination_deg', 'ecc', 'argp_deg', ...
    'phase_grid_id', 'valid', 'reject_reason'});
end

function Tw = local_build_walker_matrix(Tshort, Ns_values, walkerP, fAllowed, i_deg, ecc, argp_deg)

nW = height(Tshort) * numel(Ns_values) * numel(walkerP);
design_id = strings(nW, 1);
constellation_family = strings(nW, 1);
Ns = zeros(nW, 1);
Np_col = zeros(nW, 1);
Nd_col = zeros(nW, 1);
P = zeros(nW, 1);
S = zeros(nW, 1);
F_values_allowed = repmat(string(fAllowed), nW, 1);
altitude_km_reference = nan(nW, 1);
semi_major_axis_m_reference = nan(nW, 1);
inclination_deg = zeros(nW, 1);
ecc_col = zeros(nW, 1);
argp_deg_col = zeros(nW, 1);
valid = false(nW, 1);
reject_reason = strings(nW, 1);

r = 0;
for s = 1:height(Tshort)
    for ns = 1:numel(Ns_values)
        NsVal = Ns_values(ns);
        for p = 1:numel(walkerP)
            r = r + 1;
            pVal = walkerP(p);
            design_id(r) = sprintf('WLC_Ns%d_P%d_%s', NsVal, pVal, char(Tshort.design_id(s)));
            constellation_family(r) = "Walker-LowCost";
            Ns(r) = NsVal;
            Np_col(r) = Tshort.Np(s);
            Nd_col(r) = Tshort.Nd(s);
            P(r) = pVal;
            if mod(NsVal, pVal) == 0
                S(r) = NsVal / pVal;
                valid(r) = true;
                reject_reason(r) = "";
            else
                S(r) = NaN;
                valid(r) = false;
                reject_reason(r) = "Ns_not_divisible_by_P";
            end
            altitude_km_reference(r) = Tshort.altitude_km(s);
            semi_major_axis_m_reference(r) = Tshort.semi_major_axis_m(s);
            inclination_deg(r) = i_deg;
            ecc_col(r) = ecc;
            argp_deg_col(r) = argp_deg;
        end
    end
end

Tw = table(design_id, constellation_family, Ns, Np_col, Nd_col, P, S, F_values_allowed, ...
    altitude_km_reference, semi_major_axis_m_reference, inclination_deg, ecc_col, argp_deg_col, ...
    valid, reject_reason, ...
    'VariableNames', {'design_id', 'constellation_family', 'Ns', 'Np', 'Nd', 'P', 'S', 'F_values_allowed', ...
    'altitude_km_reference', 'semi_major_axis_m_reference', 'inclination_deg', 'ecc', 'argp_deg', ...
    'valid', 'reject_reason'});
end

function Tphase = local_build_phase_offset_grid()

raan = (0:30:330).';
moff = (0:30:330).';
nR = numel(raan);
nM = numel(moff);
nTot = nR * nM;
RAAN_global_offset_deg = zeros(nTot, 1);
M_global_offset_deg = zeros(nTot, 1);
phase_grid_id = strings(nTot, 1);
idx = 0;
for ir = 1:nR
    for im = 1:nM
        idx = idx + 1;
        RAAN_global_offset_deg(idx) = raan(ir);
        M_global_offset_deg(idx) = moff(im);
        phase_grid_id(idx) = sprintf('PG_R%.0f_M%.0f', raan(ir), moff(im));
    end
end
Tphase = table(phase_grid_id, RAAN_global_offset_deg, M_global_offset_deg);
end

function id = local_design_id(np, nd)
id = sprintf('RGT_Np%02d_Nd%d', np, nd);
end

function T = local_attach_design_governance(T, family, resultLevel, dataAssetId)
n = height(T);
T.family = repmat(string(family), n, 1);
T.subfamily = T.design_set;
T.h_km = T.altitude_km;
T.a_m = T.semi_major_axis_m;
T.i_deg = T.inclination_deg;
T.P = nan(n, 1);
T.S = nan(n, 1);
T.F = nan(n, 1);
T.raan_rule = repmat("global_offset_scan", n, 1);
T.mean_anomaly_rule = repmat("global_offset_scan", n, 1);
T.phase_offset_id = T.phase_grid_id;
T.epoch_id = repmat("2025-05-05T00:00:00Z", n, 1);
T.grid_id = repmat("design_matrix_template", n, 1);
T.time_grid_id = repmat("phase_grid_144_full30_preview", n, 1);
T.mask_id = repmat("none", n, 1);
T.clock_model = repmat("per_system_clock_bias", n, 1);
T.evaluator_version = repmat(string(navperf.dop_evaluator_version()), n, 1);
T.data_asset_id = repmat(string(dataAssetId), n, 1);
T.source_phase = repmat("Phase9B", n, 1);
T.result_level = repmat(string(resultLevel), n, 1);
T.frozen = T.valid;
T.eligible_for_dop = T.valid;
end

function T = local_attach_design_governance_walker(T, family, resultLevel, dataAssetId)
n = height(T);
T.family = repmat(string(family), n, 1);
T.subfamily = repmat("walker_lowcost_template", n, 1);
T.h_km = T.altitude_km_reference;
T.a_m = T.semi_major_axis_m_reference;
T.i_deg = T.inclination_deg;
if ~ismember('Np', T.Properties.VariableNames)
    error('TWRNFC:paper:S09BWalkerSchema', 'Walker matrix missing Np/Nd columns');
end
T.design_set = repmat("walker_lowcost_template", n, 1);
T.raan_rule = repmat("global_offset_scan", n, 1);
T.mean_anomaly_rule = repmat("global_offset_scan", n, 1);
T.phase_offset_id = repmat("phase_grid_smoke90_and_full30", n, 1);
T.epoch_id = repmat("2025-05-05T00:00:00Z", n, 1);
T.grid_id = repmat("design_matrix_template", n, 1);
T.time_grid_id = repmat("phase_grid_144_full30_preview", n, 1);
T.mask_id = repmat("none", n, 1);
T.clock_model = repmat("per_system_clock_bias", n, 1);
T.evaluator_version = repmat(string(navperf.dop_evaluator_version()), n, 1);
T.data_asset_id = repmat(string(dataAssetId), n, 1);
T.source_phase = repmat("Phase9B", n, 1);
T.result_level = repmat(string(resultLevel), n, 1);
T.frozen = T.valid;
T.eligible_for_dop = T.valid;
end

function local_write_json(path, s)
fid = fopen(path, 'w');
if fid < 0
    error('TWRNFC:paper:S09BWriteFail', 'Could not write %s', path);
end
c = onCleanup(@() fclose(fid));
fprintf(fid, '%s', jsonencode(s));
end

function local_write_readme(path, runId, phase9aRunId, summary)
lines = { ...
    '# Phase 9B — Design Matrix Builder', ...
    '', ...
    sprintf('- **run_id**: %s', char(runId)), ...
    sprintf('- **source_phase9a_run_id**: %s', phase9aRunId), ...
    '', ...
    '## Scope', ...
    '1. Phase 9B only builds design matrices — no PDOP, BDS visibility, or LEO access.', ...
    '2. Phase 9C will use `recommended_shortlist` for RAAN/M global phase scanning.', ...
    '3. `valid_lattice_all` retains all valid Phase 9A candidates for later expansion.', ...
    '4. `manual_design_pairs` are the six Design Concept inheritance baselines.', ...
    '5. Walker-LowCost rows are configuration templates only — not performance conclusions.', ...
    '6. `official=false`, `publication_grade=false`.', ...
    '', ...
    '## Counts', ...
    sprintf('- valid_lattice_all: %d', summary.n_valid_lattice_all), ...
    sprintf('- manual_design_pairs: %d', summary.n_manual_design_pairs), ...
    sprintf('- recommended_shortlist: %d', summary.n_recommended_shortlist), ...
    sprintf('- RNFC design rows: %d', summary.n_rnfc_design_rows), ...
    sprintf('- Walker-LowCost rows: %d', summary.n_walker_lowcost_rows), ...
    sprintf('- phase offset grid: %d', summary.n_phase_offset_grid)};

fid = fopen(path, 'w');
if fid < 0
    error('TWRNFC:paper:S09BWriteFail', 'Could not write %s', path);
end
c = onCleanup(@() fclose(fid));
for k = 1:numel(lines)
    fprintf(fid, '%s\n', lines{k});
end
end
