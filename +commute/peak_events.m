function events = peak_events(t_arr, windowSpec)
%PEAK_EVENTS  Split local daily commute windows into individual events.

arguments
    t_arr (:,1) datetime
    windowSpec (1,1) struct = struct()
end

if isempty(t_arr)
    error('TWRNFC:commute:InvalidInput', 't_arr must be non-empty.');
end
if isempty(t_arr.TimeZone)
    error('TWRNFC:commute:InvalidInput', 't_arr must have a TimeZone.');
end

spec = local_normalize_spec(windowSpec);
tz = char(spec.tz);
localTime = t_arr;
localTime.TimeZone = tz;
localDates = dateshift(localTime, 'start', 'day');
dateList = unique(localDates);

rows = repmat(local_blank_row(t_arr), 0, 1);
rr = 0;
for iday = 1:numel(dateList)
    day0 = dateList(iday);
    for iw = 1:size(spec.intervals, 1)
        interval = spec.intervals(iw, :);
        startLocal = day0 + hours(interval(1));
        stopLocal = day0 + hours(interval(2));
        if interval(2) <= interval(1)
            stopLocal = stopLocal + days(1);
        end
        midLocal = startLocal + (stopLocal - startLocal) / 2;
        if midLocal < localTime(1) || midLocal >= localTime(end)
            continue
        end
        mask = localTime >= startLocal & localTime < stopLocal;
        if ~any(mask)
            continue
        end
        startUtc = startLocal; startUtc.TimeZone = 'UTC';
        stopUtc = stopLocal; stopUtc.TimeZone = 'UTC';
        rr = rr + 1;
        rows(rr, 1) = local_blank_row(t_arr); %#ok<AGROW>
        rows(rr).event_id = rr;
        rows(rr).day_index = days(day0 - dateList(1)) + 1;
        rows(rr).event_type = local_event_type(interval, iw);
        rows(rr).start_utc = startUtc;
        rows(rr).stop_utc = stopUtc;
        rows(rr).start_local = startLocal;
        rows(rr).stop_local = stopLocal;
        rows(rr).mask = {mask(:)};
    end
end

if isempty(rows)
    events = struct2table(local_blank_row(t_arr));
    events = events([], :);
else
    events = struct2table(rows);
end

end

function spec = local_normalize_spec(spec)
if ~isfield(spec, 'tz') || strlength(string(spec.tz)) == 0
    spec.tz = "Asia/Shanghai";
end
if isfield(spec, 'daily_intervals')
    spec.intervals = spec.daily_intervals;
elseif ~isfield(spec, 'intervals')
    spec.intervals = {[7 9], [17 19]};
end

if iscell(spec.intervals)
    M = zeros(numel(spec.intervals), 2);
    for k = 1:numel(spec.intervals)
        M(k, :) = double(spec.intervals{k});
    end
    spec.intervals = M;
else
    spec.intervals = double(spec.intervals);
end

if size(spec.intervals, 2) ~= 2
    error('TWRNFC:commute:InvalidInput', 'daily intervals must be Nx2.');
end
end

function row = local_blank_row(t_arr)
dt = t_arr(1);
row = struct('event_id', NaN, 'day_index', NaN, 'event_type', "", ...
    'start_utc', dt, 'stop_utc', dt, 'start_local', dt, 'stop_local', dt, ...
    'mask', {{false(size(t_arr))}});
end

function typ = local_event_type(interval, idx)
mid = mean(interval);
if mid < 12
    typ = "morning";
elseif mid >= 12
    typ = "evening";
else
    typ = "event" + idx;
end
end
