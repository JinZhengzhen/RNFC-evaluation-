function [eph_index, validity_mask, prn_list, diagnostics] = select_ephemeris_by_toe(almRaw, t_arr, max_toe_age_hours)
%SELECT_EPHEMERIS_BY_TOE  Per-epoch broadcast ephemeris selection by nearest TOE.
%
%   [eph_index, validity_mask, prn_list, diagnostics] = ...
%       select_ephemeris_by_toe(almRaw, t_arr, max_toe_age_hours)
%
%   eph_index(p,k) — index into almRaw for PRN prn_list(p) at t_arr(k); 0 if invalid.
%   validity_mask — logical, same size as eph_index.
%   max_toe_age_hours — default 2.0.

arguments
    almRaw (:,1) struct
    t_arr (:,1) datetime
    max_toe_age_hours (1,1) double {mustBePositive} = 2.0
end

if isempty(almRaw)
    error('TWRNFC:navperf:InvalidInput', 'almRaw must be non-empty.');
end
if ~isfield(almRaw(1), 'prn')
    error('TWRNFC:navperf:InvalidInput', 'almRaw must include .prn.');
end
if ~isfield(almRaw(1), 'toe_utc')
    error('TWRNFC:navperf:InvalidInput', 'almRaw must include .toe_utc.');
end

local_validate_utc_times(t_arr);

prn_all = [almRaw.prn].';
prn_list = unique(prn_all(isfinite(prn_all)), 'sorted');
Nprn = numel(prn_list);
Nt = numel(t_arr);

eph_index = zeros(Nprn, Nt);
validity_mask = false(Nprn, Nt);

maxAgeSec = max_toe_age_hours * 3600;
t_sec = posixtime(t_arr);

prn_index = local_build_prn_index(almRaw, prn_list);

for p = 1:Nprn
    ix = prn_index{p};
    toe_sec = posixtime([almRaw(ix).toe_utc]);
    if isempty(ix) || isempty(toe_sec)
        continue
    end

    for k = 1:Nt
        [dmin, jj] = min(abs(t_sec(k) - toe_sec));
        if dmin <= maxAgeSec
            eph_index(p, k) = ix(jj);
            validity_mask(p, k) = true;
        end
    end
end

diagnostics = local_build_diagnostics(almRaw, prn_list, prn_index, validity_mask, max_toe_age_hours);

end

function prn_index = local_build_prn_index(almRaw, prn_list)

prn_all = [almRaw.prn].';
Nprn = numel(prn_list);
prn_index = cell(Nprn, 1);
for p = 1:Nprn
    prn_index{p} = find(prn_all == prn_list(p));
end
end

function diagnostics = local_build_diagnostics(almRaw, prn_list, prn_index, validity_mask, maxAgeH)

Nprn = numel(prn_list);
Nt = size(validity_mask, 2);
max_gap = zeros(Nprn, 1);
invalid_count = zeros(Nprn, 1);
coverage_pct = zeros(Nprn, 1);

for p = 1:Nprn
    invalid_count(p) = sum(~validity_mask(p, :));
    coverage_pct(p) = 100 * (Nt - invalid_count(p)) / max(Nt, 1);

    ix = prn_index{p};
    if numel(ix) < 2
        max_gap(p) = Inf;
        continue
    end
    toes = sort(posixtime([almRaw(ix).toe_utc]));
    max_gap(p) = max(diff(toes)) / 3600;
end

diagnostics = struct();
diagnostics.max_toe_gap_hours = max_gap;
diagnostics.invalid_count = invalid_count;
diagnostics.coverage_pct = coverage_pct;
diagnostics.prn_list = prn_list;
diagnostics.max_toe_age_hours = maxAgeH;
diagnostics.overall_coverage_pct = 100 * mean(validity_mask(:));
end

function local_validate_utc_times(t_arr)

if any(ismissing(t_arr))
    error('TWRNFC:navperf:InvalidTime', 't_arr contains NaT.');
end
tz = string(t_arr.TimeZone);
if ~all(strcmpi(tz, "UTC"))
    error('TWRNFC:navperf:InvalidTime', 't_arr must use TimeZone UTC.');
end
end
