%% S09C0_candidate_materialization.m
% Phase 9C-0: RNFC/Walker candidate pools and phase-scan job tables (no access/DOP/BDS).
%
%   Reads Phase 9B design matrix outputs; writes candidate pools and job tables under
%   data/paper_results/<run_id>/.

function S09C0_candidate_materialization %#ok<DEFNU>

root = fileparts(fileparts(mfilename('fullpath')));
cd(root);
if isempty(getenv('S09C0_PRESERVE_MATLAB_PATH'))
    restoredefaultpath;
end
setup_paths();
addpath(fullfile(root, 'scripts_paper', 'paper_utils'));

fprintf('S09C0_candidate_materialization: Phase 9C-0 candidate materialization\n');

%% --- Defaults ---
defaultPhase9bRunId = '20260518T160004Z_phase9b_design_matrix';
defaultMaxPerRgt = 3;
defaultPhaseGridMode = 'smoke_90';
epochRefUtc = datetime(2025, 1, 1, 0, 0, 0, 'TimeZone', 'UTC');

phase9bRunId = local_resolve_phase9b_run_id(defaultPhase9bRunId);
phase9bDir = local_resolve_phase9b_run_dir(root, phase9bRunId);

runId = string(strtrim(getenv('PAPER_RUN_ID')));
if strlength(runId) == 0
    ts = datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd''T''HHmmss''Z');
    runId = replace(string(ts), ":", "") + "_phase9c0_candidate_materialization";
end

resultLevel = string(strtrim(getenv('PAPER_RESULT_LEVEL')));
if strlength(resultLevel) == 0
    resultLevel = "pilot_diagnostic";
end
resultLevel = lower(resultLevel);

dataAssetId = string(strtrim(getenv('PAPER_DATA_ASSET_ID')));
if strlength(dataAssetId) == 0
    dataAssetId = "design_only_no_brdm";
end

maxPerRgt = local_env_double('PHASE9C_RNFC_MAX_PER_RGT', defaultMaxPerRgt);
phaseGridMode = lower(string(strtrim(getenv('PHASE9C_PHASE_GRID_MODE'))));
if strlength(phaseGridMode) == 0
    phaseGridMode = defaultPhaseGridMode;
end

%% --- Load Phase 9B ---
rnfcPath = fullfile(phase9bDir, 'phase9b_rnfc_design_matrix.csv');
walkerPath = fullfile(phase9bDir, 'phase9b_walker_lowcost_matrix.csv');
phasePath = fullfile(phase9bDir, 'phase9b_phase_offset_grid.csv');
summaryPath = fullfile(phase9bDir, 'phase9b_design_matrix_summary.json');
for p = {rnfcPath, walkerPath, phasePath, summaryPath}
    if ~isfile(p{1})
        error('TWRNFC:paper:S09C0MissingInput', 'Phase 9B file not found: %s', p{1});
    end
end

TrnfcIn = readtable(rnfcPath);
TwalkerIn = readtable(walkerPath);
TphaseFull = readtable(phasePath);
phase9bSummary = jsondecode(fileread(summaryPath));

%% --- RNFC candidate pool ---
[TrnfcPool, rnfcMeta] = local_build_rnfc_pool(TrnfcIn, maxPerRgt);

%% --- Walker candidate pool ---
[TwalkerPool, walkerMeta] = local_build_walker_pool(TwalkerIn, epochRefUtc);

%% --- Phase grids ---
TsmokeGrid = local_build_smoke90_grid();
TphaseFull30 = TphaseFull; %#ok<NASGU> % used for full preview only

%% --- Job tables ---
[TsmokeJobs, nSmokeJobs] = local_build_phase_scan_jobs( ...
    TrnfcPool, TwalkerPool, TsmokeGrid, 'smoke_phase_alignment_geometry_only');
[TfullPreview, nFullPreview] = local_build_phase_scan_jobs( ...
    TrnfcPool, TwalkerPool, TphaseFull, 'full_phase_grid_preview_only');

