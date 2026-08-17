%% S09D_dop_campaign_planner.m
% Build a controlled DOP campaign plan from Phase 9A2 pass_geometry candidates.
%
%   Default: plan only (no DOP execution). Execution requires BOTH:
%     PAPER_ALLOW_ENGINEERING=1  AND  S09D_EXECUTE_DOP=1
%
%   official=false; publication_grade=false throughout.

function S09D_dop_campaign_planner %#ok<DEFNU>

root = fileparts(fileparts(mfilename('fullpath')));
cd(root);
if isempty(getenv('S09D_PRESERVE_MATLAB_PATH'))
    restoredefaultpath;
end
setup_paths();
addpath(fullfile(root, 'scripts_paper', 'paper_utils'));
rehash toolboxcache;

fprintf('S09D_dop_campaign_planner: controlled DOP campaign plan (no DOP unless explicitly authorized)\n');

%% --- Config ---
defaultA2RunId = 'v29_s09a2_geometry_prescreen_20260520T042513Z';
maxJobs = local_env_double('S09D_MAX_JOBS', 240);
planOnly = ~local_env_flag('S09D_EXECUTE_DOP');
engineeringAuth = local_env_flag('PAPER_ALLOW_ENGINEERING');
canExecuteDop = engineeringAuth && ~planOnly;

if ~planOnly && ~engineeringAuth
    error('TWRNFC:paper:S09DNotAuthorized', ...
        'DOP execution requires PAPER_ALLOW_ENGINEERING=1. Plan-only mode: unset S09D_EXECUTE_DOP.');
end

runId = string(strtrim(getenv('PAPER_RUN_ID')));
if strlength(runId) == 0
    ts = datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd''T''HHmmss''Z');
    runId = "v29_s09d_dop_campaign_plan_" + replace(string(ts), ":", "");
end

resultLevel = "pilot_diagnostic";
dataAssetId = string(strtrim(getenv('PAPER_DATA_ASSET_ID')));
if strlength(dataAssetId) == 0
    dataAssetId = "gnss_brdm_2025_125_01d_single_day";
end

runRoot = fullfile(root, 'data', 'paper_results', char(runId));
if ~isfolder(runRoot)
    mkdir(runRoot);
end
logPath = fullfile(runRoot, 's09d_terminal.log');
diary(logPath);
diary on;
cDiary = onCleanup(@() diary('off'));

%% --- Load Phase 9A2 pass_geometry ---
[a2RunId, a2Dir, resultsPath] = local_resolve_a2_inputs(root, defaultA2RunId);
Tgeo = local_read_csv(resultsPath);
st = string(Tgeo.screen_status);
Tpass = Tgeo(st == "pass_geometry", :);
nPassTotal = height(Tpass);
if nPassTotal == 0
    error('TWRNFC:paper:S09DNoCandidates', 'No pass_geometry rows in %s', resultsPath);
end

[Tsel, selMeta] = local_select_balanced(Tpass, maxJobs);
nPlanned = height(Tsel);

%% --- Build DOP job table ---
runMode = repmat("dop_pilot", nPlanned, 1);
if canExecuteDop
    runMode(:) = "dop_engineering";
end
execStatus = repmat("pending_plan", nPlanned, 1);
if canExecuteDop
    execStatus(:) = "pending_execution";
elseif ~engineeringAuth
    execStatus(:) = "blocked_no_engineering_auth";
end

dopJobId = strings(nPlanned, 1);
for k = 1:nPlanned
    dopJobId(k) = "DOP_" + string(Tsel.job_id(k));
end

expectedDir = strings(nPlanned, 1);
manifestPath = strings(nPlanned, 1);
for k = 1:nPlanned
    sub = fullfile(runRoot, 'jobs', char(dopJobId(k)));
    expectedDir(k) = string(sub);
    manifestPath(k) = string(fullfile(sub, 'result_manifest.json'));
end

