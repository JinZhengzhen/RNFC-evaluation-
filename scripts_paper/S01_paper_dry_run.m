%% S01_paper_dry_run.m
%S01_PAPER_DRY_RUN  Paper dry-run / smoke / pilot_diagnostic template only.
%
%   Does NOT run full scientific evaluation. Does NOT read legacy archives.
%   official publication-grade result count remains 0.
%
%   Environment:
%     PAPER_RESULT_LEVEL   dry_run | smoke | pilot_diagnostic  (default: dry_run)
%     PAPER_RUN_ID         optional; auto-generated if empty
%     PAPER_SHORT_TAG      optional tag for run_id (default: template)
%     PAPER_DATA_ASSET_ID  optional (default: single-day BRDM smoke id)
%
%   Writes under data/paper_results/<run_id>/:
%     result_manifest.json, README.md, gate_summary.json, no_op_summary.json
%
%   Forbidden result_level: engineering, paper_candidate, official, official_publication_grade

function S01_paper_dry_run %#ok<DEFNU>
root = fileparts(fileparts(mfilename('fullpath')));
level = local_resolveResultLevel();
local_rejectForbiddenLevels(level);
local_assertAuthorizationAllowsLevel(level);

runId = string(strtrim(getenv('PAPER_RUN_ID')));
shortTag = string(strtrim(getenv('PAPER_SHORT_TAG')));
if strlength(shortTag) == 0
    shortTag = "template";
end
if strlength(runId) == 0
    runId = local_generateRunId(level, shortTag);
end

dataAssetId = string(strtrim(getenv('PAPER_DATA_ASSET_ID')));
if strlength(dataAssetId) == 0
    dataAssetId = "gnss_brdm_2025_125_01d_single_day";
end
local_enforceSingleDayAssetCeiling(level, dataAssetId);

runRoot = fullfile(root, 'data', 'paper_results', char(runId));
local_ensureDir(runRoot);

manifest = local_buildManifest(runId, level, dataAssetId);
manifestPath = fullfile(runRoot, 'result_manifest.json');
local_writeJson(manifestPath, manifest);

readmePath = fullfile(runRoot, 'README.md');
local_writeReadme(readmePath, runId, level);

gatePath = fullfile(runRoot, 'gate_summary.json');
gate = struct( ...
    's00_required', true, ...
    's01_mode', char(level), ...
    'official_publication_grade_result_count', 0, ...
    'notes', "Non-numerical dry-run gate summary only — not a scientific result.");
local_writeJson(gatePath, gate);

noopPath = fullfile(runRoot, 'no_op_summary.json');
noop = struct( ...
    'pipeline_entry', manifest.pipeline_entry, ...
    'numerical_pipeline_executed', false, ...
    'metrics_written', false, ...
    'figures_written', false);
local_writeJson(noopPath, noop);

fprintf('S01_paper_dry_run: %s complete (non-numerical)\n', level);
fprintf('  run_root: %s\n', runRoot);
fprintf('  result_manifest.json written\n');
fprintf('  official=false publication_grade=false authorization_status=%s\n', manifest.authorization_status);
fprintf('S01: returning without scientific evaluation.\n');
end

%% --- Validation ---

function level = local_resolveResultLevel()
v = lower(strtrim(getenv('PAPER_RESULT_LEVEL')));
if strlength(v) == 0
    v = "dry_run";
end
allowed = ["dry_run", "smoke", "pilot_diagnostic"];
if ~ismember(v, allowed)
    error('TWRNFC:paper:InvalidResultLevel', ...
        'PAPER_RESULT_LEVEL must be dry_run, smoke, or pilot_diagnostic (got "%s").', v);
end
level = string(v);
end

function local_rejectForbiddenLevels(level)
blocked = ["engineering", "paper_candidate", "official", "official_publication_grade"];
if ismember(level, blocked)
    error('TWRNFC:paper:ForbiddenResultLevel', ...
        'result_level "%s" is forbidden while Round 07B is not authorized.', level);
end
if level == "official" || level == "official_publication_grade"
    error('TWRNFC:paper:ForbiddenOfficialLevel', ...
        'result_level official / official_publication_grade hard-rejected.');
end
end

function local_assertAuthorizationAllowsLevel(level)
auth = "Round07B_NOT_AUTHORIZED";
if auth == "Round07B_NOT_AUTHORIZED"
    if level == "official" || level == "official_publication_grade"
        error('TWRNFC:paper:AuthBlocksOfficial', 'authorization_status blocks official levels.');
    end
end
end

function local_enforceSingleDayAssetCeiling(level, dataAssetId)
if contains(lower(dataAssetId), "single_day") || contains(lower(dataAssetId), "01d")
    maxLevel = "pilot_diagnostic";
    order = ["dry_run", "smoke", "pilot_diagnostic", "engineering", "paper_candidate", "official_publication_grade"];
    if find(level == order) > find(maxLevel == order)
        error('TWRNFC:paper:SingleDayAssetCeiling', ...
            'Single-day BRDM asset "%s" cannot support result_level "%s" (max pilot_diagnostic).', ...
            dataAssetId, level);
    end
end
end

%% --- Manifest ---

function m = local_buildManifest(runId, level, dataAssetId)
m = struct();
m.run_id = char(runId);
m.result_level = char(level);
m.official = false;
m.publication_grade = false;
m.clock_model = struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true);
m.data_asset_id = char(dataAssetId);
m.evaluator_version = 'paper_gate_unversioned_v0';
m.pipeline_entry = 'scripts_paper/S01_paper_dry_run.m';
m.forbidden_inputs_used = {};
m.legacy_inputs_used = {};
m.authorization_status = 'Round07B_NOT_AUTHORIZED';
m.created_utc = char(datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyy-MM-dd''T''HH:mm:ss''Z'''));
m.notes = 'S01 dry-run manifest — not a numerical or publication-grade result.';
m.schema_note = 'round07b_precheck_dry_run';
end

function runId = local_generateRunId(level, shortTag)
ts = datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd''T''HHmmss''Z');
runId = string(ts) + "_" + level + "_" + shortTag;
runId = replace(runId, ":", "");
end

%% --- IO ---

function local_ensureDir(p)
if ~isfolder(p)
    mkdir(p);
end
end

function local_writeJson(path, s)
fid = fopen(path, 'w');
if fid < 0
    error('TWRNFC:paper:JsonWriteFail', 'Could not write %s.', path);
end
c = onCleanup(@() fclose(fid));
fprintf(fid, '%s', jsonencode(s));
end

function local_writeReadme(path, runId, level)
body = sprintf([ ...
    '# Paper run folder (non-result)\n\n' ...
    '- **run_id**: `%s`\n' ...
    '- **result_level**: `%s`\n' ...
    '- **official**: false\n' ...
    '- **publication_grade**: false\n' ...
    '- **authorization_status**: Round07B_NOT_AUTHORIZED\n\n' ...
    'Created by `scripts_paper/S01_paper_dry_run.m`. ' ...
    'This is **not** a scientific result. **Official publication-grade result count = 0.**\n' ...
    'S00 PASS does not mean paper-ready.\n' ...
    ], runId, level);
fid = fopen(path, 'w');
if fid < 0
    error('TWRNFC:paper:ReadmeWriteFail', 'Could not write %s.', path);
end
c = onCleanup(@() fclose(fid));
fprintf(fid, '%s', body);
end
