function [almOut, keep] = filter_healthy_almanac(alm)
%FILTER_HEALTHY_ALMANAC  Keep broadcast entries whose health text is usable.
%
%   YUMA health conventions vary by provider. This helper keeps blank,
%   "000", "0", and RINEX rows, and rejects explicit unhealthy / nonzero text.

arguments
    alm (:,1) struct
end

keep = false(numel(alm), 1);
if isempty(alm)
    almOut = alm;
    return
end
if ~isfield(alm(1), 'health')
    keep(:) = true;
    almOut = alm;
    return
end

for k = 1:numel(alm)
    h = upper(strtrim(string(alm(k).health)));
    if strlength(h) == 0 || h == "0" || h == "000" || h == "OK" || h == "RINEX" || h == "HEALTHY"
        keep(k) = true;
    elseif contains(h, "UNHEALTH") || contains(h, "BAD")
        keep(k) = false;
    else
        x = str2double(h);
        keep(k) = isfinite(x) && x == 0;
    end
end

almOut = alm(keep);

end
