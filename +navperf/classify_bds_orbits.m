function types = classify_bds_orbits(alm)
%CLASSIFY_BDS_ORBITS  Classify BDS broadcast entries as GEO / IGSO / MEO.
%
%   types = navperf.classify_bds_orbits(alm) returns a string column array.
%   The thresholds are a sanity-check classifier for BDS-3 baseline validation:
%   GEO/IGSO are near geosynchronous semi-major axis, separated by inclination;
%   MEO is near the BDS-3 medium-Earth orbit shell.

arguments
    alm (:,1) struct
end

types = strings(numel(alm), 1);
if isempty(alm)
    return
end
required = {'sqrtA', 'i'};
if ~all(isfield(alm(1), required))
    error('TWRNFC:navperf:InvalidInput', 'alm entries must include .sqrtA and .i.');
end

aKm = double([alm.sqrtA].').^2 / 1000;
iDeg = rad2deg(double([alm.i].'));

for k = 1:numel(alm)
    if ~isfinite(aKm(k)) || ~isfinite(iDeg(k))
        types(k) = "UNKNOWN";
    elseif aKm(k) >= 40000 && aKm(k) <= 45000 && abs(iDeg(k)) <= 10
        types(k) = "GEO";
    elseif aKm(k) >= 40000 && aKm(k) <= 45000 && iDeg(k) >= 40 && iDeg(k) <= 65
        types(k) = "IGSO";
    elseif aKm(k) >= 25000 && aKm(k) <= 31000 && iDeg(k) >= 45 && iDeg(k) <= 65
        types(k) = "MEO";
    else
        types(k) = "UNKNOWN";
    end
end

end
