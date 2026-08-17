function exp = create_experiment(tag, opts)
%CREATE_EXPERIMENT  Create a non-overwriting experiment archive.
%
%   exp = io.create_experiment(tag, opts) creates
%   data/results/experiments/<experiment_id>/ with manifest.json,
%   config_snapshot.yaml, figure_manifest.csv, latest.txt, and index.csv.

arguments
    tag (1,1) string
    opts (1,1) struct = struct()
end

root = project_root();
opts = local_defaults(opts);

experimentId = string(opts.experiment_id);
if strlength(strtrim(experimentId)) == 0
    experimentId = local_make_experiment_id(tag, opts);
else
    experimentId = local_slug(experimentId);
end

expRoot = string(resolve_write_path(string(opts.root_dir)));
expDir = fullfile(expRoot, experimentId);
if isfolder(expDir) && ~logical(opts.overwrite)
    error('TWRNFC:io:ExperimentExists', ...
        'Experiment already exists: %s. Choose a new experiment_id or set overwrite=true.', expDir);
end
if ~isfolder(expDir)
    mkdir(expDir);
end

subdirs = ["s01","s02","s03a","s03b","s04","s05","s06", ...
    "paper_figures","debug_figures","source_data","logs"];
for k = 1:numel(subdirs)
    p = fullfile(expDir, subdirs(k));
    if ~isfolder(p)
        mkdir(p);
    end
end

createdUtc = datetime('now', 'TimeZone', 'UTC');
manifest = struct( ...
    'experiment_id', char(experimentId), ...
    'tag', char(tag), ...
    'mode', char(string(opts.mode)), ...
    'region', char(string(opts.region)), ...
    'duration_days', double(opts.duration_days), ...
    'created_utc', char(createdUtc, 'yyyy-MM-dd''T''HH:mm:ss''Z'''), ...
    'project_root', char(root), ...
    'config_path', char(string(opts.config_path)), ...
    'notes', char(string(opts.notes)), ...
    'matlab_version', version);
manifest.git_hash = local_git_hash(root);

manifestPath = fullfile(expDir, 'manifest.json');
local_write_json(manifestPath, manifest);

cfgSnapshot = fullfile(expDir, 'config_snapshot.yaml');
if strlength(strtrim(string(opts.config_path))) > 0
    cfgPath = string(resolve_write_path(string(opts.config_path)));
    if ~isfile(cfgPath)
        error('TWRNFC:io:FileNotFound', 'Config snapshot source not found: %s.', cfgPath);
    end
    copyfile(cfgPath, cfgSnapshot);
else
    fid = fopen(cfgSnapshot, 'w');
    if fid < 0
        error('TWRNFC:io:WriteFailed', 'Could not write %s.', cfgSnapshot);
    end
    fprintf(fid, '# No config_path supplied for this experiment.\n');
    fclose(fid);
end

figManifestPath = fullfile(expDir, 'figure_manifest.csv');
if ~isfile(figManifestPath) || logical(opts.overwrite)
    T = table(strings(0,1), strings(0,1), strings(0,1), strings(0,1), ...
        strings(0,1), strings(0,1), strings(0,1), ...
        'VariableNames', {'figure_id','source_experiment','source_data', ...
        'output_pdf','output_png','caption_note','generated_utc'});
    writetable(T, figManifestPath);
end

latestPath = fullfile(expRoot, '..', 'latest.txt');
local_write_text(latestPath, char(experimentId));
local_update_index(fullfile(expRoot, '..', 'index.csv'), manifest, expDir);

exp = struct( ...
    'id', experimentId, ...
    'root', string(expDir), ...
    'manifest_path', string(manifestPath), ...
    'figure_manifest_path', string(figManifestPath), ...
    'config_snapshot_path', string(cfgSnapshot), ...
    'created_utc', createdUtc, ...
    'subdirs', subdirs);

end

