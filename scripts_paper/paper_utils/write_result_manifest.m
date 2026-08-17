function manifestPath = write_result_manifest(manifestIn, repoRoot)
%WRITE_RESULT_MANIFEST  Write data/paper_results/<run_id>/result_manifest.json.
%
%   manifestPath = write_result_manifest(manifestIn)
%   manifestPath = write_result_manifest(manifestIn, repoRoot)
%
%   Required fields on manifestIn:
%     run_id, result_level, data_asset_id, evaluator_version, clock_model
%   Optional (recommended):
%     script_name, pipeline_entry, authorization_status, grid_id, time_grid_id,
%     mask_id, parser_version, bds_parser_version, metrics, notes,
%     official, publication_grade, forbidden_inputs_used, legacy_inputs_used
%
%   Default-allowed result_level:
%     dry_run, smoke, pilot_diagnostic, design_only, geometry_only, engineering_prep
%   engineering requires PAPER_ALLOW_ENGINEERING=1
%   paper_candidate / official / official_publication_grade are hard-rejected.

if nargin < 2 || isempty(repoRoot)
    repoRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
end

m = local_validateAndNormalize(manifestIn, repoRoot);
runRoot = fullfile(repoRoot, 'data', 'paper_results', char(m.run_id));
if ~isfolder(runRoot)
    mkdir(runRoot);
end
manifestPath = fullfile(runRoot, 'result_manifest.json');
fid = fopen(manifestPath, 'w');
if fid < 0
    error('TWRNFC:paper:ManifestWriteFail', 'Could not write %s.', manifestPath);
end
c = onCleanup(@() fclose(fid));
fprintf(fid, '%s', jsonencode(m));
end

function m = local_validateAndNormalize(manifestIn, repoRoot)
if ~isstruct(manifestIn) || ~isscalar(manifestIn)
    error('TWRNFC:paper:InvalidManifest', 'manifestIn must be a scalar struct.');
end

req = {'run_id', 'result_level', 'data_asset_id', 'evaluator_version', 'clock_model'};
for k = 1:numel(req)
    if ~isfield(manifestIn, req{k})
        error('TWRNFC:paper:ManifestMissingField', 'Missing field: %s', req{k});
    end
end

level = lower(string(manifestIn.result_level));
forbiddenLevels = ["official", "official_publication_grade", "paper_candidate", "publication_grade"];
if ismember(level, forbiddenLevels)
    error('TWRNFC:paper:ForbiddenResultLevel', ...
        'result_level "%s" is forbidden in this repository.', level);
end

defaultAllowed = ["dry_run", "smoke", "pilot_diagnostic", "design_only", "geometry_only", "engineering_prep"];
engineeringAllowed = "engineering";
allKnown = [defaultAllowed, engineeringAllowed];
if ~ismember(level, allKnown)
    error('TWRNFC:paper:InvalidResultLevel', ...
        'result_level must be one of: %s', strjoin(allKnown, ', '));
end

if level == engineeringAllowed && ~local_env_flag('PAPER_ALLOW_ENGINEERING')
    error('TWRNFC:paper:EngineeringNotAuthorized', ...
        'result_level engineering requires PAPER_ALLOW_ENGINEERING=1.');
end

assetId = lower(string(manifestIn.data_asset_id));
designLike = ismember(level, ["design_only", "geometry_only", "engineering_prep", "dry_run", "smoke", "pilot_diagnostic"]);
if designLike && local_looks_like_multiday_engineering_asset(assetId) && ...
        ismember(level, ["design_only", "geometry_only"])
    error('TWRNFC:paper:AssetLevelMismatch', ...
        'result_level "%s" cannot use multiday/engineering-style data_asset_id "%s".', level, assetId);
end

blockedLevels = [engineeringAllowed, "paper_candidate", "official"];
if ismember(level, blockedLevels) && local_isSingleDayAssetId(assetId)
    error('TWRNFC:paper:SingleDayAssetCeiling', ...
        'result_level "%s" forbidden for single-day asset id "%s".', level, assetId);
end

m = manifestIn;
m.run_id = char(string(manifestIn.run_id));
m.result_level = char(level);
m.data_asset_id = char(string(manifestIn.data_asset_id));
m.evaluator_version = char(string(manifestIn.evaluator_version));