%% --- Output ---
runRoot = fullfile(root, 'data', 'paper_results', char(runId));
if ~isfolder(runRoot)
    mkdir(runRoot);
end

writetable(TrnfcPool, fullfile(runRoot, 'phase9c0_rnfc_candidate_pool.csv'));
writetable(TwalkerPool, fullfile(runRoot, 'phase9c0_walker_candidate_pool.csv'));
writetable(TsmokeGrid, fullfile(runRoot, 'phase9c0_phase_grid_smoke90.csv'));
writetable(TsmokeJobs, fullfile(runRoot, 'phase9c0_phase_scan_jobs_smoke90.csv'));
writetable(TfullPreview, fullfile(runRoot, 'phase9c0_phase_scan_jobs_full30_preview.csv'));

nRnfcMat = sum(TrnfcPool.valid);
nWalkerMat = sum(TwalkerPool.valid);
nTotal = nRnfcMat + nWalkerMat;

summaryJson = struct( ...
    'phase_id', 'Phase 9C-0', ...
    'result_level', char(resultLevel), ...
    'official', false, ...
    'publication_grade', false, ...
    'source_phase9b_run_id', char(phase9bRunId), ...
    'source_phase9b_run_dir', phase9bDir, ...
    'objective', 'Candidate pools and phase-scan job tables only (no coverage, BDS, PDOP, visibility)', ...
    'n_rnfc_design_rows_input', height(TrnfcIn), ...
    'n_walker_design_rows_input', height(TwalkerIn), ...
    'rnfc_max_per_rgt', maxPerRgt, ...
    'phase_grid_mode', char(phaseGridMode), ...
    'n_rnfc_candidates_materialized', height(TrnfcPool), ...
    'n_rnfc_candidates_valid', nRnfcMat, ...
    'n_walker_candidates_materialized', height(TwalkerPool), ...
    'n_walker_candidates_valid', nWalkerMat, ...
    'n_total_candidates', height(TrnfcPool) + height(TwalkerPool), ...
    'n_total_candidates_valid', nTotal, ...
    'phase_grid_smoke90_count', height(TsmokeGrid), ...
    'phase_grid_full30_count', height(TphaseFull), ...
    'n_smoke_jobs', nSmokeJobs, ...
    'n_full_preview_jobs', nFullPreview, ...
    'execute_access', false, ...
    'execute_dop', false, ...
    'execute_bds', false, ...
    'rnfc_sampling', rnfcMeta, ...
    'walker_expansion', walkerMeta, ...
    'notes', ['Phase 9C-0 materializes RNFC/Walker indices and phase-scan job tables only. ', ...
        'smoke_90 is the default executable job scope; full_30 preview is not executed. ', ...
        'official=false; publication_grade=false.']);

local_write_json(fullfile(runRoot, 'phase9c0_candidate_pool_summary.json'), summaryJson);
local_write_readme(fullfile(runRoot, 'README.md'), runId, phase9bRunId, summaryJson);

manifest = struct( ...
    'run_id', char(runId), ...
    'result_level', char(resultLevel), ...
    'official', false, ...
    'publication_grade', false, ...
    'data_asset_id', char(dataAssetId), ...
    'evaluator_version', char(navperf.dop_evaluator_version()), ...
    'clock_model', struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true), ...
    'constellation_type', 'candidate_materialization_only', ...
    'pipeline_entry', 'scripts_paper/S09C0_candidate_materialization.m', ...
    'authorization_status', 'Phase9_candidate_materialization_only', ...
    'forbidden_inputs_used', {{}}, ...
    'legacy_inputs_used', {{}}, ...
    'metrics', struct( ...
        'n_rnfc_candidates_materialized', height(TrnfcPool), ...
        'n_walker_candidates_materialized', height(TwalkerPool), ...
        'n_total_candidates', height(TrnfcPool) + height(TwalkerPool), ...
        'n_smoke_jobs', nSmokeJobs, ...
        'n_full_preview_jobs', nFullPreview));

