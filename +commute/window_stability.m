function metrics = window_stability(values, events)
%WINDOW_STABILITY  Aggregate scalar time series over commute peak events.

arguments
    values (:,1) double
    events table
end

if isempty(events)
    metrics = local_empty_table();
    return
end

rows = repmat(local_blank_row(), height(events), 1);
for k = 1:height(events)
    mask = events.mask{k};
    x = values(mask(:));
    x = x(isfinite(x));
    rows(k).event_id = events.event_id(k);
    rows(k).day_index = events.day_index(k);
    rows(k).event_type = string(events.event_type(k));
    if isempty(x)
        continue
    end
    rows(k).event_median = median(x, 'omitnan');
    rows(k).event_p95 = prctile(x, 95);
    rows(k).event_mean = mean(x, 'omitnan');
end

metrics = struct2table(rows);
valid = isfinite(metrics.event_median);
if any(valid)
    eventVals = metrics.event_median(valid);
    metrics.overall_median(:) = median(eventVals, 'omitnan');
    metrics.event_std(:) = std(eventVals, 'omitnan');
    metrics.event_p10(:) = prctile(eventVals, 10);
    metrics.event_p90(:) = prctile(eventVals, 90);
    [~, worstIx] = min(eventVals);
    validIds = metrics.event_id(valid);
    metrics.worst_event(:) = validIds(worstIx);
    isMorning = metrics.event_type == "morning" & valid;
    isEvening = metrics.event_type == "evening" & valid;
    morningMean = mean(metrics.event_median(isMorning), 'omitnan');
    eveningMean = mean(metrics.event_median(isEvening), 'omitnan');
    metrics.morning_mean(:) = morningMean;
    metrics.evening_mean(:) = eveningMean;
    metrics.morning_evening_gap(:) = abs(morningMean - eveningMean);
end

end

function T = local_empty_table()
T = struct2table(local_blank_row());
T = T([], :);
end

function row = local_blank_row()
row = struct('event_id', NaN, 'day_index', NaN, 'event_type', "", ...
    'event_median', NaN, 'event_p95', NaN, 'event_mean', NaN, ...
    'overall_median', NaN, 'event_std', NaN, 'event_p10', NaN, ...
    'event_p90', NaN, 'morning_mean', NaN, 'evening_mean', NaN, ...
    'morning_evening_gap', NaN, 'worst_event', NaN);
end
