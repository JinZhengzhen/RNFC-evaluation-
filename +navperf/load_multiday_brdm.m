function [almRaw, file_info] = load_multiday_brdm(file_input, system_filter)
%LOAD_MULTIDAY_BRDM  Load and merge multi-day BRDM/RINEX navigation files.
%
%   [almRaw, file_info] = load_multiday_brdm(file_list)
%   [almRaw, file_info] = load_multiday_brdm(cfg)
%
%   file_list — cellstr of full paths (must all exist).
%   cfg — struct with fields:
%           .directory (required with .doys or .year+.doys)
%           .year, .doys — build BRDM00DLR_S_<year><doy>0000_01D_MN.rnx names
%           .file_pattern — optional sprintf pattern
%
%   system_filter — "BDS", "GPS", or "" (all systems in file).
%
%   almRaw — merged struct array (all TOE records retained, sorted PRN+toe).
%   file_info — per-file metadata (path, counts, date range, sha256).

arguments
    file_input
    system_filter (1,1) string = ""
end

files = local_resolve_file_list(file_input);
if isempty(files)
    error('TWRNFC:navperf:InvalidInput', 'No BRDM files resolved from input.');
end

sys = upper(strtrim(system_filter));
if strlength(sys) == 0
    sysLoad = "BDS";
else
    sysLoad = sys;
end
if sysLoad ~= "BDS" && sysLoad ~= "GPS"
    error('TWRNFC:navperf:InvalidInput', ...
        'system_filter must be BDS, GPS, or empty (got %s).', system_filter);
end

almRaw = repmat(local_blank_alm_entry(), 0, 1);
file_info = repmat(local_blank_file_info(), numel(files), 1);

for f = 1:numel(files)
    fpath = char(files{f});
    if ~isfile(fpath)
        error('TWRNFC:navperf:FileNotFound', ...
            'Missing BRDM file (day %d/%d): %s', f, numel(files), fpath);
    end

    chunk = navperf.load_gnss_almanac(string(fpath), sysLoad);
    if isempty(chunk)
        error('TWRNFC:navperf:ParseError', 'No %s records in %s.', sysLoad, fpath);
    end

    chunk = local_annotate_records(chunk, fpath);
    if sys == "BDS"
        bdsN = sum(strcmp(string({chunk.sys}), "BDS"));
        if bdsN < 1
            error('TWRNFC:navperf:NoBdsRecords', 'File has no BDS records: %s', fpath);
        end
    end

    almRaw = [almRaw; chunk(:)]; %#ok<AGROW>
    file_info(f) = local_build_file_info(fpath, chunk);
end

if isempty(almRaw)
    error('TWRNFC:navperf:EmptyMerge', 'Merged almanac is empty.');
end

almRaw = local_sort_alm_raw(almRaw);
local_validate_file_continuity(file_info);

if sys == "BDS"
    for f = 1:numel(file_info)
        if file_info(f).n_bds_records < 1
            error('TWRNFC:navperf:NoBdsRecords', 'No BDS in %s', file_info(f).path);
        end
    end
end

end

%% --- Resolve inputs ---

function files = local_resolve_file_list(file_input)

if iscell(file_input)
    files = cellfun(@string, file_input, 'UniformOutput', false);
    files = string(files(:));
elseif isstring(file_input) && isscalar(file_input)
    files = string(file_input);
elseif isstruct(file_input)
    files = local_files_from_cfg(file_input);
else
    error('TWRNFC:navperf:InvalidInput', ...
        'file_input must be cell array of paths or config struct.');
end

files = files(:);
for k = 1:numel(files)
    if strlength(files(k)) == 0
        error('TWRNFC:navperf:InvalidInput', 'Empty path at index %d.', k);
    end
    if ~isfile(files(k))
        error('TWRNFC:navperf:FileNotFound', 'BRDM file not found: %s', files(k));
    end
end
end

function files = local_files_from_cfg(cfg)

if ~isfield(cfg, 'directory') || strlength(string(cfg.directory)) == 0
    error('TWRNFC:navperf:InvalidInput', 'cfg.directory is required.');
end
dirPath = string(cfg.directory);
if ~isfolder(dirPath)
    error('TWRNFC:navperf:FileNotFound', 'directory not found: %s', dirPath);
end

if isfield(cfg, 'file_pattern') && strlength(string(cfg.file_pattern)) > 0
    pat = string(cfg.file_pattern);
elseif isfield(cfg, 'year') && isfield(cfg, 'doys')
    yr = cfg.year;
    doys = cfg.doys(:);
    files = strings(numel(doys), 1);
    for k = 1:numel(doys)
        files(k) = fullfile(dirPath, sprintf('BRDM00DLR_S_%04d%03d0000_01D_MN.rnx', yr, doys(k)));
    end
    return
else
    error('TWRNFC:navperf:InvalidInput', 'cfg must include .doys+.year or .file_pattern.');
end

listing = dir(fullfile(dirPath, pat));
if isempty(listing)
    error('TWRNFC:navperf:FileNotFound', 'No files match %s under %s', pat, dirPath);
end
[~, ix] = sort({listing.name});
files = fullfile(dirPath, {listing(ix).name});
files = string(files(:));
end

%% --- Record annotation / sort ---

function chunk = local_annotate_records(chunk, fpath)

