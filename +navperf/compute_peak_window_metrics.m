function metrics = compute_peak_window_metrics(pdop_mat, t_vec, peak_cfg, ...
                                                bds_pdop_mat, leo_acc)
%compute_peak_window_metrics  Navigation performance metrics over peak windows.
%
%   USAGE
%   -----
%   metrics = compute_peak_window_metrics(pdop_mat, t_vec, peak_cfg)
%   metrics = compute_peak_window_metrics(pdop_mat, t_vec, peak_cfg, bds_pdop_mat)
%   metrics = compute_peak_window_metrics(pdop_mat, t_vec, peak_cfg, bds_pdop_mat, leo_acc)
%
%   INPUTS
%   ------
%   pdop_mat     [Ngrid × Nt]  Hybrid (LEO+BDS) PDOP matrix.
%                              Inf or NaN = outage / no fix.
%   t_vec        [1 × Nt]      datetime array (any timezone; converted internally).
%   peak_cfg     struct:
%                  .timezone   char/string, e.g. 'Asia/Shanghai'  (default)
%                  .intervals  cell {[7,9],[17,19]} local hours    (default BJT peaks)
%                  .all_day    logical, if true skip window filter (default false)
%   bds_pdop_mat [Ngrid × Nt]  BDS-only PDOP (optional).
%                              Required for dPDOP_*_pct delta metrics.
%   leo_acc      [Ngrid × Nt]  LEO visible-satellite count matrix  (optional)
%                OR struct with fields:
%                  .n_visible   [Ngrid × Nt]
%                  .n_above_45  [Ngrid × Nt]  count > 45 deg elevation
%                  .n_above_60  [Ngrid × Nt]  count > 60 deg elevation
%
%   OUTPUT metrics STRUCT (all scalars — spatial-temporal aggregate over peak window)
%   ----------------------------------------------------------------------------------
%   PDOP_median         median(finite PDOP) over peak epochs × grid points
%   PDOP_p95            95th percentile
%   PDOP_p99            99th percentile
%   availability_PDOP3  fraction of (Ngrid × n_peak) samples with PDOP < 3
%   availability_PDOP6  fraction with PDOP < 6
%   outage_rate_PDOP3   1 - availability_PDOP3  (Inf/NaN counts as outage)
%   outage_rate_PDOP6   1 - availability_PDOP6
%   dPDOP_median_pct    (bds_median - hybrid_median) / bds_median × 100
%                       positive = LEO improves DOP; NaN if no bds_pdop_mat
%   dPDOP_p95_pct       same for p95
%   dPDOP_p99_pct       same for p99
%   leo_vis_mean        mean LEO visible count per (epoch, grid point); NaN if no leo_acc
%   leo_vis_above_45    mean count > 45 deg elevation; NaN if no elevation breakdown
%   leo_vis_above_60    mean count > 60 deg elevation
%   n_peak_epochs       number of time epochs inside peak windows
%   n_grid_pts          number of grid points (Ngrid)
%   peak_fraction       n_peak_epochs / Nt
%
%   NOTES
%   -----
%   - Outage rate includes epochs with Inf/NaN PDOP (no fix counts against availability).
%   - dPDOP_*_pct > 0 means hybrid is BETTER than BDS-only.
%   - Uses commute.peak_events if available; falls back to direct hour comparison.
%
%   See also: commute.peak_events, navperf.dop_timeseries

narginchk(3, 5);

%% ---- argument defaults ----
if nargin < 4, bds_pdop_mat = []; end
if nargin < 5, leo_acc      = []; end

if ~isfield(peak_cfg, 'timezone'),  peak_cfg.timezone  = 'Asia/Shanghai'; end
if ~isfield(peak_cfg, 'intervals'), peak_cfg.intervals = {[7,9],[17,19]}; end
if ~isfield(peak_cfg, 'all_day'),   peak_cfg.all_day   = false;           end

