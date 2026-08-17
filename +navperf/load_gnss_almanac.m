function alm = load_gnss_almanac(file, sys)
%LOAD_GNSS_ALMANAC  Parse YUMA-style text almanac (GPS / BDS) [Navcen format].
%
%   OUTPUT alm  N×1 struct array with:
%     .prn .health .e .i .OmegaDot .sqrtA .Omega0 .omega .M0 .toa
%     .gps_week  (double)   .epoch_utc (datetime UTC)  for propagation.

arguments
    file (1,1) string
    sys (1,1) string
end

sysu = upper(strtrim(sys));
if sysu ~= "GPS" && sysu ~= "BDS"
    error('TWRNFC:navperf:InvalidInput', 'sys must be ''GPS'' or ''BDS'' (got %s).', sys);
end

root = project_root_navperf();
fpath = resolve_almanac_path(root, file);

txt = fileread(fpath);
if isempty(strtrim(txt))
    alm = empty_alm_row();
    return
end

[~, name, ext] = fileparts(fpath);
head = upper(string(txt(1:min(end, 512))));
isRinex = contains(head, "RINEX VERSION") || any(strcmpi(ext, {'.rnx', '.nav'})) || ...
    startsWith(upper(string(name)), "BRDM");
if isRinex
    alm = parse_rinex_nav(txt, sysu);
    return
end

blocks = split_yuma_blocks(txt);
nB = numel(blocks);

alm = repmat(blank_alm_entry(), nB, 1);
kOut = 0;

% LOOP-JUSTIFIED: number of YUMA blocks is O(10²), not grid-sized.
for b = 1:nB
    blk = blocks{b};
    [week, prnH, kv] = parse_yuma_block(blk);
    if isempty(kv)
        continue
    end
    row = blank_alm_entry();
    row.sys = sysu;
    row.prn = prnH;
    row.gps_week = week;

    row.e = getd(kv, {'eccentricity'});
    row.i = getd(kv, {'orbital inclination', 'inclination angle'});
    row.OmegaDot = getd(kv, {'rate of right ascension'});
    row.sqrtA = getd(kv, {'sqrt of semi-major axis', 'sqrt of semi major axis'});
    if isnan(row.sqrtA)
        sma = getd(kv, {'semi-major axis', 'semi major axis'});
        if ~isnan(sma) && sma > 0
            row.sqrtA = sqrt(sma);
        end
    end
    row.Omega0 = getd(kv, { ...
        'right of asc at ref time', ...
        'right ascension at time of week', ...
        'right ascension at reference time', ...
        'raan at reference'});
    row.omega = getd(kv, {'argument of perigee'});
    row.M0 = getd(kv, {'mean anomaly'});
    row.toa = getd(kv, {'time of applicability'});

    idv = getd(kv, {'id', 'sv id'});
    if ~isnan(idv)
        row.prn = idv;
    end

    h = getraw(kv, {'health'});
    if isempty(h)
        row.health = "";
    else
        row.health = string(strtrim(h));
    end

    if isnan(row.prn) || isnan(row.e) || isnan(row.i) || isnan(row.sqrtA) || ...
            isnan(row.Omega0) || isnan(row.omega) || isnan(row.M0) || isnan(row.toa)
        error('TWRNFC:navperf:ParseError', 'Incomplete YUMA block (PRN≈%.0f).', row.prn);
    end
    if isnan(row.OmegaDot)
        row.OmegaDot = 0;
    end

    row.epoch_utc = gps_week_seconds_to_utc(week, row.toa);
    kOut = kOut + 1;
    alm(kOut) = row;
end

if kOut == 0
    alm = empty_alm_row();
else
    alm = alm(1:kOut);
end

if sysu == "BDS" && ~isempty(alm)
    types = navperf.classify_bds_orbits(alm);
    for k = 1:numel(alm)
        alm(k).orbit_type = char(types(k));
    end
end

end

function root = project_root_navperf()
p = mfilename('fullpath'); % …/+navperf/load_gnss_almanac
d = fileparts(p); %+navperf
root = fileparts(d);
end