if ~isstruct(m.clock_model)
    error('TWRNFC:paper:InvalidClockModel', 'clock_model must be a struct.');
end

m.official = false;
if isfield(manifestIn, 'official') && logical(manifestIn.official)
    error('TWRNFC:paper:OfficialForbidden', 'official=true is forbidden.');
end
m.publication_grade = false;
if isfield(manifestIn, 'publication_grade') && logical(manifestIn.publication_grade)
    error('TWRNFC:paper:PublicationGradeForbidden', 'publication_grade=true is forbidden.');
end
if isfield(manifestIn, 'official_publication_grade') && logical(manifestIn.official_publication_grade)
    error('TWRNFC:paper:PublicationGradeForbidden', 'official_publication_grade=true is forbidden.');
end

if ~isfield(m, 'script_name')
    if isfield(m, 'pipeline_entry')
        m.script_name = m.pipeline_entry;
    else
        m.script_name = 'scripts_paper/unknown.m';
    end
end
if ~isfield(m, 'pipeline_entry')
    m.pipeline_entry = char(string(m.script_name));
end
if ~isfield(m, 'forbidden_inputs_used')
    m.forbidden_inputs_used = {};
end
if ~isfield(m, 'legacy_inputs_used')
    m.legacy_inputs_used = {};
end
if ~isfield(m, 'authorization_status')
    m.authorization_status = 'Round07B_limited_scope_not_official';
end
if ~isfield(m, 'created_at')
    m.created_at = char(datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyy-MM-dd''T''HH:mm:ss''Z'''));
end
if ~isfield(m, 'created_utc')
    m.created_utc = m.created_at;
end
if ~isfield(m, 'metrics')
    m.metrics = struct();
end
if ~isfield(m, 'constellation_type')
    m.constellation_type = 'smoke_bds_only';
end
if ~isfield(m, 'notes')
    m.notes = '';
end
if ~isfield(m, 'grid_id')
    m.grid_id = 'unspecified';
end
if ~isfield(m, 'time_grid_id')
    m.time_grid_id = 'unspecified';
end
if ~isfield(m, 'mask_id')
    m.mask_id = 'unspecified';
end
if ~isfield(m, 'parser_version')
    if isfield(m, 'bds_parser_version')
        m.parser_version = m.bds_parser_version;
    else
        m.parser_version = 'unspecified';
    end
end
if ~isfield(m, 'bds_parser_version')
    m.bds_parser_version = m.parser_version;
end
m.git_commit = local_git_commit(repoRoot);
m.git_status_summary = local_git_status_summary(repoRoot);
end

function tf = local_env_flag(name)
tf = ismember(lower(strtrim(getenv(name))), {'1', 'true', 'yes', 'on'});
end

function tf = local_isSingleDayAssetId(assetId)
tf = contains(assetId, "01d_single_day") || contains(assetId, "single_day") || ...
    contains(assetId, "_01d") || endsWith(assetId, "01d");
end

function tf = local_looks_like_multiday_engineering_asset(assetId)
tf = contains(assetId, "multiday") || contains(assetId, "07d") || contains(assetId, "14d") || ...
    contains(assetId, "_02d") || contains(assetId, "engineering");
end

function sha = local_git_commit(repoRoot)
sha = strtrim(getenv('GIT_COMMIT'));
if strlength(sha) > 0
    return
end
[st, out] = system(sprintf('git -C "%s" rev-parse --short HEAD', repoRoot));
if st == 0
    sha = strtrim(out);
else
    sha = 'unknown';
end
end

function s = local_git_status_summary(repoRoot)
[st, out] = system(sprintf('git -C "%s" status --short', repoRoot));
if st == 0
    lines = splitlines(string(out));
    lines = lines(strlength(strtrim(lines)) > 0);
    if numel(lines) > 8
        s = strjoin(lines(1:8), '; ') + sprintf('; ... +%d more', numel(lines) - 8);
    else
        s = strjoin(lines, '; ');
    end
    if strlength(s) == 0
        s = "clean";
    end
else
    s = "unknown";
end
s = char(s);
end