%% ---- validate inputs ----
validateattributes(pdop_mat, {'numeric'}, {'2d','real'}, mfilename, 'pdop_mat');
validateattributes(t_vec,    {'datetime'},{'vector'},    mfilename, 't_vec');
t_vec = t_vec(:)';   % ensure row vector

[Ngrid, Nt] = size(pdop_mat);
assert(numel(t_vec) == Nt, ...
    '[compute_peak_window_metrics] t_vec length %d != pdop_mat columns %d', ...
    numel(t_vec), Nt);

if ~isempty(bds_pdop_mat)
    validateattributes(bds_pdop_mat, {'numeric'}, {'2d','real'}, ...
        mfilename, 'bds_pdop_mat');
    assert(isequal(size(bds_pdop_mat), [Ngrid, Nt]), ...
        '[compute_peak_window_metrics] bds_pdop_mat size [%d,%d] != pdop_mat [%d,%d]', ...
        size(bds_pdop_mat,1), size(bds_pdop_mat,2), Ngrid, Nt);
end

%% ---- Step 1: identify peak-window epoch indices ----
if peak_cfg.all_day
    peak_mask = true(1, Nt);
else
    peak_mask = local_build_peak_mask(t_vec, peak_cfg);
end
n_peak = sum(peak_mask);

if n_peak == 0
    warning('compute_peak_window_metrics:noPeakEpochs', ...
        'No epochs fall in peak windows [%s]. t_vec range: %s to %s. Returning NaN metrics.', ...
        local_intervals_str(peak_cfg.intervals), ...
        char(min(t_vec)), char(max(t_vec)));
    metrics = local_nan_metrics(Ngrid, 0, Nt);
    return;
end

%% ---- Step 2: extract peak-window data ----
pdop_peak   = pdop_mat(:, peak_mask);
pdop_all_v  = pdop_peak(:);
n_total     = numel(pdop_all_v);

finite_mask = isfinite(pdop_all_v);
pdop_finite = pdop_all_v(finite_mask);

if isempty(pdop_finite)
    warning('compute_peak_window_metrics:noFinitePdop', ...
        'All %d peak-window samples are Inf/NaN. Check elevation mask.', n_total);
    metrics = local_nan_metrics(Ngrid, n_peak, Nt);
    return;
end

%% ---- Step 3: PDOP distribution statistics (on finite values) ----
PDOP_median = median(pdop_finite);
PDOP_p95    = prctile(pdop_finite, 95);
PDOP_p99    = prctile(pdop_finite, 99);

%% ---- Step 4: availability / outage (Inf counts as outage) ----
availability_PDOP3 = sum(pdop_all_v < 3.0) / n_total;
availability_PDOP6 = sum(pdop_all_v < 6.0) / n_total;
outage_rate_PDOP3  = 1.0 - availability_PDOP3;
outage_rate_PDOP6  = 1.0 - availability_PDOP6;

%% ---- Step 5: delta vs BDS-only baseline ----
dPDOP_median_pct = NaN;
dPDOP_p95_pct    = NaN;
dPDOP_p99_pct    = NaN;

if ~isempty(bds_pdop_mat)
    bds_peak_v  = bds_pdop_mat(:, peak_mask);
    bds_all_v   = bds_peak_v(:);
    bds_finite  = bds_all_v(isfinite(bds_all_v));

    if ~isempty(bds_finite)
        bds_median = median(bds_finite);
        bds_p95    = prctile(bds_finite, 95);
        bds_p99    = prctile(bds_finite, 99);

        if bds_median > 1e-6
            dPDOP_median_pct = (bds_median - PDOP_median) / bds_median * 100;
        end
        if bds_p95 > 1e-6
            dPDOP_p95_pct = (bds_p95 - PDOP_p95) / bds_p95 * 100;
        end
        % Task 1: p99 gain
        if bds_p99 > 1e-6
            dPDOP_p99_pct = (bds_p99 - PDOP_p99) / bds_p99 * 100;
        end
    end
