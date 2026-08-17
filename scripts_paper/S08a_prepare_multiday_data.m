function S08a_prepare_multiday_data()
%S08a_prepare_multiday_data  Multi-day BRDM readiness scan (engineering_prep; not full campaign).
%
%   Scans data/gnss_almanac for BRDM files; writes readiness report under data/paper_results/.
%   Does NOT download data. Does NOT run DOP campaign without PAPER_ALLOW_ENGINEERING=1.

root = fileparts(fileparts(mfilename('fullpath')));
cd(root);
if isempty(getenv('S08A_PRESERVE_MATLAB_PATH'))
    restoredefaultpath;
end
setup_paths();
addpath(fullfile(root, 'scripts_paper', 'paper_utils'));

fprintf('=== S08a: Multi-Day Data Readiness ===\n');

runId = string(strtrim(getenv('PAPER_RUN_ID')));
if strlength(runId) == 0
    ts = datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyyMMdd''T''HHmmss''Z');
    runId = replace(string(ts), ":", "") + "_s08a_data_readiness";
end

scanDir = fullfile(root, 'data', 'gnss_almanac');
files = dir(fullfile(scanDir, 'BRDM*.rnx'));
if isempty(files)
    files = dir(fullfile(scanDir, 'BRDM*.RNX'));
end

rows = {};
for k = 1:numel(files)
    fp = fullfile(files(k).folder, files(k).name);
    info = local_scan_brdm_file(fp);
    rows{end + 1, 1} = info; %#ok<AGROW>
end

if isempty(rows)
    T = table();