write_result_manifest(manifest, root);

fprintf('S09C0 done: run_id=%s\n', char(runId));
fprintf('  RNFC candidates: %d (valid %d)\n', height(TrnfcPool), nRnfcMat);
fprintf('  Walker candidates: %d (valid %d)\n', height(TwalkerPool), nWalkerMat);
fprintf('  smoke jobs: %d | full preview jobs: %d\n', nSmokeJobs, nFullPreview);

end

%% --- Local helpers ---

function runId = local_resolve_phase9b_run_id(defaultId)
runId = string(strtrim(getenv('PHASE9B_RUN_ID')));
if strlength(runId) == 0
    runId = defaultId;
end
end

function dirOut = local_resolve_phase9b_run_dir(root, runId)
dirOut = string(strtrim(getenv('PHASE9B_RUN_DIR')));
if strlength(dirOut) == 0
    dirOut = fullfile(root, 'data', 'paper_results', char(runId));
end
if ~isfolder(dirOut)
    error('TWRNFC:paper:S09C0MissingInput', 'Phase 9B run directory not found: %s', dirOut);
end
end

function v = local_env_double(name, defaultVal)
s = strtrim(getenv(name));
if isempty(s)
    v = defaultVal;
else
    v = str2double(s);
    if ~isfinite(v) || v < 1
        error('TWRNFC:paper:S09C0InvalidEnv', '%s must be a positive number.', name);
    end
    v = floor(v);
end
end

function [Tpool, meta] = local_build_rnfc_pool(TrnfcIn, maxPerRgt)
meta = struct('used_stratified_sampling', false, 'used_first_middle_last', false, ...
    'design_rows_processed', height(TrnfcIn));
rows = {};
designIds = string(TrnfcIn.design_id);
for r = 1:height(TrnfcIn)
    Ns = TrnfcIn.Ns(r);
    Np = TrnfcIn.Np(r);
    Nd = TrnfcIn.Nd(r);
    srcId = designIds(r);
    designSet = string(TrnfcIn.design_set(r));
    altKm = TrnfcIn.altitude_km(r);
    aM = TrnfcIn.semi_major_axis_m(r);
    incDeg = TrnfcIn.inclination_deg(r);
    ecc = TrnfcIn.ecc(r);
    argpDeg = TrnfcIn.argp_deg(r);

    constSet = rnfc.enumerate_all(Ns, [Np, Nd], 'deduplicate', true, 'verbose', false);
    nTot = numel(constSet);
    [selectedIdx, sampleMethod] = local_select_rnfc_indices(constSet, maxPerRgt);
    if sampleMethod == "stratified"
        meta.used_stratified_sampling = true;
    elseif sampleMethod == "first_middle_last"
        meta.used_first_middle_last = true;
    end

    orbitCommon = struct('a', aM, 'e', ecc, 'i', deg2rad(incDeg), 'argp', deg2rad(argpDeg));
    for j = 1:numel(selectedIdx)
        idx = selectedIdx(j);
        params = constSet(idx);
        [materialized, matNote, valid, rejectReason] = local_try_rnfc_materialize( ...
            params, orbitCommon, Ns);
        cid = sprintf('RNFC_Ns%d_Np%d_Nd%d_idx%04d', Ns, Np, Nd, idx);
        rows{end + 1, 1} = {cid, 'RNFC', char(srcId), char(designSet), Ns, Np, Nd, ...
            idx, nTot, char(sampleMethod), altKm, aM, incDeg, ecc, argpDeg, ...
            materialized, matNote, valid, char(rejectReason)}; %#ok<AGROW>
    end
end

if isempty(rows)
    Tpool = local_empty_rnfc_table();