end

%% ---- Step 6: LEO high-elevation visibility ----
leo_vis_mean     = NaN;
leo_vis_above_45 = NaN;
leo_vis_above_60 = NaN;

if ~isempty(leo_acc)
    if isstruct(leo_acc)
        if isfield(leo_acc, 'n_visible')
            v = leo_acc.n_visible(:, peak_mask);
            leo_vis_mean = mean(v(:), 'omitnan');
        end
        if isfield(leo_acc, 'n_above_45')
            v = leo_acc.n_above_45(:, peak_mask);
            leo_vis_above_45 = mean(v(:), 'omitnan');
        end
        if isfield(leo_acc, 'n_above_60')
            v = leo_acc.n_above_60(:, peak_mask);
            leo_vis_above_60 = mean(v(:), 'omitnan');
        end
    elseif isnumeric(leo_acc) && isequal(size(leo_acc), [Ngrid, Nt])
        v = leo_acc(:, peak_mask);
        leo_vis_mean = mean(v(:), 'omitnan');
    else
        warning('compute_peak_window_metrics:leoAccFmt', ...
            'leo_acc has unexpected format; LEO visibility metrics set to NaN');
    end
end

%% ---- Step 6b: C3-C morning/evening split window metrics ----
[morning_pdop_median, morning_pdop_p95] = local_subwindow_pdop(pdop_mat, t_vec, peak_cfg, 1);
[evening_pdop_median, evening_pdop_p95] = local_subwindow_pdop(pdop_mat, t_vec, peak_cfg, 2);

%% ---- Step 6c: C4-B BDS-only morning/evening baseline + dPDOP gain ----
bds_morning_pdop_median = NaN;
bds_evening_pdop_median  = NaN;
morning_dPDOP_gain_pct    = NaN;
evening_dPDOP_gain_pct    = NaN;

if ~isempty(bds_pdop_mat)
    [bds_morning_pdop_median, ~] = local_subwindow_pdop(bds_pdop_mat, t_vec, peak_cfg, 1);
    [bds_evening_pdop_median, ~]  = local_subwindow_pdop(bds_pdop_mat, t_vec, peak_cfg, 2);

    if ~isnan(bds_morning_pdop_median) && bds_morning_pdop_median > 1e-6 && ...
            ~isnan(morning_pdop_median)
        morning_dPDOP_gain_pct = (bds_morning_pdop_median - morning_pdop_median) / ...
            bds_morning_pdop_median * 100;
    end
    if ~isnan(bds_evening_pdop_median) && bds_evening_pdop_median > 1e-6 && ...
            ~isnan(evening_pdop_median)
        evening_dPDOP_gain_pct = (bds_evening_pdop_median - evening_pdop_median) / ...
            bds_evening_pdop_median * 100;
    end
end

%% ---- Step 7: assemble output struct ----
metrics.PDOP_median        = PDOP_median;
metrics.PDOP_p95           = PDOP_p95;
metrics.PDOP_p99           = PDOP_p99;
metrics.availability_PDOP3 = availability_PDOP3;
metrics.availability_PDOP6 = availability_PDOP6;
metrics.outage_rate_PDOP3  = outage_rate_PDOP3;
metrics.outage_rate_PDOP6  = outage_rate_PDOP6;
metrics.dPDOP_median_pct   = dPDOP_median_pct;
metrics.dPDOP_p95_pct      = dPDOP_p95_pct;
metrics.dPDOP_p99_pct      = dPDOP_p99_pct;
metrics.leo_vis_mean        = leo_vis_mean;
metrics.leo_vis_above_45   = leo_vis_above_45;
metrics.leo_vis_above_60   = leo_vis_above_60;
metrics.n_peak_epochs      = n_peak;
metrics.n_grid_pts         = Ngrid;
metrics.peak_fraction      = n_peak / Nt;
metrics.morning_pdop_median = morning_pdop_median;
metrics.morning_pdop_p95    = morning_pdop_p95;
metrics.evening_pdop_median = evening_pdop_median;
metrics.evening_pdop_p95    = evening_pdop_p95;
metrics.bds_morning_pdop_median = bds_morning_pdop_median;
metrics.bds_evening_pdop_median = bds_evening_pdop_median;
metrics.morning_dPDOP_gain_pct  = morning_dPDOP_gain_pct;
metrics.evening_dPDOP_gain_pct  = evening_dPDOP_gain_pct;