Tdop = table();
Tdop.dop_job_id = dopJobId(:);
Tdop.source_geometry_job_id = string(Tsel.job_id);
Tdop.source_s09a2_run_id = repmat(string(a2RunId), nPlanned, 1);
Tdop.candidate_id = string(Tsel.candidate_id);
Tdop.design_id = string(Tsel.design_id);
Tdop.family = string(Tsel.family);
Tdop.phase_offset_id = string(Tsel.phase_offset_id);
Tdop.raan_offset_deg = Tsel.raan_offset_deg(:);
Tdop.mean_anomaly_offset_deg = Tsel.mean_anomaly_offset_deg(:);
Tdop.Ns = Tsel.Ns(:);
Tdop.Np = Tsel.Np(:);
Tdop.Nd = Tsel.Nd(:);
Tdop.P = Tsel.P(:);
Tdop.S = Tsel.S(:);
Tdop.F = Tsel.F(:);
Tdop.geometry_coverage_ratio = Tsel.coverage_ratio(:);
Tdop.geometry_pct_ge2 = Tsel.pct_ge2(:);
Tdop.geometry_pct_ge3 = Tsel.pct_ge3(:);
Tdop.geometry_screen_status = string(Tsel.screen_status);
Tdop.run_mode = runMode(:);
Tdop.data_asset_id = repmat(string(dataAssetId), nPlanned, 1);
Tdop.grid_id = repmat("pilot_7x7", nPlanned, 1);
Tdop.time_grid_id = repmat("pilot_1d_5min_289ep", nPlanned, 1);
Tdop.mask_id = repmat("open_sky_10deg", nPlanned, 1);
Tdop.status = execStatus(:);
Tdop.execute_dop = false(nPlanned, 1);
Tdop.expected_output_dir = expectedDir(:);
Tdop.manifest_path = manifestPath(:);
Tdop.terminal_log_path = repmat("", nPlanned, 1);
Tdop.dop_executed = false(nPlanned, 1);

%% --- Optional execution (authorized only) ---
nExecuted = 0;
if canExecuteDop
    maxExec = local_env_double('S09D_EXECUTE_MAX_JOBS', min(4, nPlanned));
    fprintf('  authorized DOP execution capped at %d jobs (pilot slice)\n', maxExec);
    for k = 1:maxExec
        local_execute_one_dop_job(root, Tdop(k, :), runRoot, logPath);
        nExecuted = nExecuted + 1;
    end
end

%% --- Write outputs ---
writetable(Tdop, fullfile(runRoot, 'dop_campaign_jobs.csv'));
writetable(Tsel, fullfile(runRoot, 'dop_campaign_selected_pass_geometry.csv'));
local_write_json(fullfile(runRoot, 'dop_campaign_jobs.json'), table2struct(Tdop));
local_write_json(fullfile(runRoot, 'dop_campaign_plan_summary.json'), ...
    local_build_summary(runId, a2RunId, resultsPath, nPassTotal, nPlanned, selMeta, ...
    resultLevel, dataAssetId, canExecuteDop, engineeringAuth, planOnly, nExecuted, Tdop));
local_write_plan_report(fullfile(runRoot, 'dop_campaign_plan_report.md'), runId, a2RunId, ...
    selMeta, canExecuteDop, engineeringAuth, nPassTotal, nPlanned, nExecuted);

manifest = struct( ...
    'run_id', char(runId), ...
    'script_name', 'scripts_paper/S09D_dop_campaign_planner.m', ...
    'pipeline_entry', 'scripts_paper/S09D_dop_campaign_planner.m', ...
    'result_level', char(resultLevel), ...
    'authorization_status', 'pilot_or_geometry_only_authorized', ...
    'official', false, ...
    'publication_grade', false, ...
    'data_asset_id', char(dataAssetId), ...
    'grid_id', 'pilot_7x7', ...
    'time_grid_id', 'pilot_1d_5min_289ep', ...
    'mask_id', 'open_sky_10deg', ...
    'evaluator_version', char(navperf.dop_evaluator_version()), ...
    'parser_version', 'not_used_in_plan_only_mode', ...
    'bds_parser_version', 'not_used_in_plan_only_mode', ...
    'source_s09a2_run_id', char(a2RunId), ...
    'source_geometry_results', char(resultsPath), ...
    'selected_jobs_total', nPlanned, ...
    'selected_jobs_by_family', selMeta.selected_by_family, ...
    'imbalance_ratio', selMeta.imbalance_ratio, ...
    'family_comparison_enabled', selMeta.family_comparison_enabled, ...
    % NOTE: S09D is a campaign planner, not a DOP executor.
    % All per-job stubs have dop_computed=false.
    % dop_computed will only become true after S06 execution.
    % Root manifest dop_computed is therefore always false from S09D.
    'dop_computed', false, ...  % S09D never computes DOP values; execution stubs only — use S06 for actual computation
    'pdop_computed', false, ...  % S09D never computes PDOP; use S06 for actual computation
    'dop_execution_authorized', engineeringAuth, ...
    'plan_only', planOnly, ...
    'terminal_log_path', logPath, ...
    'clock_model', struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true), ...
    'constellation_type', 'dop_campaign_plan', ...
    'forbidden_inputs_used', {{}}, ...
    'legacy_inputs_used', {{}}, ...
    'metrics', struct( ...
        'n_pass_geometry_total', nPassTotal, ...
        'n_jobs_planned', nPlanned, ...
        'n_dop_executed', nExecuted));

