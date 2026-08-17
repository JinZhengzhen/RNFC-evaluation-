%% S09A_rgt_lattice_feasibility.m
% Phase 9A: RGT lattice orbital feasibility / altitude screen (no BRDM, BDS, DOP, or access).
%
%   result_level = design_only (default); official=false; publication_grade=false.

function S09A_rgt_lattice_feasibility %#ok<DEFNU>

root = fileparts(fileparts(mfilename('fullpath')));
cd(root);
if isempty(getenv('S09A_PRESERVE_MATLAB_PATH'))
    restoredefaultpath;
end
setup_paths();
addpath(fullfile(root, 'scripts_paper', 'paper_utils'));

fprintf('S09A_rgt_lattice_feasibility: Phase 9A RGT lattice (i=80 deg baseline)\n');

%% --- Parameters (Design Concept Phase 9, stage 1) ---
inclination_deg = local_env_double('S09A_INCLINATION_DEG', 80);
Nd_range = local_env_int_range('S09A_ND_RANGE', 1:6);
alt_min_km = local_env_double('S09A_ALTITUDE_MIN_KM', 300);
alt_max_km = local_env_double('S09A_ALTITUDE_MAX_KM', 1500);
altitude_km_bounds = [alt_min_km, alt_max_km];
ecc = 0.001;
argp_deg = 0;
include_invalid = true;

Np_max = local_env_double('S09A_NP_MAX', NaN);
if ~isfinite(Np_max)
    Np_max = max(ceil(25 * max(Nd_range)), 120);
end

runId = string(strtrim(getenv('PAPER_RUN_ID')));
if strlength(runId) == 0
    ts = datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd''T''HHmmss''Z');
    runId = replace(string(ts), ":", "") + "_phase9a_rgt_lattice";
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

%% --- RGT lattice (reuse +orbit/rgt_lattice, no solver changes) ---
latOpts = struct( ...
    'Nd_range', Nd_range, ...
    'altitude_km_bounds', altitude_km_bounds, ...
    'inclination_deg', inclination_deg, ...
    'ecc', ecc, ...
    'argp_deg', argp_deg, ...
    'include_invalid', include_invalid, ...
    'Np_max', Np_max);

T = orbit.rgt_lattice(latOpts);

nTotal = height(T);
nValid = sum(T.valid);
nInvalid = nTotal - nValid;

validByNd = struct();
for nd = Nd_range
    key = matlab.lang.makeValidName(sprintf('Nd_%d', nd));
    mask = T.Nd == nd;
    validByNd.(key) = sum(T.valid & mask);
end

manualPairs = [15, 1; 29, 2; 44, 3; 59, 4; 74, 5; 89, 6];
pairStatus = repmat(local_blank_pair_status(), size(manualPairs, 1), 1);
for k = 1:size(manualPairs, 1)
    np = manualPairs(k, 1);
    nd = manualPairs(k, 2);
    pairStatus(k).Np = np;
    pairStatus(k).Nd = nd;
    ix = find(T.Np == np & T.Nd == nd, 1, 'first');
    if isempty(ix)
        pairStatus(k).present_in_table = false;
        pairStatus(k).valid = false;
        pairStatus(k).altitude_km = NaN;
        pairStatus(k).reject_reason = "not_in_lattice_scan";
    else
        pairStatus(k).present_in_table = true;
        pairStatus(k).valid = logical(T.valid(ix));
        pairStatus(k).altitude_km = T.altitude_km(ix);
        pairStatus(k).reject_reason = char(string(T.reject_reason(ix)));
    end
end

%% --- Output directory ---
runRoot = fullfile(root, 'data', 'paper_results', char(runId));
if ~isfolder(runRoot)
    mkdir(runRoot);
end

csvPath = fullfile(runRoot, 'phase9_rgt_lattice_table.csv');
writetable(T, csvPath);

feasJson = struct( ...
    'phase_id', 'Phase 9A', ...
    'result_level', char(resultLevel), ...
    'official', false, ...
    'publication_grade', false, ...
    'objective', 'RGT lattice and altitude feasibility for i=80 deg (no PDOP, no visibility, no conclusion)', ...
    'parameters', struct( ...
        'inclination_deg', inclination_deg, ...
        'Nd_range', Nd_range, ...
        'altitude_km_bounds', altitude_km_bounds, ...
        'ecc', ecc, ...
        'argp_deg', argp_deg, ...
        'include_invalid', include_invalid, ...
        'Np_max', Np_max), ...
    'n_total_candidates', nTotal, ...
    'n_valid_candidates', nValid, ...
    'n_invalid_candidates', nInvalid, ...
    'valid_by_Nd', validByNd, ...
    'manual_design_pairs_status', pairStatus, ...
    'notes', ['Design-only lattice; inputs to later RAAN/M phase and peak-window stability. ', ...
        'Does not read BRDM or legacy working archives. ', ...
        'official=false; publication_grade=false.']);