end


function mask = local_build_peak_mask(t_vec, peak_cfg)
mask = false(1, numel(t_vec));

try
    ce_cfg.tz        = peak_cfg.timezone;
    ce_cfg.intervals = peak_cfg.intervals;
    result = commute.peak_events(t_vec, ce_cfg);

    if islogical(result) && numel(result) == numel(t_vec)
        mask = result(:)';
        return;
    elseif isnumeric(result) && ~isempty(result)
        mask(result) = true;
        return;
    end
    warning('compute_peak_window_metrics:peakEventsFmt', ...
        'commute.peak_events returned unexpected format; using hour fallback');
catch ME
    if ~contains(ME.identifier, 'MATLAB:UndefinedFunction')
        warning('compute_peak_window_metrics:peakEventsFail', ...
            'commute.peak_events: %s; using hour fallback', ME.message);
    end
end

mask = local_hour_mask_fallback(t_vec, peak_cfg);
end


function mask = local_hour_mask_fallback(t_vec, peak_cfg)
mask = false(1, numel(t_vec));
try
    t_local = datetime(t_vec, 'TimeZone', peak_cfg.timezone);
catch
    t_local = t_vec + hours(8);
end
h_dec = hour(t_local) + minute(t_local)/60 + second(t_local)/3600;
for k = 1:numel(peak_cfg.intervals)
    iv = peak_cfg.intervals{k};
    mask = mask | (h_dec >= iv(1) & h_dec < iv(2));
end
end


function metrics = local_nan_metrics(Ngrid, n_peak, Nt)
scalar_fields = { ...
    'PDOP_median','PDOP_p95','PDOP_p99', ...
    'availability_PDOP3','availability_PDOP6', ...
    'outage_rate_PDOP3','outage_rate_PDOP6', ...
    'dPDOP_median_pct','dPDOP_p95_pct','dPDOP_p99_pct', ...
    'leo_vis_mean','leo_vis_above_45','leo_vis_above_60', ...
    'morning_pdop_median','morning_pdop_p95','evening_pdop_median','evening_pdop_p95', ...
    'bds_morning_pdop_median','bds_evening_pdop_median', ...
    'morning_dPDOP_gain_pct','evening_dPDOP_gain_pct'};
metrics = struct();
for k = 1:numel(scalar_fields)
    metrics.(scalar_fields{k}) = NaN;
end
metrics.n_peak_epochs = n_peak;
metrics.n_grid_pts    = Ngrid;
metrics.peak_fraction = n_peak / max(Nt, 1);
end


function [med, p95] = local_subwindow_pdop(pdop_mat, t_vec, peak_cfg, idx)
med = NaN;
p95 = NaN;
if numel(peak_cfg.intervals) < idx
    return;
end
sub_cfg = peak_cfg;
sub_cfg.intervals = {peak_cfg.intervals{idx}};
mask = local_build_peak_mask(t_vec, sub_cfg);
if sum(mask) == 0
    return;
end
v = pdop_mat(:, mask);
v = v(:);
vf = v(isfinite(v));
if numel(vf) >= 2
    med = median(vf);
    p95 = prctile(vf, 95);
end
end


function s = local_intervals_str(intervals)
parts = cell(1, numel(intervals));
for k = 1:numel(intervals)
    parts{k} = sprintf('[%g,%g]', intervals{k}(1), intervals{k}(2));
end
s = strjoin(parts, ', ');
end