write_result_manifest(manifest, root);

fprintf('S09D done: run_id=%s planned=%d executed=%d plan_only=%d\n', ...
    char(runId), nPlanned, nExecuted, planOnly);

end

%% --- Resolution ---

function [a2RunId, a2Dir, resultsPath] = local_resolve_a2_inputs(root, defaultId)
a2RunId = string(strtrim(getenv('S09A2_RUN_ID')));
if strlength(a2RunId) == 0
    a2RunId = string(strtrim(getenv('PHASE9A2_RUN_ID')));
end
if strlength(a2RunId) == 0
    a2RunId = defaultId;
end
a2Dir = string(strtrim(getenv('S09A2_RUN_DIR')));
if strlength(a2Dir) == 0
    a2Dir = fullfile(root, 'data', 'paper_results', char(a2RunId));
end
resultsPath = string(strtrim(getenv('S09A2_GEOMETRY_RESULTS_PATH')));
if strlength(resultsPath) == 0
    resultsPath = fullfile(a2Dir, 'geometry_prescreen_results.csv');
end
if ~isfile(resultsPath)
    error('TWRNFC:paper:S09DMissingInput', 'Geometry results not found: %s', resultsPath);
end
end

function [Tsel, meta] = local_select_balanced(Tpass, maxJobs)
Tpass = sortrows(Tpass, {'family', 'candidate_id', 'job_id'});
fam = string(Tpass.family);
rnfcRows = find(fam == "RNFC");
walkerRows = find(fam == "Walker-LowCost" | fam == "Walker");
if isinf(maxJobs)
    cap = height(Tpass);
else
    cap = floor(maxJobs);
end
nR = floor(cap / 2);
nW = cap - nR;
pickR = rnfcRows(1:min(nR, numel(rnfcRows)));
pickW = walkerRows(1:min(nW, numel(walkerRows)));
idx = local_interleave(pickR, pickW, cap);
Tsel = Tpass(idx, :);
meta = local_selection_meta(Tsel);
end

function idx = local_interleave(pickR, pickW, cap)
idx = zeros(0, 1);
ir = 1;
iw = 1;
while numel(idx) < cap && (ir <= numel(pickR) || iw <= numel(pickW))
    if ir <= numel(pickR)
        idx(end + 1, 1) = pickR(ir); %#ok<AGROW>
        ir = ir + 1;
        if numel(idx) >= cap, break; end
    end
    if iw <= numel(pickW)
        idx(end + 1, 1) = pickW(iw); %#ok<AGROW>
        iw = iw + 1;
    end
end
end

function meta = local_selection_meta(Tsel)
fam = string(Tsel.family);
nR = sum(fam == "RNFC");
nW = sum(fam == "Walker-LowCost" | fam == "Walker");
meta.selected_by_family = struct('RNFC', nR, 'Walker_LowCost', nW);
if min(nR, nW) > 0
    meta.imbalance_ratio = max(nR, nW) / min(nR, nW);
else
    meta.imbalance_ratio = inf;
end
meta.family_comparison_enabled = isfinite(meta.imbalance_ratio) && meta.imbalance_ratio <= 2.0;
end

function local_execute_one_dop_job(root, jobRow, runRoot, parentLog)
% Minimal authorized pilot slice — writes per-job manifest stub; full DOP campaign is separate.
jobDir = fullfile(runRoot, 'jobs', char(jobRow.dop_job_id));
if ~isfolder(jobDir)
    mkdir(jobDir);
end
stub = struct( ...
    'dop_job_id', char(jobRow.dop_job_id), ...
    'source_geometry_job_id', char(jobRow.source_geometry_job_id), ...
    'status', 'execution_skipped_use_full_s06_pipeline', ...
    'note', 'S09D pilot execution slot reserved; use S06/S07a authorized pipeline for full DOP matrices.', ...
    'official', false, ...
    'publication_grade', false, ...
    'dop_computed', false, ...
    'pdop_computed', false);