for k = 1:numel(chunk)
    if ~isfield(chunk(k), 'toe_utc') || isempty(chunk(k).toe_utc) || ismissing(chunk(k).toe_utc)
        chunk(k).toe_utc = chunk(k).epoch_utc;
    end
    if isempty(chunk(k).toe_utc.TimeZone)
        chunk(k).toe_utc.TimeZone = 'UTC';
    end
    if isempty(chunk(k).epoch_utc.TimeZone)
        chunk(k).epoch_utc.TimeZone = 'UTC';
    end
    chunk(k).source_file = char(fpath);
    chunk(k).system = char(chunk(k).sys);
end
end

function almRaw = local_sort_alm_raw(almRaw)

prn = [almRaw.prn];
toe = posixtime([almRaw.toe_utc]);
prn = prn(:);
toe = toe(:);
[~, ix] = sortrows([prn, toe], [1, 2]);
almRaw = almRaw(ix);
end

function local_validate_file_continuity(file_info)

if numel(file_info) < 2
    return
end

for k = 2:numel(file_info)
    gap_h = hours(file_info(k).date_start - file_info(k - 1).date_end);
    sameHash = isfield(file_info, 'sha256') && strcmp(file_info(k).sha256, file_info(k - 1).sha256);
    if gap_h < 0
        if sameHash
            continue
        end
        error('TWRNFC:navperf:NonMonotonicFiles', ...
            'File date ranges overlap or are out of order: %s then %s', ...
            file_info(k - 1).path, file_info(k).path);
    end
    if gap_h > 1 && gap_h < 23
        error('TWRNFC:navperf:FileGap', ...
            'Gap %.2f h between %s and %s (expected abutting or ~24 h daily step).', ...
            gap_h, file_info(k - 1).path, file_info(k).path);
    end
    if gap_h > 25 && abs(gap_h - 24) > 1
        error('TWRNFC:navperf:FileGap', ...
            'Gap %.2f h between daily files (expected ~24 h ±1 h): %s then %s', ...
            gap_h, file_info(k - 1).path, file_info(k).path);
    end
    if gap_h >= 0 && gap_h <= 1
        continue
    end
    if abs(gap_h - 24) <= 1
        continue
    end
    if gap_h > 1
        error('TWRNFC:navperf:FileGap', ...
            'Gap %.2f h between %s and %s is not a valid daily continuity.', ...
            gap_h, file_info(k - 1).path, file_info(k).path);
    end
end
end

function info = local_build_file_info(fpath, chunk)

epochs = [chunk.epoch_utc];
toes = [chunk.toe_utc];
finE = isfinite(epochs);
finT = isfinite(toes);
if any(finE)
    d0 = min(epochs(finE));
    d1 = max(epochs(finE));
elseif any(finT)
    d0 = min(toes(finT));
    d1 = max(toes(finT));
else
    d0 = NaT('TimeZone', 'UTC');
    d1 = NaT('TimeZone', 'UTC');
end

sysS = string({chunk.sys});
info = struct();
info.path = char(fpath);
[~, fn, ext] = fileparts(fpath);
info.filename = [fn ext];
info.n_records = numel(chunk);
info.n_bds_records = sum(sysS == "BDS");
info.n_unique_prn = numel(unique([chunk.prn]));
info.date_start = d0;
info.date_end = d1;
info.sha256 = local_file_sha256(fpath);
info.size_bytes = dir(fpath).bytes;
end

function h = local_file_sha256(fpath)

fid = fopen(fpath, 'rb');
if fid < 0
    error('TWRNFC:navperf:FileReadFail', 'Cannot read %s', fpath);
end
c = onCleanup(@() fclose(fid));
raw = fread(fid, inf, 'uint8=>uint8');
md = java.security.MessageDigest.getInstance('SHA-256');
digest = md.digest(raw);
h = lower(reshape(dec2hex(digest, 2).', 1, []));
end

function s = local_blank_alm_entry()

s = struct( ...
    'sys', "", ...
    'system', "", ...
    'prn', NaN, ...
    'health', "", ...
    'e', NaN, ...
    'i', NaN, ...
    'OmegaDot', NaN, ...
    'sqrtA', NaN, ...
    'Omega0', NaN, ...
    'omega', NaN, ...
    'M0', NaN, ...
    'toa', NaN, ...
    'gps_week', NaN, ...
    'epoch_utc', NaT('TimeZone', 'UTC'), ...
    'toe_utc', NaT('TimeZone', 'UTC'), ...
    'Delta_n', NaN, ...
    'i_dot', 0, ...
    'Cuc', 0, ...
    'Cus', 0, ...
    'Crc', 0, ...
    'Crs', 0, ...
    'Cic', 0, ...
    'Cis', 0, ...
    'af0', NaN, ...
    'af1', NaN, ...
    'af2', NaN, ...
    'toc', NaN, ...
    'orbit_type', "", ...
    'source_file', '');
end

function s = local_blank_file_info()

s = struct('path', '', 'filename', '', 'n_records', 0, 'n_bds_records', 0, ...
    'n_unique_prn', 0, 'date_start', NaT('TimeZone', 'UTC'), ...
    'date_end', NaT('TimeZone', 'UTC'), 'sha256', '', 'size_bytes', 0);
end
