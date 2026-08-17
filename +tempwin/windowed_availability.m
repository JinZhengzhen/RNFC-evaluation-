function avail_w = windowed_availability(dopTab, threshold, mask)
%WINDOWED_AVAILABILITY  avail_w(p) = sum((PDOP<th)&mask)/sum(mask)

arguments
    dopTab (1,1) struct
    threshold (1,1) double {mustBePositive}
    mask (:,1) {mustBeA(mask, 'logical')}
end

if ~isfield(dopTab, 'PDOP')
    error('TWRNFC:tempwin:InvalidInput', 'dopTab.PDOP required.');
end
P = dopTab.PDOP;
m = mask(:).';
den = sum(m);
if den <= 0
    error('TWRNFC:tempwin:InvalidInput', 'sum(mask) must be positive.');
end
avail_w = sum((P < threshold) & m, 2) ./ den;

end
