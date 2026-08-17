function metrics = focus_metrics(centroid, region, events, opts)
%FOCUS_METRICS  Event-level service-focus diagnostics.

arguments
    centroid table
    region (1,1) struct
    events table
    opts (1,1) struct = struct()
end

if ~isfield(opts, 'buffer_km')
    opts.buffer_km = 0;
end

if isempty(events)
    metrics = struct2table(local_blank_row());
    metrics = metrics([], :);
    return
end

rows = repmat(local_blank_row(), height(events), 1);
for k = 1:height(events)
    mask = events.mask{k};
    sub = centroid(mask(:) & centroid.valid, :);
    rows(k).event_id = events.event_id(k);
    rows(k).event_type = string(events.event_type(k));
    rows(k).day_index = events.day_index(k);
    if isempty(sub)
        rows(k).audit_note = "no_valid_centroid";
        continue
    end
    [clon, clat] = local_mean_lonlat(sub.centroid_lon_deg, sub.centroid_lat_deg);
    rows(k).centroid_lon_deg = clon;
    rows(k).centroid_lat_deg = clat;
    rows(k).centroid_distance_to_region_km = local_distance_to_region_km(clon, clat, region);
    rows(k).centroid_inside_region_buffer = rows(k).centroid_distance_to_region_km <= opts.buffer_km;
    rows(k).focus_drift_km = local_drift_km(sub.centroid_lon_deg, sub.centroid_lat_deg);
    rows(k).audit_note = "";
end

metrics = struct2table(rows);
valid = isfinite(metrics.centroid_distance_to_region_km);
if any(valid)
    hitRate = mean(metrics.centroid_inside_region_buffer(valid));
    metrics.focus_hit_rate(:) = hitRate;
    isMorning = metrics.event_type == "morning" & valid;
    isEvening = metrics.event_type == "evening" & valid;
    if any(isMorning) && any(isEvening)
        [mlon, mlat] = local_mean_lonlat(metrics.centroid_lon_deg(isMorning), metrics.centroid_lat_deg(isMorning));
        [elon, elat] = local_mean_lonlat(metrics.centroid_lon_deg(isEvening), metrics.centroid_lat_deg(isEvening));
        gap = local_haversine_km(mlon, mlat, elon, elat);
        metrics.morning_evening_focus_gap_km(:) = gap;
    end
end

end

function row = local_blank_row()
row = struct('event_id', NaN, 'event_type', "", 'day_index', NaN, ...
    'centroid_lon_deg', NaN, 'centroid_lat_deg', NaN, ...
    'centroid_distance_to_region_km', NaN, ...
    'centroid_inside_region_buffer', false, ...
    'focus_hit_rate', NaN, 'focus_drift_km', NaN, ...
    'morning_evening_focus_gap_km', NaN, 'audit_note', "");
end

function [lonDeg, latDeg] = local_mean_lonlat(lonDegIn, latDegIn)
lon = deg2rad(double(lonDegIn(:)));
lat = deg2rad(double(latDegIn(:)));
ok = isfinite(lon) & isfinite(lat);
lon = lon(ok); lat = lat(ok);
if isempty(lon)
    lonDeg = NaN; latDeg = NaN; return
end
x = mean(cos(lat) .* cos(lon));
y = mean(cos(lat) .* sin(lon));
z = mean(sin(lat));
n = sqrt(x^2 + y^2 + z^2);
lonDeg = mod(rad2deg(atan2(y, x)) + 180, 360) - 180;
latDeg = rad2deg(asin(max(-1, min(1, z / n))));
end

function d = local_distance_to_region_km(lonDeg, latDeg, region)
if ~isfinite(lonDeg) || ~isfinite(latDeg)
    d = NaN; return
end
rtype = lower(string(region.type));
switch rtype
    case "global"
        d = 0;
    case "lat_band"
        latRange = double(region.lat_range);
        if latDeg >= latRange(1) && latDeg <= latRange(2)
            d = 0;
        else
            d = 111.195 * min(abs(latDeg - latRange));
        end
    case "polygon"
        poly = double(region.polygon);
        inside = inpolygon(lonDeg, latDeg, poly(:,1), poly(:,2));
        if inside
            d = 0;
        else
            d = min(local_haversine_km(lonDeg, latDeg, poly(:,1), poly(:,2)));
        end
    otherwise
        d = NaN;
end
end

function drift = local_drift_km(lonDeg, latDeg)
ok = isfinite(lonDeg) & isfinite(latDeg);
lonDeg = lonDeg(ok); latDeg = latDeg(ok);
if numel(lonDeg) < 2
    drift = 0; return
end
[clon, clat] = local_mean_lonlat(lonDeg, latDeg);
drift = max(local_haversine_km(clon, clat, lonDeg, latDeg));
end

function d = local_haversine_km(lon1, lat1, lon2, lat2)
R = 6371.0088;
lon1 = deg2rad(double(lon1)); lat1 = deg2rad(double(lat1));
lon2 = deg2rad(double(lon2)); lat2 = deg2rad(double(lat2));
dlat = lat2 - lat1; dlon = lon2 - lon1;
a = sin(dlat/2).^2 + cos(lat1).*cos(lat2).*sin(dlon/2).^2;
d = 2 * R * atan2(sqrt(a), sqrt(max(0, 1 - a)));
end
