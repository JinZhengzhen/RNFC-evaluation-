function [almOut, audit] = select_unique_almanac_records(alm, refTime)
%SELECT_UNIQUE_ALMANAC_RECORDS  Keep one broadcast/almanac record per PRN.
%
%   RINEX navigation files contain many records per satellite. For the
%   project-level almanac-style propagator, choose the record whose epoch is
%   closest to refTime for each PRN and return an audit table.

arguments
    alm (:,1) struct
    refTime (1,1) datetime
end

if isempty(alm)
    almOut = alm;
    audit = table();
    return
end
if ~isfield(alm(1), 'prn') || ~isfield(alm(1), 'epoch_utc')
    error('TWRNFC:navperf:InvalidInput', 'alm entries must include .prn and .epoch_utc.');
end
if isempty(refTime.TimeZone)
    refTime.TimeZone = 'UTC';
end

prn = double([alm.prn].');
u = unique(prn(isfinite(prn)), 'stable');
idx = zeros(numel(u), 1);
dtAbs = zeros(numel(u), 1);
nRecords = zeros(numel(u), 1);
for k = 1:numel(u)
    ii = find(prn == u(k));
    nRecords(k) = numel(ii);
    d = abs(seconds([alm(ii).epoch_utc].' - refTime));
    [dtAbs(k), jj] = min(d);
    idx(k) = ii(jj);
end

almOut = alm(idx);
audit = table(u(:), idx, nRecords, dtAbs, ...
    'VariableNames', {'PRN','selected_index','records_for_prn','abs_epoch_delta_s'});

end