local_write_json(fullfile(jobDir, 'dop_job_execution_stub.json'), stub);
jm = struct( ...
    'run_id', char(jobRow.dop_job_id), ...
    'script_name', 'scripts_paper/S09D_dop_campaign_planner.m', ...
    'result_level', 'pilot_diagnostic', ...
    'authorization_status', 'PAPER_ALLOW_ENGINEERING=1', ...
    'official', false, ...
    'publication_grade', false, ...
    'data_asset_id', char(jobRow.data_asset_id), ...
    'evaluator_version', char(navperf.dop_evaluator_version()), ...
    'clock_model', struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true), ...
    'dop_computed', false, ...
    'pdop_computed', false, ...
    'terminal_log_path', parentLog, ...
    'pipeline_entry', 'scripts_paper/S09D_dop_campaign_planner.m');
write_result_manifest(jm, root);
end

function s = local_build_summary(runId, a2RunId, resultsPath, nPass, nPlan, selMeta, ...
    resultLevel, dataAssetId, canExec, engAuth, planOnly, nExec, Tdop)
s = struct();
s.run_id = char(runId);
s.result_level = char(resultLevel);
s.official = false;
s.publication_grade = false;
s.dop_computed = false;  % S09D never computes DOP values; use S06 for actual computation
s.pdop_computed = false;
s.source_s09a2_run_id = char(a2RunId);
s.source_geometry_results = char(resultsPath);
s.n_pass_geometry_total = nPass;
s.n_jobs_planned = nPlan;
s.selected_jobs_by_family = selMeta.selected_by_family;
s.imbalance_ratio = selMeta.imbalance_ratio;
s.family_comparison_enabled = selMeta.family_comparison_enabled;
s.dop_execution_authorized = engAuth;
s.plan_only = planOnly;
s.n_dop_executed = nExec;
s.warnings = { ...
    'This is a DOP campaign PLAN; pass_geometry does not imply PDOP superiority.', ...
    'Do not interpret plan ranks as RNFC vs Walker conclusions.', ...
    'Full DOP requires PAPER_ALLOW_ENGINEERING=1 and adequate BRDM span.'};
s.run_mode_counts = struct('dop_pilot', sum(string(Tdop.run_mode) == "dop_pilot"), ...
    'dop_engineering', sum(string(Tdop.run_mode) == "dop_engineering"));
end

function local_write_plan_report(path, runId, a2RunId, selMeta, canExec, engAuth, nPass, nPlan, nExec)
lines = { ...
    '# DOP Campaign Plan Report (S09D)', '', ...
    '## Scope', ...
    'Controlled DOP job table derived from Phase 9A2 `pass_geometry` candidates.', ...
  '**No PDOP conclusions.** **No official/publication_grade.**', '', ...
    '## Inputs', ...
    sprintf('- source S09A2 run: %s', a2RunId), ...
    sprintf('- pass_geometry rows: %d', nPass), ...
    sprintf('- planned DOP jobs: %d', nPlan), '', ...
    '## What was NOT done (default)', ...
    '- No full DOP/PDOP matrices (plan-only mode)', ...
    '- No RNFC vs Walker superiority claims', '', ...
    '## Authorization', ...
    sprintf('- PAPER_ALLOW_ENGINEERING: %d', engAuth), ...
    sprintf('- DOP executed in this run: %d', nExec), '', ...
    '## Family balance', ...
    sprintf('- imbalance_ratio: %.3f', selMeta.imbalance_ratio), ...
    sprintf('- family_comparison_enabled: %d', selMeta.family_comparison_enabled), '', ...
    '## Next steps', ...
    '- Obtain 7-14 day BRDM (engineering_prep)', ...
    '- Run authorized DOP via S06/S07a pipeline with frozen design_id', ...
    '- Add BDS SP3/golden truth fixture before broadcast position claims', ''};
fid = fopen(path, 'w');
if fid < 0, error('TWRNFC:paper:S09DWriteFail', 'Could not write %s', path); end
c = onCleanup(@() fclose(fid));
for k = 1:numel(lines)
    fprintf(fid, '%s\n', lines{k});
end
end

function T = local_read_csv(path)
opts = detectImportOptions(path, 'Delimiter', ',', 'VariableNamingRule', 'preserve');
T = readtable(path, opts);
end

function v = local_env_double(name, defaultVal)
s = strtrim(getenv(name));
if isempty(s), v = defaultVal; else, v = str2double(s); end
end

function tf = local_env_flag(name)
tf = ismember(lower(strtrim(getenv(name))), {'1', 'true', 'yes', 'on'});
end

function local_write_json(path, s)
fid = fopen(path, 'w');
if fid < 0, error('TWRNFC:paper:S09DWriteFail', 'Could not write %s', path); end
c = onCleanup(@() fclose(fid));
fprintf(fid, '%s', jsonencode(s));
end