else
    M = vertcat(rows{:});
    Tpool = cell2table(M, 'VariableNames', { ...
        'candidate_id', 'constellation_family', 'source_design_id', 'design_set', ...
        'Ns', 'Np', 'Nd', 'rnfc_candidate_index', 'rnfc_candidate_count_total', ...
        'sample_method', 'altitude_km', 'semi_major_axis_m', 'inclination_deg', ...
        'ecc', 'argp_deg', 'materialized', 'materialization_note', 'valid', 'reject_reason'});
end
end

function [selectedIdx, sampleMethod] = local_select_rnfc_indices(constSet, maxPerRgt)
nTot = numel(constSet);
if nTot == 0
    selectedIdx = zeros(0, 1);
    sampleMethod = "none";
    return
end
if nTot <= maxPerRgt
    selectedIdx = (1:nTot).';
    sampleMethod = "all";
    return
end
try
    opts = struct('mode', 'stratified', 'max_configs', maxPerRgt);
    [selectedIdx, ~] = rnfc.stratified_sample_indices(constSet, opts);
    selectedIdx = selectedIdx(:);
    if isempty(selectedIdx)
        error('TWRNFC:paper:S09C0EmptySample', 'stratified_sample_indices returned empty.');
    end
    sampleMethod = "stratified";
catch
    if nTot >= 3
        selectedIdx = unique([1; round(nTot / 2); nTot], 'stable');
    else
        selectedIdx = (1:nTot).';
    end
    sampleMethod = "first_middle_last";
end
if numel(selectedIdx) > maxPerRgt
    selectedIdx = selectedIdx(1:maxPerRgt);
end
end

function [materialized, matNote, valid, rejectReason] = local_try_rnfc_materialize(params, orbitCommon, Ns)
materialized = false;
matNote = '';
valid = false;
rejectReason = '';
try
    const0 = rnfc.params_to_constellation(params, orbitCommon);
    materialized = true;
    if isfield(const0, 'sats')
        nSats = numel(const0.sats);
        valid = (nSats == Ns);
        if valid
            matNote = 'params_to_constellation_ok';
        else
            matNote = 'satellite_count_mismatch';
            rejectReason = sprintf('expected_Ns_%d_got_%d', Ns, nSats);
        end
    else
        matNote = 'missing_sats_field';
        rejectReason = 'missing_sats_field';
    end
catch ME
    materialized = false;
    matNote = 'unable_to_materialize';
    rejectReason = ME.identifier;
    if strlength(string(ME.message)) > 0
        rejectReason = char(string(ME.identifier) + ": " + string(ME.message));
    end
end
end

function [Tpool, meta] = local_build_walker_pool(TwalkerIn, epochRefUtc)
meta = struct('F_coverage', '0:(P-1)_per_design_row', 'rows_expanded', 0);
rows = {};
for r = 1:height(TwalkerIn)
    if ~logical(TwalkerIn.valid(r))
        continue
    end
    Ns = TwalkerIn.Ns(r);
    P = TwalkerIn.P(r);
    S = TwalkerIn.S(r);
    srcDesign = string(TwalkerIn.design_id(r));
    [NpRef, NdRef] = local_parse_np_nd(srcDesign);
    altKm = TwalkerIn.altitude_km_reference(r);
    aM = TwalkerIn.semi_major_axis_m_reference(r);
    incDeg = TwalkerIn.inclination_deg(r);
    ecc = TwalkerIn.ecc(r);
    argpDeg = TwalkerIn.argp_deg(r);
    iRad = deg2rad(incDeg);
    argpRad = deg2rad(argpDeg);

    for F = 0:(P - 1)
        [materialized, matNote, valid, rejectReason] = local_try_walker_materialize( ...
            Ns, P, S, F, aM, ecc, iRad, argpRad, epochRefUtc);
        cid = sprintf('WLC_Ns%d_P%d_S%d_F%d_RGT%d_%d', Ns, P, S, F, NpRef, NdRef);
        rows{end + 1, 1} = {cid, 'Walker-LowCost', Ns, P, S, F, NpRef, NdRef, ...
            altKm, aM, incDeg, ecc, argpDeg, materialized, matNote, valid, ...
            char(rejectReason)}; %#ok<AGROW>
        meta.rows_expanded = meta.rows_expanded + 1;
    end
