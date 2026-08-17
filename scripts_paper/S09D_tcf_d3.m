%% S09D_tcf_d3.m — Compute Temporal Concentration Factor (TCF) for Phase D3
%
%  Reads:
%    phase_d3/spatial_summary_d3.csv     — spatial time-median gain @ el=30° (TCF denominator)
%    peak_window_summary.csv           — peak-window gains @ el=30° (TCF numerator source)
%    phase_d3/d3_top3_jobs.csv         — representative candidate_id + RAAN/MA rows
%
%  Writes:
%    phase_d3/temporal_concentration_factor.csv
%
%  TCF = gain_peak_pct / gain_spatial_mean_pct
%  Peak gain is taken from peak_window_summary for each d3_top3 job row:
%    - RNFC idx0001: gain_all_el30_pct (rounded to 2 decimals for CSV display)
%    - RNFC idx0004: gain_morning_el30_pct (am@el30; rounded to 2 decimals)
%    - Walker F1:    gain_all_el30_pct (rounded to 2 decimals)
%
%  Authority: reproduces sealed values under v29_s09c_ccec_20260523T121715Z/phase_d3.
%  Do not change output without full audit trail update.
%
%  [LOCAL ONLY — DO NOT PUSH]

repo_root = fileparts(fileparts(mfilename('fullpath')));
cd(repo_root);
run(fullfile(repo_root, 'setup_paths.m'));

%% --- Configuration (anchor run IDs) ---
cfg.d3_run_id   = 'v29_s09c_ccec_20260523T121715Z';
cfg.pb_run_id   = 'v29_s09c_ccec_20260523T060759Z';
cfg.el_mask_deg = 30;
cfg.peak_round_dp = 2;
cfg.verify_tol  = 0.01;

d3_dir = fullfile('data', 'paper_results', cfg.d3_run_id, 'phase_d3');
spatial_csv = fullfile(d3_dir, 'spatial_summary_d3.csv');
jobs_csv    = fullfile(d3_dir, 'd3_top3_jobs.csv');
peak_csv    = fullfile('data', 'paper_results', cfg.pb_run_id, 'peak_window_summary.csv');
out_csv     = fullfile(d3_dir, 'temporal_concentration_factor.csv');
sealed_csv  = out_csv;

assert(exist(spatial_csv, 'file') > 0, 'Missing spatial_summary_d3.csv: %s', spatial_csv);
assert(exist(jobs_csv, 'file') > 0, 'Missing d3_top3_jobs.csv: %s', jobs_csv);
assert(exist(peak_csv, 'file') > 0, 'Missing peak_window_summary.csv: %s', peak_csv);
assert(exist(sealed_csv, 'file') > 0, 'Missing sealed TCF CSV: %s', sealed_csv);

%% --- Read inputs ---
T_sp = readtable(spatial_csv, 'TextType', 'string');
T_pw = readtable(peak_csv, 'TextType', 'string');
T_jb = readtable(jobs_csv, 'TextType', 'string');

T_sp30 = T_sp(T_sp.el_mask_deg == cfg.el_mask_deg, :);

%% --- TCF candidate specs (short label, job match, peak column) ---
specs = { ...
    'idx0001', 'idx0001', 'gain_all_el30_pct'; ...
    'idx0004', 'idx0004', 'gain_morning_el30_pct'; ...
    'Walker',  'WLC',     'gain_all_el30_pct' ...
    };

n_spec = size(specs, 1);
cand_out = strings(n_spec, 1);
gain_peak_out = zeros(n_spec, 1);
gain_spatial_out = zeros(n_spec, 1);
tcf_out = zeros(n_spec, 1);

