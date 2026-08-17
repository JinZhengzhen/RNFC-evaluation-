function save_results(results, filepath, opts)
%SAVE_RESULTS  Persist .mat (+ optional .csv) with reproducibility meta.
%
%   filepath — output prefix without extension (under project root if relative).
%   opts.format — 'all'|'mat'|'csv' (default all: .mat + .csv + _meta.json)
%   opts.config_path — optional string recorded in meta.

arguments
    results (1, 1) struct
    filepath {mustBeTextScalar}
    opts (1, 1) struct = struct()
end

filepath = string(filepath);
if ~isfield(opts, 'format') || isempty(opts.format)
    opts.format = "all";
end
fmt = lower(string(opts.format));

root = project_root();
ch = char(filepath);
isWinDrive = numel(ch) >= 2 && ch(2) == ':';
base = filepath;
if ~isWinDrive && ~startsWith(filepath, "/") && ~startsWith(filepath, "\")
    base = fullfile(root, char(filepath));
else
    base = char(filepath);
end
d = fileparts(char(base));
if ~isempty(d) && ~isfolder(d)
    mkdir(d);
end

meta = struct();
meta.timestamp_utc = datetime('now', 'TimeZone', 'UTC');
meta.matlab_version = version;
try
    [st, h] = system(sprintf('git -C "%s" rev-parse HEAD', root));
    if st == 0
        meta.git_hash = strtrim(h);
    else
        meta.git_hash = 'unknown';
    end
catch
    meta.git_hash = 'unknown';
end
if isfield(opts, 'config_path') && ~isempty(opts.config_path)
    meta.config_path = char(string(opts.config_path));
else
    meta.config_path = '';
end

bundle = struct('results', results, 'meta', meta);

if fmt == "all" || fmt == "mat"
    save(strcat(base, '.mat'), 'bundle', '-v7.3');
    mjs = struct( ...
        'git_hash', meta.git_hash, ...
        'config_path', meta.config_path, ...
        'timestamp', char(meta.timestamp_utc, 'yyyy-MM-dd''T''HH:mm:ss''Z'''), ...
        'matlab_version', meta.matlab_version);
    mf = strcat(string(base), '_meta.json');
    write_meta_json(mjs, mf);
end
if fmt == "all" || fmt == "csv"
    save_results_csv(results, strcat(base, '.csv'));
end

end

function write_meta_json(s, path)
fid = fopen(char(path), 'w');
if fid < 0
    error('TWRNFC:io:WriteFailed', 'Could not write %s.', path);
end
try
    fprintf(fid, '%s', jsonencode(s));
catch ME
    fclose(fid);
    throw(ME);
end
fclose(fid);
end