end

if isempty(rows)
    Tpool = local_empty_walker_table();
else
    M = vertcat(rows{:});
    Tpool = cell2table(M, 'VariableNames', { ...
        'candidate_id', 'constellation_family', 'Ns', 'P', 'S', 'F', ...
        'Np_reference', 'Nd_reference', 'altitude_km_reference', ...
        'semi_major_axis_m_reference', 'inclination_deg', 'ecc', 'argp_deg', ...
        'materialized', 'materialization_note', 'valid', 'reject_reason'});
end
end

function [Np, Nd] = local_parse_np_nd(designId)
Np = NaN;
Nd = NaN;
tok = regexp(char(designId), 'Np(\d+)_Nd(\d+)', 'tokens', 'once');
if ~isempty(tok)
    Np = str2double(tok{1});
    Nd = str2double(tok{2});
end
end

function [materialized, matNote, valid, rejectReason] = local_try_walker_materialize( ...
    Ns, P, S, F, aM, ecc, iRad, argpRad, epochRefUtc)
materialized = false;
matNote = '';
valid = false;
rejectReason = '';
if P * S ~= Ns
    matNote = 'table_check_only';
    rejectReason = 'P_times_S_ne_Ns';
    return
end
if F < 0 || F > (P - 1)
    matNote = 'table_check_only';
    rejectReason = 'F_out_of_range';
    return
end
try
    c = validate.build_walker_delta(Ns, P, S, F, aM, ecc, iRad, argpRad, epochRefUtc);
    materialized = true;
    nSats = numel(c.sats);
    valid = (nSats == Ns);
    if valid
        matNote = 'build_walker_delta_ok';
    else
        matNote = 'satellite_count_mismatch';
        rejectReason = sprintf('expected_Ns_%d_got_%d', Ns, nSats);
    end
catch ME
    materialized = false;
    matNote = 'table_check_only';
    valid = (P * S == Ns) && (F >= 0) && (F <= P - 1);
    rejectReason = ME.identifier;
    if strlength(string(ME.message)) > 0
        rejectReason = char(string(ME.identifier) + ": " + string(ME.message));
    end
    if valid
        matNote = 'table_level_valid_build_walker_skipped';
        valid = true;
        rejectReason = '';
    end
end
end

function Tgrid = local_build_smoke90_grid()
raan = (0:90:270).';
moff = (0:90:270).';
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
        phase_grid_id(idx) = sprintf('PG_S90_R%.0f_M%.0f', raan(ir), moff(im));
    end
end
Tgrid = table(phase_grid_id, RAAN_global_offset_deg, M_global_offset_deg);
end

function [Tjobs, nJobs] = local_build_phase_scan_jobs(TrnfcPool, TwalkerPool, Tgrid, runScope)
candRows = {};
if ~isempty(TrnfcPool)
    for r = 1:height(TrnfcPool)
        if ~logical(TrnfcPool.valid(r))
            continue
        end
        candRows{end + 1, 1} = struct( ...
            'candidate_id', string(TrnfcPool.candidate_id(r)), ...
            'constellation_family', "RNFC", ...
            'source_design_id', string(TrnfcPool.source_design_id(r))); %#ok<AGROW>
    end
end
if ~isempty(TwalkerPool)
    for r = 1:height(TwalkerPool)
        if ~logical(TwalkerPool.valid(r))
            continue
        end
        srcId = local_walker_source_design_id(TwalkerPool, r);
        candRows{end + 1, 1} = struct( ...
            'candidate_id', string(TwalkerPool.candidate_id(r)), ...
            'constellation_family', "Walker-LowCost", ...
            'source_design_id', srcId); %#ok<AGROW>
    end
end

if isempty(candRows)
    Tjobs = local_empty_job_table(runScope);
    nJobs = 0;
    return