for k = 1:n_spec
    short_lbl = string(specs{k, 1});
    id_pat    = string(specs{k, 2});
    peak_col  = string(specs{k, 3});

    jb_mask = contains(T_jb.candidate_id, id_pat, 'IgnoreCase', false);
    if sum(jb_mask) ~= 1
        error('S09D_tcf_d3:ExpectedOneJob', ...
            'Expected exactly one d3_top3_jobs row for pattern ''%s'', found %d.', ...
            id_pat, sum(jb_mask));
    end
    jb = T_jb(jb_mask, :);

    pw_mask = strcmp(T_pw.candidate_id, jb.candidate_id) ...
        & (double(T_pw.raan_offset_deg) == double(jb.raan_offset_deg)) ...
        & (double(T_pw.ma_offset_deg) == double(jb.ma_offset_deg));
    if sum(pw_mask) ~= 1
        error('S09D_tcf_d3:PeakWindowMatch', ...
            'No unique peak_window row for %s RAAN=%g MA=%g.', ...
            jb.candidate_id, double(jb.raan_offset_deg), double(jb.ma_offset_deg));
    end
    pw = T_pw(pw_mask, :);

    if ~ismember(peak_col, pw.Properties.VariableNames)
        error('S09D_tcf_d3:MissingPeakCol', 'Column ''%s'' not in peak_window_summary.', peak_col);
    end
    gain_peak_raw = double(pw.(peak_col)(1));
    gain_peak_out(k) = round(gain_peak_raw, cfg.peak_round_dp);

    sp_mask = strcmp(T_sp30.candidate_id, jb.candidate_id);
    if sum(sp_mask) ~= 1
        error('S09D_tcf_d3:SpatialMatch', ...
            'Expected one spatial_summary row @ el=%g for %s, found %d.', ...
            cfg.el_mask_deg, jb.candidate_id, sum(sp_mask));
    end
    gain_spatial_out(k) = double(T_sp30.mean_gain(sp_mask));

    if gain_spatial_out(k) <= 0
        error('S09D_tcf_d3:ZeroSpatialGain', ...
            'Non-positive spatial mean gain for %s.', jb.candidate_id);
    end

    tcf_out(k) = gain_peak_out(k) / gain_spatial_out(k);
    cand_out(k) = short_lbl;

    fprintf('[TCF] %s  peak_col=%s  raw_peak=%.6f  peak_csv=%.2f  spatial=%.6f  TCF=%.6f\n', ...
        short_lbl, peak_col, gain_peak_raw, gain_peak_out(k), gain_spatial_out(k), tcf_out(k));
end

T_calc = table(cand_out, gain_peak_out, gain_spatial_out, tcf_out, ...
    'VariableNames', {'candidate', 'gain_peak_pct', 'gain_spatial_mean_pct', 'TCF'});

%% --- Verify against sealed CSV before write ---
T_sealed = readtable(sealed_csv, 'TextType', 'string');
if height(T_sealed) ~= height(T_calc)
    error('S09D_tcf_d3:RowCount', 'Sealed TCF has %d rows, computed %d.', ...
        height(T_sealed), height(T_calc));
end

for k = 1:height(T_calc)
    sk = strcmp(string(T_sealed.candidate), string(T_calc.candidate(k)));
    if sum(sk) ~= 1
        error('S09D_tcf_d3:Candidate', 'Sealed CSV missing candidate ''%s''.', T_calc.candidate(k));
    end
    sealed_peak    = double(T_sealed.gain_peak_pct(sk));
    sealed_spatial = double(T_sealed.gain_spatial_mean_pct(sk));
    sealed_tcf     = double(T_sealed.TCF(sk));

    d_peak = abs(sealed_peak - T_calc.gain_peak_pct(k));
    d_sp   = abs(sealed_spatial - T_calc.gain_spatial_mean_pct(k));
    d_tcf  = abs(sealed_tcf - T_calc.TCF(k));

    if d_peak > cfg.verify_tol || d_sp > cfg.verify_tol || d_tcf > cfg.verify_tol
        error('S09D_tcf_d3:VerifyFail', ...
            ['Candidate %s mismatch (tol=%.3g): ' ...
            'peak sealed=%.6f calc=%.6f d=%.6f; ' ...
            'spatial sealed=%.6f calc=%.6f d=%.6f; ' ...
            'TCF sealed=%.6f calc=%.6f d=%.6f'], ...
            T_calc.candidate(k), cfg.verify_tol, ...
            sealed_peak, T_calc.gain_peak_pct(k), d_peak, ...
            sealed_spatial, T_calc.gain_spatial_mean_pct(k), d_sp, ...
            sealed_tcf, T_calc.TCF(k), d_tcf);
    end
end

fprintf('TCF verification PASSED (tol=%.3g, %d candidates)\n', cfg.verify_tol, height(T_calc));

%% --- Write output (reproduces sealed file) ---
writetable(T_calc, out_csv);
fprintf('[S09D_tcf_d3] Wrote %s\n', out_csv);
