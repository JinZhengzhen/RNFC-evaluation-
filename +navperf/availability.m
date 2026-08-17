function avail = availability(dopTab, threshold, mask_window)
%AVAILABILITY  Fraction of masked epochs with PDOP below threshold (per grid point).
%
%   avail = mean( (PDOP < threshold) & mask_window, 2 );  % Ngrid×1

arguments
    dopTab (1,1) struct
    threshold (1,1) double {mustBePositive}
    mask_window (:,1) {mustBeA(mask_window, 'logical')}
end

if ~isfield(dopTab, 'PDOP')
    error('TWRNFC:navperf:InvalidInput', 'dopTab.PDOP is required.');
end
P = dopTab.PDOP;
m = mask_window(:);
if size(P, 2) ~= numel(m)
    error('TWRNFC:navperf:InvalidInput', ...
        'mask_window length (%d) must match Nt=%d.', numel(m), size(P, 2));
end
maskRow = m.';
ok = (P < threshold) & maskRow;
avail = mean(ok, 2);

end