end

cands = [candRows{:}];
nCand = numel(cands);
nGrid = height(Tgrid);
nJobs = nCand * nGrid;
job_id = strings(nJobs, 1);
candidate_id = strings(nJobs, 1);
constellation_family = strings(nJobs, 1);
source_design_id = strings(nJobs, 1);
phase_grid_id = strings(nJobs, 1);
RAAN_global_offset_deg = zeros(nJobs, 1);
M_global_offset_deg = zeros(nJobs, 1);
run_scope = strings(nJobs, 1);
execute_access = false(nJobs, 1);
execute_dop = false(nJobs, 1);
execute_bds = false(nJobs, 1);

idx = 0;
for ic = 1:nCand
    for ig = 1:nGrid
        idx = idx + 1;
        job_id(idx) = sprintf('JOB_%s_%s', ...
            local_sanitize_id(cands(ic).candidate_id), ...
            local_sanitize_id(Tgrid.phase_grid_id(ig)));
        candidate_id(idx) = cands(ic).candidate_id;
        constellation_family(idx) = cands(ic).constellation_family;
        source_design_id(idx) = cands(ic).source_design_id;
        phase_grid_id(idx) = string(Tgrid.phase_grid_id(ig));
        RAAN_global_offset_deg(idx) = Tgrid.RAAN_global_offset_deg(ig);
        M_global_offset_deg(idx) = Tgrid.M_global_offset_deg(ig);
        run_scope(idx) = runScope;
    end
end

design_id = source_design_id;
phase_offset_id = phase_grid_id;
raan_offset_deg = RAAN_global_offset_deg;
mean_anomaly_offset_deg = M_global_offset_deg;
epoch = repmat(datetime(2025, 5, 5, 0, 0, 0, 'TimeZone', 'UTC'), nJobs, 1);
run_mode = repmat("geometry_only", nJobs, 1);
data_asset_id = repmat("design_only_no_brdm", nJobs, 1);
grid_id = repmat("phase_scan_template", nJobs, 1);
time_grid_id = repmat("smoke90_or_full30", nJobs, 1);
mask_id = repmat("none", nJobs, 1);
expected_output_dir = repmat("", nJobs, 1);
status = repmat("pending", nJobs, 1);
created_at = repmat(datetime('now', 'TimeZone', 'UTC'), nJobs, 1);
completed_at = NaT(nJobs, 1, 'TimeZone', 'UTC');
exit_code = nan(nJobs, 1);
terminal_log_path = repmat("", nJobs, 1);
manifest_path = repmat("", nJobs, 1);

Tjobs = table(job_id, design_id, candidate_id, constellation_family, source_design_id, ...
    phase_grid_id, phase_offset_id, raan_offset_deg, mean_anomaly_offset_deg, epoch, ...
    run_mode, data_asset_id, grid_id, time_grid_id, mask_id, expected_output_dir, ...
    status, created_at, completed_at, exit_code, terminal_log_path, manifest_path, ...
    run_scope, execute_access, execute_dop, execute_bds);
end

function srcId = local_walker_source_design_id(TwalkerPool, r)
Np = TwalkerPool.Np_reference(r);
Nd = TwalkerPool.Nd_reference(r);
P = TwalkerPool.P(r);
srcId = sprintf('WLC_Ns%d_P%d_RGT_Np%d_Nd%d', ...
    TwalkerPool.Ns(r), P, Np, Nd);
end

function s = local_sanitize_id(sIn)
s = regexprep(char(sIn), '[^A-Za-z0-9_]', '_');
end

