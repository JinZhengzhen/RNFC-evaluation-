function win = define_window(spec, t_arr, location)
%DEFINE_WINDOW  Demand time window mask (union T) over UTC timeline [1].
%
%   Converts each epoch to spec.tz civil time (optional solar longitude shift via
%   location.lon vs spec.lon_ref_deg), then tests fractional hour-of-day against
%   daily intervals (with wrap for [22,2]) or custom datetime ranges.
%
%   INPUTS
%     spec struct:
%       .type       'daily' | 'weekly' | 'custom'
%       .intervals  daily: cell of [h_start h_end] hours (local); weekly: same on
%                   weekdays in .weekdays; custom: cell of [tStart tEnd] datetime
%       .tz         IANA zone name (default 'UTC')
%       .weekdays   (optional, weekly) vector of weekday numbers 1=Sun … 7=Sat
%       .lon_ref_deg (optional) central meridian (deg) for lon correction; default
%                   120 for Asia/Shanghai, 0 for UTC, else 0
%     t_arr   Nt×1 datetime, TimeZone 'UTC'
%     location  optional struct; if .lon (rad) present, shift civil time by
%               (lon_deg - lon_ref)/15 hours before hour test
%
%   OUTPUTS
%     win  Nt×1 logical
%
% See ARCHITECTURE.md §2.5

arguments
    spec (1,1) struct
    t_arr (:,1) datetime
    location (1,1) struct = struct('optional', true)
end

validate_utc(t_arr);

typ = lower(string(spec.type));
if ~(any(typ == ["daily", "weekly", "custom"]))
    error('TWRNFC:tempwin:InvalidInput', 'spec.type must be daily, weekly, or custom.');
end

if ~isfield(spec, 'intervals') || isempty(spec.intervals)
    error('TWRNFC:tempwin:InvalidInput', 'spec.intervals is required.');
end

if ~isfield(spec, 'tz') || strlength(string(spec.tz)) == 0
    tz = "UTC";
else
    tz = string(spec.tz);
end

lon_ref = default_lon_ref_deg(tz);
if isfield(spec, 'lon_ref_deg')
    lon_ref = double(spec.lon_ref_deg);
end

switch char(typ)
    case 'daily'
        win = mask_daily_hours(spec.intervals, t_arr, tz, location, [], lon_ref);
    case 'weekly'
        dweek = [];
        if isfield(spec, 'weekdays') && ~isempty(spec.weekdays)
            dweek = spec.weekdays(:).';
        end
        win = mask_daily_hours(spec.intervals, t_arr, tz, location, dweek, lon_ref);
    case 'custom'
        win = mask_custom_ranges(spec.intervals, t_arr, tz, location, lon_ref);
end

win = logical(win(:));

end

function validate_utc(t_arr)

if any(ismissing(t_arr))
    error('TWRNFC:tempwin:InvalidTime', 't_arr contains NaT.');
end
tz = t_arr.TimeZone;
if ischar(tz)
    ok = strcmpi(strtrim(string(tz)), "UTC");
else
    ok = all(strcmpi(strtrim(string(tz(:))), "UTC"));
end
if ~ok
    error('TWRNFC:tempwin:InvalidTime', 't_arr must be UTC TimeZone for define_window.');
end

end

function win = mask_daily_hours(intervals, t_arr, tz, location, weekdaysFilter, lon_ref)

tl = datetime(t_arr, 'TimeZone', 'UTC');
tl.TimeZone = char(tz);

if isstruct(location) && isfield(location, 'lon') && ~isempty(location.lon)
    tl = tl + hours((rad2deg(location.lon) - lon_ref) / 15);
end

frac_h = (hour(tl) * 3600 + minute(tl) * 60 + second(tl)) / 3600;
dnum = weekday(tl); % 1=Sun … 7=Sat

N = numel(t_arr);
win = false(N, 1);

if isempty(weekdaysFilter)
    wok = true(N, 1);
else
    wok = ismember(dnum(:), weekdaysFilter(:));
end

% LOOP-JUSTIFIED: O(Nt × Ninterval), Nt ~10⁴, Ninterval ~10.
for k = 1:N
    if ~wok(k)
        continue
    end
    h = frac_h(k);
    win(k) = hour_in_any_interval(intervals, h);
end

end

function lon_ref = default_lon_ref_deg(tz)

if tz == "UTC" || tz == "Etc/UTC" || tz == "Zulu"
    lon_ref = 0;
elseif tz == "Asia/Shanghai"
    lon_ref = 120;
else
    lon_ref = 0;
end

end

function hit = hour_in_any_interval(intervals, h)

hit = false;
for j = 1:numel(intervals)
    iv = intervals{j};
    if numel(iv) ~= 2
        error('TWRNFC:tempwin:InvalidInput', 'Each interval must be [start end].');
    end
    a = double(iv(1));
    b = double(iv(2));
    if a <= b
        hit = hit || (h >= a && h < b);
    else
        %跨午夜 [22,24) ∪ [0,2)：右开避免 2.0 与下一窗共享边界
        hit = hit || (h >= a && h < 24) || (h >= 0 && h < b);
    end
end

end

function win = mask_custom_ranges(intervals, t_arr, tz, location, lon_ref)

tl = datetime(t_arr, 'TimeZone', 'UTC');
tl.TimeZone = char(tz);

if isstruct(location) && isfield(location, 'lon') && ~isempty(location.lon)
    tl = tl + hours((rad2deg(location.lon) - lon_ref) / 15);
end

N = numel(tl);
win = false(N, 1);

for k = 1:N
    tk = tl(k);
    for j = 1:numel(intervals)
        iv = intervals{j};
        if numel(iv) ~= 2 || ~isdatetime(iv(1)) || ~isdatetime(iv(2))
            error('TWRNFC:tempwin:InvalidInput', 'custom intervals need [datetime datetime].');
        end
        ta = iv(1);
        tb = iv(2);
        if ta.TimeZone ~= tb.TimeZone
            tb.TimeZone = ta.TimeZone;
        end
        if tk >= ta && tk <= tb
            win(k) = true;
            break
        end
    end
end

end