function fpath = resolve_almanac_path(root, file)
if isfile(char(file))
    fpath = char(file);
    return
end
fpath = char(fullfile(root, file));
if ~isfile(fpath)
    error('TWRNFC:navperf:FileNotFound', 'Almanac file not found: %s', file);
end
end

function blocks = split_yuma_blocks(txt)
lines = splitlines(string(txt));
lines = strtrim(lines);
lines = lines(strlength(lines) > 0);
blocks = {};
cur = strings(0, 1);
n = numel(lines);

for i = 1:n
    li = lines(i);
    if startsWith(li, "*") && contains(lower(li), "almanac")
        if ~isempty(cur)
            blocks{end + 1} = cur; %#ok<AGROW>
        end
        cur = li;
    elseif ~isempty(cur)
        cur(end + 1, 1) = li; %#ok<AGROW>
    end
end
if ~isempty(cur)
    blocks{end + 1} = cur;
end
end

function [week, prnH, kv] = parse_yuma_block(blk)
week = NaN;
prnH = NaN;
kv = struct('key', {}, 'val', {});

if isempty(blk)
    return
end

title = lower(char(blk(1)));
tw = regexp(title, 'week\s+(\d+)', 'tokens', 'once');
if ~isempty(tw)
    week = str2double(tw{1});
end
tp = regexp(title, 'prn-(\d+)', 'tokens', 'once');
if ~isempty(tp)
    prnH = str2double(tp{1});
end

for i = 2:numel(blk)
    s = char(blk(i));
    ix = strfind(s, ':');
    if isempty(ix)
        continue
    end
    key = lower(strtrim(s(1:ix(1) - 1)));
    val = strtrim(s(ix(1) + 1:end));
    if strlength(string(key)) < 1
        continue
    end
    kv(end + 1).key = key; %#ok<AGROW>
    kv(end).val = val;
end
end

function alm = parse_rinex_nav(txt, sysu)

lines = splitlines(string(txt));
eoh = find(contains(lines, "END OF HEADER"), 1, 'first');
if isempty(eoh)
    error('TWRNFC:navperf:ParseError', 'RINEX navigation file missing END OF HEADER.');
end