function T = local_empty_rnfc_table()
T = table('Size', [0, 19], ...
    'VariableTypes', {'string', 'string', 'string', 'string', ...
    'double', 'double', 'double', 'double', 'double', 'string', ...
    'double', 'double', 'double', 'double', 'double', ...
    'logical', 'string', 'logical', 'string'}, ...
    'VariableNames', { ...
    'candidate_id', 'constellation_family', 'source_design_id', 'design_set', ...
    'Ns', 'Np', 'Nd', 'rnfc_candidate_index', 'rnfc_candidate_count_total', ...
    'sample_method', 'altitude_km', 'semi_major_axis_m', 'inclination_deg', ...
    'ecc', 'argp_deg', 'materialized', 'materialization_note', 'valid', 'reject_reason'});
end

function T = local_empty_walker_table()
T = table('Size', [0, 17], ...
    'VariableTypes', {'string', 'string', ...
    'double', 'double', 'double', 'double', 'double', 'double', ...
    'double', 'double', 'double', 'double', 'double', ...
    'logical', 'string', 'logical', 'string'}, ...
    'VariableNames', { ...
    'candidate_id', 'constellation_family', 'Ns', 'P', 'S', 'F', ...
    'Np_reference', 'Nd_reference', 'altitude_km_reference', ...
    'semi_major_axis_m_reference', 'inclination_deg', 'ecc', 'argp_deg', ...
    'materialized', 'materialization_note', 'valid', 'reject_reason'});
end

function T = local_empty_job_table(runScope)
T = table('Size', [0, 11], ...
    'VariableTypes', {'string', 'string', 'string', 'string', 'string', ...
    'double', 'double', 'string', 'logical', 'logical', 'logical'}, ...
    'VariableNames', { ...
    'job_id', 'candidate_id', 'constellation_family', 'source_design_id', ...
    'phase_grid_id', 'RAAN_global_offset_deg', 'M_global_offset_deg', 'run_scope', ...
    'execute_access', 'execute_dop', 'execute_bds'});
if nargin > 0 && strlength(string(runScope)) > 0
    % placeholder for empty
end
end

function local_write_json(path, s)
fid = fopen(path, 'w');
if fid < 0
    error('TWRNFC:paper:S09C0WriteFail', 'Could not write %s', path);
end
c = onCleanup(@() fclose(fid));
fprintf(fid, '%s', jsonencode(s));
end

function local_write_readme(path, runId, phase9bRunId, summary)
lines = { ...
    '# Phase 9C-0 — Candidate Materialization and Phase-Scan Job Table', ...
    '', ...
    sprintf('- **run_id**: %s', char(runId)), ...
    sprintf('- **source_phase9b_run_id**: %s', char(phase9bRunId)), ...
    '', ...
    '## Scope', ...
    '1. Phase 9C-0 only builds RNFC/Walker candidate pools and RAAN/M phase-scan job tables.', ...
    '2. This phase does **not** compute visibility, PDOP, BDS, or service-focus metrics.', ...
    '3. RNFC candidates come from the Phase 9B recommended shortlist with deterministic sampling per RGT (max per design row).', ...
    '4. Walker-LowCost candidates expand each valid design row across F = 0:(P-1), bound to the same RGT orbit references.', ...
    '5. `phase9c0_phase_grid_smoke90.csv` (16 combinations) supports the next-stage lightweight service-centroid / visibility screen.', ...
    '6. `phase9c0_phase_scan_jobs_full30_preview.csv` is preview-only — **not executed** in this phase.', ...
    '7. `official=false`, `publication_grade=false`.', ...
    '', ...
    '## Counts', ...
    sprintf('- RNFC candidates materialized: %d', summary.n_rnfc_candidates_materialized), ...
    sprintf('- Walker candidates materialized: %d', summary.n_walker_candidates_materialized), ...
    sprintf('- smoke_90 jobs: %d', summary.n_smoke_jobs), ...
    sprintf('- full_30 preview jobs: %d', summary.n_full_preview_jobs)};

fid = fopen(path, 'w');
if fid < 0
    error('TWRNFC:paper:S09C0WriteFail', 'Could not write %s', path);
end
c = onCleanup(@() fclose(fid));
for k = 1:numel(lines)
    fprintf(fid, '%s\n', lines{k});
end
end