function opts = local_defaults(opts)
if ~isfield(opts, 'root_dir') || isempty(opts.root_dir)
    opts.root_dir = "data/results/experiments";
end
if ~isfield(opts, 'experiment_id') || isempty(opts.experiment_id)
    opts.experiment_id = "";
end
if ~isfield(opts, 'mode') || isempty(opts.mode)
    opts.mode = "debug";
end
if ~isfield(opts, 'region') || isempty(opts.region)
    opts.region = "GBA";
end
if ~isfield(opts, 'duration_days') || isempty(opts.duration_days)
    opts.duration_days = NaN;
end
if ~isfield(opts, 'config_path') || isempty(opts.config_path)
    opts.config_path = "";
end
if ~isfield(opts, 'notes') || isempty(opts.notes)
    opts.notes = "";
end
if ~isfield(opts, 'overwrite') || isempty(opts.overwrite)
    opts.overwrite = false;
end
end

function id = local_make_experiment_id(tag, opts)
t = datetime('now', 'TimeZone', 'UTC');
stamp = string(char(t, 'yyyyMMdd_HHmmss'));
dur = "durationNA";
if isfinite(double(opts.duration_days))
    dur = sprintf('%gd', double(opts.duration_days));
end
raw = stamp + "_" + string(opts.mode) + "_" + string(opts.region) + "_" + dur + "_" + tag;
id = local_slug(raw);
end

function s = local_slug(s)
s = lower(strtrim(string(s)));
s = regexprep(s, '[^a-z0-9]+', '_');
s = regexprep(s, '^_+|_+$', '');
if strlength(s) == 0
    s = "experiment";
end
end

function h = local_git_hash(root)
try
    [st, out] = system(sprintf('git -C "%s" rev-parse HEAD', root));
    if st == 0
        h = strtrim(out);
    else
        h = 'unknown';
    end
catch
    h = 'unknown';
end
end

function local_write_json(path, s)
fid = fopen(path, 'w');
if fid < 0
    error('TWRNFC:io:WriteFailed', 'Could not write %s.', path);
end
cleanup = onCleanup(@() fclose(fid));
fprintf(fid, '%s', jsonencode(s, 'PrettyPrint', true));
clear cleanup
end

function local_write_text(path, text)
d = fileparts(path);
if ~isempty(d) && ~isfolder(d)
    mkdir(d);
end
fid = fopen(path, 'w');
if fid < 0
    error('TWRNFC:io:WriteFailed', 'Could not write %s.', path);
end
cleanup = onCleanup(@() fclose(fid));
fprintf(fid, '%s\n', text);
clear cleanup
end

function local_update_index(indexPath, manifest, expDir)
expected = {'experiment_id','mode','region','duration_days','tag', ...
    'path','created_utc','config_path','notes'};
relExpDir = local_relative_to_project(expDir);
newRow = table( ...
    string(manifest.experiment_id), string(manifest.mode), string(manifest.region), ...
    double(manifest.duration_days), string(manifest.tag), string(relExpDir), ...
    string(manifest.created_utc), string(manifest.config_path), string(manifest.notes), ...
    'VariableNames', expected);
if isfile(indexPath)
    try
        T = readtable(indexPath, 'TextType', 'string');
        if all(ismember(expected, T.Properties.VariableNames))
            T = T(:, expected);
        else
            T = newRow([],:);
        end
    catch
        T = newRow([],:);
    end
    T = [T; newRow]; %#ok<AGROW>
else
    d = fileparts(indexPath);
    if ~isempty(d) && ~isfolder(d)
        mkdir(d);
    end
    T = newRow;
end
writetable(T, indexPath);
end

function rel = local_relative_to_project(path)
root = string(project_root());
p = string(path);
pc = char(p);
rc = char(root);
if startsWith(lower(pc), lower(rc))
    rel = extractAfter(p, strlength(root));
    rel = regexprep(rel, '^[\\/]+', '');
else
    rel = p;
end
end