data = lines((eoh + 1):end);
data = data(strlength(strtrim(data)) > 0);
rows = repmat(blank_alm_entry(), numel(data), 1);
kOut = 0;
i = 1;
while i <= numel(data)
    first = char(data(i));
    if numel(first) < 3
        i = i + 1;
        continue
    end
    satId = strtrim(first(1:3));
    if strlength(string(satId)) < 2 || isempty(regexp(satId, '^[A-Z]\d+', 'once'))
        i = i + 1;
        continue
    end
    satSys = upper(string(satId(1)));
    if satSys == "C"
        rowSys = "BDS";
    elseif satSys == "G"
        rowSys = "GPS";
    else
        i = i + 8;
        continue
    end
    if rowSys ~= sysu
        i = i + 8;
        continue
    end
    if i + 7 > numel(data)
        break
    end

    nums1 = parse_rinex_numbers(first);
    nums = cell(7, 1);
    for r = 1:7
        nums{r} = parse_rinex_numbers(char(data(i + r)));
    end
    if numel(nums1) < 7 || any(cellfun(@numel, nums(1:4)) < 4) || numel(nums{5}) < 3
        i = i + 8;
        continue
    end

    row = blank_alm_entry();
    row.sys = rowSys;
    row.prn = str2double(regexprep(satId, '^\D+', ''));
    row.health = "RINEX";
    row.af0 = local_rinex_field(nums1, 8);
    row.af1 = local_rinex_field(nums1, 9);
    row.af2 = local_rinex_field(nums1, 10);
    row.Crs = local_rinex_field(nums{1}, 2);
    row.Delta_n = local_rinex_field(nums{1}, 3);
    row.M0 = local_rinex_field(nums{1}, 4);
    row.Cuc = local_rinex_field(nums{2}, 1);
    row.e = local_rinex_field(nums{2}, 2);
    row.Cus = local_rinex_field(nums{2}, 3);
    row.sqrtA = local_rinex_field(nums{2}, 4);
    row.toa = local_rinex_field(nums{3}, 1);
    row.Cic = local_rinex_field(nums{3}, 2);
    row.Omega0 = local_rinex_field(nums{3}, 3);
    row.Cis = local_rinex_field(nums{3}, 4);
    row.i = local_rinex_field(nums{4}, 1);
    row.Crc = local_rinex_field(nums{4}, 2);
    row.omega = local_rinex_field(nums{4}, 3);
    row.OmegaDot = local_rinex_field(nums{4}, 4);
    row.i_dot = local_rinex_field(nums{5}, 1);
    row.gps_week = local_rinex_field(nums{5}, 3);

    yr = nums1(2);
    if yr < 100
        yr = yr + 2000;
    end
    row.toc = seconds(datetime(yr, nums1(3), nums1(4), nums1(5), nums1(6), nums1(7), ...
        'TimeZone', 'UTC') - datetime(2006, 1, 1, 'TimeZone', 'UTC'));
    if isfinite(row.gps_week) && isfinite(row.toa)
        if rowSys == "BDS"
            row.epoch_utc = bds_week_seconds_to_utc(row.gps_week, row.toa);
        else
            row.epoch_utc = gps_week_seconds_to_utc(row.gps_week, row.toa);
        end
    else
        row.epoch_utc = datetime(yr, nums1(3), nums1(4), nums1(5), nums1(6), nums1(7), 'TimeZone', 'UTC');
    end
    row.toe_utc = row.epoch_utc;

    if row.prn > 0 && all(isfinite([row.e, row.i, row.sqrtA, row.Omega0, ...
            row.omega, row.M0, row.toa]))
        kOut = kOut + 1;
        rows(kOut) = row;
    end
    i = i + 8;
end

if kOut == 0
    alm = empty_alm_row();
else
    alm = rows(1:kOut);
end

if sysu == "BDS" && ~isempty(alm)
    types = navperf.classify_bds_orbits(alm);
    for k = 1:numel(alm)
        alm(k).orbit_type = char(types(k));
    end
end

end

function v = local_rinex_field(numsVec, idx)

v = NaN;
if numel(numsVec) >= idx
    v = numsVec(idx);
    if ~isfinite(v)
        v = NaN;
    end
end
end

function nums = parse_rinex_numbers(line)

s = char(line);
s = strrep(s, 'D', 'E');
s = strrep(s, 'd', 'E');
tok = regexp(s, '[-+]?\d+(?:\.\d*)?(?:[Ee][-+]?\d+)?|[-+]?\.\d+(?:[Ee][-+]?\d+)?', 'match');
nums = str2double(tok);

end

function x = getd(kv, names)
x = NaN;
for i = 1:numel(names)
    v = getraw(kv, names(i));
    if ~isempty(v)
        x = sscanf(v, '%f');
        if isempty(x)
            x = NaN;
        else
            x = double(x(1));
        end
        return
    end
end
end

function v = getraw(kv, names)
v = '';
for n = 1:numel(names)
    want = lower(strtrim(string(names(n))));
    for k = 1:numel(kv)
        if strcmp(kv(k).key, want)
            v = kv(k).val;
            return
        end
    end
end
end

function t = gps_week_seconds_to_utc(week, toa_sec)
gps0 = datetime(1980, 1, 6, 0, 0, 0, 'TimeZone', 'UTC');
t = gps0 + caldays(double(week) * 7) + seconds(double(toa_sec));
end

function t = bds_week_seconds_to_utc(week, toa_sec)
bds0 = datetime(2006, 1, 1, 0, 0, 0, 'TimeZone', 'UTC');
t = bds0 + caldays(double(week) * 7) + seconds(double(toa_sec));
end

function s = blank_alm_entry()
s = struct( ...
    'sys', "", ...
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
    'orbit_type', "");
end

function alm = empty_alm_row()
alm = repmat(blank_alm_entry(), 0, 1);
end