jsonPath = fullfile(runRoot, 'phase9_rgt_lattice_feasibility.json');
local_write_json(jsonPath, feasJson);

readmePath = fullfile(runRoot, 'README.md');
local_write_readme(readmePath, runId, inclination_deg, nTotal, nValid);

manifest = struct( ...
    'run_id', char(runId), ...
    'result_level', char(resultLevel), ...
    'official', false, ...
    'publication_grade', false, ...
    'data_asset_id', char(dataAssetId), ...
    'evaluator_version', char(navperf.dop_evaluator_version()), ...
    'clock_model', struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true), ...
    'constellation_type', 'RGT_lattice_feasibility_only', ...
    'pipeline_entry', 'scripts_paper/S09A_rgt_lattice_feasibility.m', ...
    'authorization_status', 'Phase9_parameter_alignment_design_only', ...
    'forbidden_inputs_used', {{}}, ...
    'legacy_inputs_used', {{}}, ...
    'metrics', struct( ...
        'n_total_candidates', nTotal, ...
        'n_valid_candidates', nValid, ...
        'n_invalid_candidates', nInvalid, ...
        'inclination_deg', inclination_deg), ...
    'notes', 'Phase 9A RGT lattice feasibility; no PDOP or visibility; not a paper conclusion');

result_manifest_writer(manifest, root);

fprintf('  run_root: %s\n', runRoot);
fprintf('  n_total=%d n_valid=%d n_invalid=%d\n', nTotal, nValid, nInvalid);
fprintf('  CSV: %s\n', csvPath);
fprintf('S09A_rgt_lattice_feasibility: complete\n');

end

%% --- Local helpers ---

function s = local_blank_pair_status()
s = struct('Np', NaN, 'Nd', NaN, 'present_in_table', false, ...
    'valid', false, 'altitude_km', NaN, 'reject_reason', "");
end

function v = local_env_double(name, default)
s = strtrim(getenv(name));
if isempty(s)
    v = default;
    return
end
v = str2double(s);
if ~isfinite(v)
    error('TWRNFC:paper:S09AInvalidEnv', 'Environment %s must be numeric (got %s).', name, s);
end
end

function r = local_env_int_range(name, default)
s = strtrim(getenv(name));
if isempty(s)
    r = default;
    return
end
if contains(s, ':')
    parts = sscanf(s, '%d:%d');
    if numel(parts) ~= 2
        error('TWRNFC:paper:S09AInvalidEnv', 'Range %s must be start:end (got %s).', name, s);
    end
    r = parts(1):parts(2);
else
    r = str2double(s);
    if ~isfinite(r)
        error('TWRNFC:paper:S09AInvalidEnv', 'Environment %s invalid: %s', name, s);
    end
    r = r(:).';
end
end

function local_write_json(path, s)
fid = fopen(path, 'w');
if fid < 0
    error('TWRNFC:paper:S09AWriteFail', 'Could not write %s', path);
end
c = onCleanup(@() fclose(fid));
fprintf(fid, '%s', jsonencode(s));
end

function local_write_readme(path, runId, iDeg, nTotal, nValid)
lines = [ ...
    "# Phase 9A — RGT lattice feasibility"
    ""
    sprintf("- **run_id**: %s", runId)
    "- **Scope**: RGT lattice / altitude / repeat-period feasibility only."
    "- **Not in scope**: no BRDM loaded; no BDS baseline; no DOP computed; no visibility/access metrics."
    "- This is **orbital/lattice feasibility only**, not a full geometry pre-screen."
    ""
    "## Design baseline"
    sprintf("- Inclination **i = %.0f deg** — Design Concept Phase 9 stage-1 reference.", iDeg)
    "- This table feeds later RAAN/M phase optimization, peak-window stability, and service-focus diagnostics."
    ""
    "## Result policy"
    "- `official = false`"
    "- `publication_grade = false`"
    "- `result_level = design_only` (default; not publication evidence)"
    ""
    "## Outputs"
    "- `phase9_rgt_lattice_table.csv` — full lattice scan"
    "- `phase9_rgt_lattice_feasibility.json` — summary + manual design pairs"
    "- `result_manifest.json` — provenance"
    ""
    sprintf("- Candidates scanned: %d (valid: %d)", nTotal, nValid)
    ""];

fid = fopen(path, 'w');
if fid < 0
    error('TWRNFC:paper:S09AWriteFail', 'Could not write %s', path);
end
c = onCleanup(@() fclose(fid));
for k = 1:numel(lines)
    fprintf(fid, '%s\n', lines(k));
end
end