else
    T = struct2table([rows{:}]', 'AsArray', true);
end

nDays = height(T);
doys = [];
if nDays > 0 && ismember('doy', T.Properties.VariableNames)
    doys = sort(unique(T.doy));
end
nContiguous = local_longest_contiguous_span(doys);

resultLevel = "engineering_prep";
if nDays < 7
    assetNote = sprintf('%d-day readiness asset; NOT 7-14 day engineering campaign data (need >=7 contiguous days).', nDays);
elseif nContiguous < 7
    assetNote = sprintf('%d files but contiguous span=%d days; still below 7-day engineering threshold.', nDays, nContiguous);
else
    assetNote = sprintf('%d-day contiguous span=%d scanned; engineering still requires PAPER_ALLOW_ENGINEERING=1.', nDays, nContiguous);
end

runRoot = fullfile(root, 'data', 'paper_results', char(runId));
if ~isfolder(runRoot)
    mkdir(runRoot);
end

reportPath = fullfile(runRoot, 'data_asset_readiness_report.md');
manifestCandPath = fullfile(runRoot, 'data_asset_manifest_candidate.json');

local_write_readiness_report(reportPath, T, nDays, nContiguous, assetNote);
local_write_json(manifestCandPath, struct( ...
    'data_asset_id', sprintf('gnss_brdm_readiness_%dd_scanned', nDays), ...
    'n_files', nDays, ...
    'doys', doys, ...
    'longest_contiguous_days', nContiguous, ...
    'result_level', char(resultLevel), ...
  'note', assetNote));

if nDays > 0
    writetable(T, fullfile(runRoot, 'brdm_inventory.csv'));
end

manifest = struct( ...
    'run_id', char(runId), ...
    'script_name', 'scripts_paper/S08a_prepare_multiday_data.m', ...
    'pipeline_entry', 'scripts_paper/S08a_prepare_multiday_data.m', ...
    'result_level', char(resultLevel), ...
    'authorization_status', 'S08_readiness_only_not_engineering_campaign', ...
    'data_asset_id', sprintf('gnss_brdm_readiness_%dd', nDays), ...
    'evaluator_version', char(navperf.dop_evaluator_version()), ...
    'clock_model', struct('clock_model_id', 'per_system_clock_bias', 'clock_per_system', true), ...
    'grid_id', 'n/a', ...
    'time_grid_id', 'n/a', ...
    'mask_id', 'n/a', ...
    'official', false, ...
    'publication_grade', false, ...
    'forbidden_inputs_used', {{}}, ...
    'legacy_inputs_used', {{}}, ...
    'metrics', struct('n_brdm_files', nDays, 'longest_contiguous_days', nContiguous));

write_result_manifest(manifest, root);
fprintf('S08a readiness complete: %s (%d files, contiguous span=%d days)\n', char(runId), nDays, nContiguous);
end

function info = local_scan_brdm_file(fp)
info = struct();
info.filename = string(filesafe_name(fp));
info.filepath = string(fp);
d = dir(fp);
info.file_size_bytes = d.bytes;
info.sha256 = local_file_sha256(fp);
txt = fileread(fp);
if numel(txt) > 50000
    head = txt(1:50000);
else
    head = txt;
end
info.rinex_version = local_parse_rinex_version(head);
tok = regexp(char(info.filename), 'S_(\d{4})(\d{3})', 'tokens', 'once');
if ~isempty(tok)
    info.year = str2double(tok{1});
    info.doy = str2double(tok{2});
else
    info.year = NaN;
    info.doy = NaN;
end
info.bds_ephemeris_count = numel(regexp(head, '>\s*C\d{2}\s', 'once'));
info.systems_present = local_systems_present(head);
end

function name = filesafe_name(fp)
[~, name, ext] = fileparts(fp);
name = string(name) + string(ext);
end

function v = local_parse_rinex_version(head)
tok = regexp(head, 'RINEX VERSION / TYPE', 'once', 'tokens');
if isempty(tok)
    v = "unknown";
else
    line = regexp(head, '^\s*([0-9.]+).*RINEX VERSION / TYPE', 'once', 'tokens');
    if isempty(line)
        v = "unknown";
    else
        v = string(line{1});
    end
end
end

function s = local_systems_present(head)
s = "";
if contains(head, 'GPS') || contains(head, '>G')
    s = s + "GPS;";
end
if contains(head, 'BDS') || contains(head, '>C')
    s = s + "BDS;";
end
if contains(head, 'GAL') || contains(head, '>E')
    s = s + "GAL;";
end
if contains(head, 'GLO') || contains(head, '>R')
    s = s + "GLO;";
end
if strlength(s) == 0
    s = "unknown";
end
end

function h = local_file_sha256(fp)
try
    h = string(DataHash(fp, 'SHA-256'));
catch
    h = "unavailable";
end
end

function n = local_longest_contiguous_span(doys)
if isempty(doys)
    n = 0;
    return
end
doys = sort(doys(:));
best = 1;
cur = 1;
for k = 2:numel(doys)
    if doys(k) == doys(k - 1) + 1
        cur = cur + 1;
    else
        best = max(best, cur);
        cur = 1;
    end
end
n = max(best, cur);
end

function local_write_readiness_report(path, T, nDays, nContig, note)
lines = { ...
    '# Data asset readiness report (S08a)', ...
    '', ...
    sprintf('- Files scanned: %d', nDays), ...
    sprintf('- Longest contiguous DOY span: %d', nContig), ...
    sprintf('- Note: %s', note), ...
    '', ...
    '## Policy', ...
    '- Fewer than 7 days → engineering_prep / pilot_readiness only.', ...
    '- 2-day assets are readiness assets, not engineering campaign data.', ...
    '- official publication-grade result count = 0.'};

fid = fopen(path, 'w');
if fid < 0
    error('TWRNFC:paper:S08AWriteFail', 'Could not write %s', path);
end
c = onCleanup(@() fclose(fid));
for k = 1:numel(lines)
    fprintf(fid, '%s\n', lines{k});
end
if ~isempty(T)
    fprintf(fid, '\n## Inventory\n\n');
    fprintf(fid, 'See `brdm_inventory.csv` in this run directory for the full table.\n');
end
end

function local_write_json(path, s)
fid = fopen(path, 'w');
if fid < 0
    error('TWRNFC:paper:S08AWriteFail', 'Could not write %s', path);
end
c = onCleanup(@() fclose(fid));
fprintf(fid, '%s', jsonencode(s));
end
