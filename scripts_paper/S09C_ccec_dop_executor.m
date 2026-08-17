%% ============================================================
%% scripts_paper/S09C_ccec_dop_executor.m   (Path B, Phase B.1 / B.2)
%%
%% CCEC peak-window DOP executor.
%% Reads S09A2 geometry-pass candidates → reconstructs constellations
%% → computes hybrid (LEO+BDS-3) PDOP → extracts peak-window metrics.
%%
%% COMPLIANCE
%%   result_level      = pilot_diagnostic
%%   official          = false
%%   publication_grade = false
%%
%% ENVIRONMENT VARIABLES
%%   PAPER_RUN_ID              auto-generated if empty
%%   PAPER_S09A2_RUN_ID        S09A2 run-dir name (default: latest *s09a2*)
%%   PAPER_S09C_MAX_JOBS       total candidates, must be even (default 8)
%%   S09C_GRID_MODE            pilot_7x7|debug_3x3|ccec_poly (default pilot_7x7)
%%   PAPER_S09C_CYCLE          debug_48h|cycle_7d|target_14d (default debug_48h)
%%   PAPER_BDS_FILE            BRDM almanac path override
%%   PAPER_S09C_PHASE9C0_DIR   phase9c0 materialization dir override
%%
%% KEY API (D-1 to D-5 confirmed)
%%   navperf.dop_timeseries(accLEO, accGNSS, grid_s, t_col, opts)
%%     grid_s: .lat/.lon rad, .alt m, Ngrid×1 col;  t_col: Nt×1 datetime UTC
%%   navperf.gnss_visibility(alm, grid_s, t_col, visOpts)
%%   navperf.load_gnss_almanac(file, "BDS")
%%   navperf.compute_peak_window_metrics(pdop, t_row, peak_cfg, bds_pdop, leo_acc)
%%   coverage.compute_access(constellation, grid_s, t_col, accOpts)
%%     → [accessTab, sky];  accessTab.visible [Ngrid×Nsat×Nt]
%%   validate.build_walker_delta(Ns,P,S,F, a,e,i_rad,argp_rad, epoch_utc)
%%   rnfc.enumerate_all(Ns, Np, Nd)          (D-6 pending: cell|struct handled)
%%   rnfc.params_to_constellation(params, orbit_common)
%%     orbit_common: .a .e .i .argp  (SI, rad)
%%   constellation.apply_global_offsets(c, dRAAN_deg, dM_deg)
%%
%% CORRECTIONS vs. original skeleton
%%   - grid is struct(.lat/.lon rad, .alt m), NOT a table
%%   - t_vec is Nt×1 column vector (dop_timeseries requirement)
%%   - pool CSVs are in phase9c0 dir, NOT s09a2 dir
%%   - accOpts has no .method field (not in coverage.compute_access)
%%   - visBDS computed once, shared across all candidates
%%   - leo_acc uses reshape(sum,2) to handle Nsat=1 edge case
%%   - enum_cache (handle Map) caches rnfc.enumerate_all per (Ns,Np,Nd)
%% ============================================================

repo_root = fileparts(fileparts(mfilename('fullpath')));
cd(repo_root);
run(fullfile(repo_root,'setup_paths.m'));
addpath(fullfile(repo_root,'scripts_paper'));

%% ════════════════════════════════════════════════════════════
%% BLOCK 0  Banner
%% ════════════════════════════════════════════════════════════
fprintf('\n============================================================\n');
fprintf(' S09C  CCEC DOP Executor  —  Path B\n');
fprintf(' Started: %s UTC\n', ...
    char(datetime('now','TimeZone','UTC','Format','yyyy-MM-dd HH:mm:ss')));
fprintf('============================================================\n\n');

%% ════════════════════════════════════════════════════════════
%% BLOCK 1  Parse environment variables
%% ════════════════════════════════════════════════════════════
run_id_raw    = strtrim(getenv('PAPER_RUN_ID'));
s09a2_hint    = strtrim(getenv('PAPER_S09A2_RUN_ID'));
p9c0_hint     = strtrim(getenv('PAPER_S09C_PHASE9C0_DIR'));
max_jobs      = local_env_int('PAPER_S09C_MAX_JOBS',  8);
grid_mode     = local_env_str('S09C_GRID_MODE',  'pilot_7x7');
cycle_name    = local_env_str('PAPER_S09C_CYCLE','debug_48h');

%% ── 遮挡角参数化（Phase C1 urban blockage 接口）─────────
S09C_EL_MASK_DEG = 10;   % default normal
env_el = strtrim(getenv('PAPER_S09C_EL_MASK'));
if ~isempty(env_el)
    S09C_EL_MASK_DEG = str2double(env_el);
    assert(isfinite(S09C_EL_MASK_DEG) && S09C_EL_MASK_DEG >= 0, ...
        '[S09C] Invalid PAPER_S09C_EL_MASK: ''%s''', env_el);
    fprintf('[S09C] 遮挡角从环境变量读取：el=%g°\n', S09C_EL_MASK_DEG);
end

assert(mod(max_jobs,2)==0, ...
    '[S09C] PAPER_S09C_MAX_JOBS must be even (balanced Walker+RNFC). Got %d.', max_jobs);
n_each = max_jobs / 2;

if isempty(run_id_raw)
    ts     = datetime('now','TimeZone','UTC','Format','yyyyMMdd''T''HHmmss''Z');
    run_id = sprintf('v29_s09c_ccec_%s', char(ts));
else
    run_id = run_id_raw;
end

fprintf(' run_id    : %s\n', run_id);
fprintf(' max_jobs  : %d  (%d Walker-LowCost + %d RNFC)\n', max_jobs, n_each, n_each);
fprintf(' grid_mode : %s\n', grid_mode);
fprintf(' cycle     : %s\n\n', cycle_name);

%% ════════════════════════════════════════════════════════════
%% BLOCK 2  Create output directory
%% ════════════════════════════════════════════════════════════
out_dir = fullfile('data','paper_results', run_id);
if ~exist(out_dir,'dir'), mkdir(out_dir); end
fprintf(' Output → %s\n\n', out_dir);

%% ════════════════════════════════════════════════════════════
%% BLOCK 3  Locate S09A2 results directory
%% ════════════════════════════════════════════════════════════
s09a2_dir = local_find_s09a2_dir(s09a2_hint);
fprintf(' S09A2 source : %s\n', s09a2_dir);

%% ════════════════════════════════════════════════════════════
%% BLOCK 4  Load geometry_prescreen_results.csv (pass_geometry only)
%% ════════════════════════════════════════════════════════════
prescreen_csv = fullfile(s09a2_dir, 'geometry_prescreen_results.csv');
assert(exist(prescreen_csv,'file')>0, ...
    '[S09C] geometry_prescreen_results.csv not found:\n  %s', prescreen_csv);

T_all = readtable(prescreen_csv, 'TextType','string');

if ismember('screen_status', T_all.Properties.VariableNames)
    T_pass = T_all(strcmpi(T_all.screen_status,'pass_geometry'), :);
else
    T_pass = T_all;
    warning('[S09C] screen_status column missing; assuming all rows passed.');
end
fprintf(' Geometry-pass candidates: %d\n', height(T_pass));

%% Normalise family string to uppercase for robust comparison
T_pass.family = upper(strtrim(T_pass.family));

%% ── 候选过滤（Phase C1/C2：指定设计或相位感知 job 表）────────────
env_job_table = strtrim(getenv('PAPER_S09C_JOB_TABLE'));
env_cid_filter = strtrim(getenv('PAPER_S09C_CANDIDATE_IDS'));
if ~isempty(env_job_table) && exist(env_job_table,'file')
    T_jobs = readtable(env_job_table, 'TextType','string');
    T_pass = local_select_phase_jobs(T_pass, T_jobs);
    fprintf('[S09C] JOB_TABLE 过滤：%d 个相位感知 job\n', height(T_pass));
elseif ~isempty(env_cid_filter)
    id_cell  = strtrim(strsplit(env_cid_filter, ','));
    id_cell  = id_cell(~cellfun('isempty', id_cell));
    n_before = height(T_pass);
    keep_mask = false(n_before, 1);
    for k_filt = 1:numel(id_cell)
        keep_mask = keep_mask | strcmpi(T_pass.candidate_id, id_cell{k_filt});
    end
    T_pass = T_pass(keep_mask, :);
    fprintf('[S09C] 候选过滤：%d → %d 行\n', n_before, height(T_pass));
    if height(T_pass) == 0
        error('[S09C] PAPER_S09C_CANDIDATE_IDS 过滤后为空，检查 ID 拼写');
    end
    [~, ia_cid] = unique(T_pass.candidate_id, 'stable');
    T_pass = T_pass(ia_cid, :);
    fprintf('[S09C] 候选去重：%d 个唯一 candidate_id\n', height(T_pass));
end

%% ════════════════════════════════════════════════════════════
%% BLOCK 5  Select balanced n_each Walker-LowCost + n_each RNFC
%% ════════════════════════════════════════════════════════════
if ~isempty(env_job_table) || ~isempty(env_cid_filter)
    T_sel  = T_pass;
    n_cand = height(T_sel);
    fprintf(' Selection mode: CANDIDATE_FILTER (%d jobs)\n', n_cand);
else
is_wlc  = strcmp(T_pass.family,'WALKER-LOWCOST') | strcmp(T_pass.family,'WALKER');
is_rnfc = strcmp(T_pass.family,'RNFC');

T_wlc  = T_pass(is_wlc,  :);
T_rnfc = T_pass(is_rnfc, :);

n_wlc_avail  = height(T_wlc);
n_rnfc_avail = height(T_rnfc);
n_balanced   = min(n_wlc_avail, n_rnfc_avail);
max_full     = 2 * n_balanced;

assert(height(T_wlc)  >= min(n_each, n_balanced), ...
    '[S09C] Need %d Walker-LowCost candidates; only %d available.', ...
    min(n_each, n_balanced), height(T_wlc));
assert(height(T_rnfc) >= min(n_each, n_balanced), ...
    '[S09C] Need %d RNFC candidates; only %d available.', ...
    min(n_each, n_balanced), height(T_rnfc));

if max_jobs >= max_full
    T_sel = [T_wlc; T_rnfc];
    fprintf(' Selection mode: FULL (%d Walker + %d RNFC = %d jobs)\n', ...
        n_wlc_avail, n_rnfc_avail, height(T_sel));
else
    T_sel = [T_wlc(1:n_each,:); T_rnfc(1:n_each,:)];
    fprintf(' Selection mode: SUBSET (%d per family)\n', n_each);
end
n_cand = height(T_sel);
end

fprintf('\n Selected %d candidates:\n', n_cand);
for k = 1:n_cand
    fprintf('   [%02d] %-48s  %s\n', k, ...
        char(T_sel.candidate_id(k)), char(T_sel.family(k)));
end
fprintf('\n');

%% ════════════════════════════════════════════════════════════
%% BLOCK 6  Locate + load phase9c0 pool CSVs
%% ════════════════════════════════════════════════════════════
p9c0_dir = local_find_phase9c0_dir(s09a2_dir, p9c0_hint);
fprintf(' Phase9c0 dir: %s\n', p9c0_dir);

[pool_wlc, pool_rnfc] = local_load_pools(p9c0_dir);
fprintf(' Walker pool: %d rows  |  RNFC pool: %d rows\n\n', ...
    height(pool_wlc), height(pool_rnfc));

%% ════════════════════════════════════════════════════════════
%% BLOCK 7  Build grid struct  (lat/lon in RADIANS, Ngrid×1 col)
%% ════════════════════════════════════════════════════════════
[grid_struct, grid_meta] = local_build_grid_struct(grid_mode); %#ok<ASGLU>
Ngrid = numel(grid_struct.lat);
fprintf(' Grid: %s — %d pts  lat[%.1f°,%.1f°]  lon[%.1f°,%.1f°]\n', ...
    grid_mode, Ngrid, ...
    rad2deg(min(grid_struct.lat)), rad2deg(max(grid_struct.lat)), ...
    rad2deg(min(grid_struct.lon)), rad2deg(max(grid_struct.lon)));

%% ════════════════════════════════════════════════════════════
%% BLOCK 8  Build time vector  (Nt×1 COLUMN, UTC)
%% ════════════════════════════════════════════════════════════
[t_vec, epoch_utc, dt_min, Nt] = local_build_time_vector(cycle_name);
fprintf(' Time : %s  %d epochs × %d min  start %s UTC\n\n', ...
    cycle_name, Nt, dt_min, char(epoch_utc));

%% ════════════════════════════════════════════════════════════
%% BLOCK 9  Peak window config  (BJT 07-09 / 17-19)
%% ════════════════════════════════════════════════════════════
peak_cfg.timezone  = 'Asia/Shanghai';
peak_cfg.intervals = {[7,9],[17,19]};
peak_cfg.all_day   = false;

%% Silence commute.peak_events non-standard return by pre-validating
%% D-10a: peak_events returns table (not logical vector); hour fallback IS valid.
%% D-9a confirmed: hour-comparison fallback is timezone-aware.
warning('off', 'compute_peak_window_metrics:peakEventsFmt');
warning('off', 'compute_peak_window_metrics:peakEventsFail');

%% ════════════════════════════════════════════════════════════
%% BLOCK 10  Load BDS-3 almanac  (canonical dedup chain)
%% ════════════════════════════════════════════════════════════
bds_file = local_find_bds_file();
fprintf(' BDS almanac: %s\n', bds_file);
alm_raw = navperf.load_gnss_almanac(bds_file, "BDS");
n_raw   = numel(alm_raw);
fprintf(' BDS raw RINEX records : %d\n', n_raw);

%% Step 1: select one record per PRN (closest epoch to sim start)
%%   D-7 confirmed: load_gnss_almanac returns all RINEX epochs.
%%   select_unique_almanac_records needs refTime to pick best epoch.
try
    [alm_step1, dedup_audit] = navperf.select_unique_almanac_records( ...
        alm_raw, epoch_utc);
    fprintf(' After select_unique (refTime=%s): %d records\n', ...
        char(epoch_utc), numel(alm_step1));
    clear dedup_audit
catch ME_su
    warning('[S09C:BDS] select_unique_almanac_records failed (%s). Using fallback.', ...
        ME_su.message);
    alm_step1 = local_dedup_almanac(alm_raw, n_raw);
    fprintf(' Fallback dedup: %d records\n', numel(alm_step1));
end

%% Step 2: keep BDS-3 PRNs only (C19+; removes BDS-2 GEO/IGSO)
%%   BDS-2 PRNs C01-C14 include GEO sats that are permanently visible
%%   over China, artificially suppressing BDS PDOP to ~1.2 (should be ~1.8).
%%   D-9c will confirm exact PRN boundary.
alm = local_filter_bds3(alm_step1);
n_bds3 = numel(alm);
n_removed = numel(alm_step1) - n_bds3;
fprintf(' BDS-3 filter: %d → %d (removed %d BDS-2/other)\n', ...
    numel(alm_step1), n_bds3, n_removed);

nBds = numel(alm);
fprintf(' BDS sats (final): %d  (expect 44–46 for BDS-3)\n', nBds);
if nBds > 60
    error(['[S09C:BDS] %d records after full dedup chain (expect ~45).\n' ...
           'Aborting: check select_unique_almanac_records and filter_bds3.\n' ...
           'Set PAPER_BDS_FILE to a valid BDS-3-only almanac.'], nBds);
end
fprintf('\n');

%% ════════════════════════════════════════════════════════════
%% BLOCK 11  Compute BDS-3 visibility  (shared across all candidates)
%% ════════════════════════════════════════════════════════════
fprintf(' Computing BDS-3 visibility...\n');
visOpts.min_elevation_deg = S09C_EL_MASK_DEG;
visOpts.store_sat_ecef    = true;

t0 = tic;
visBDS = navperf.gnss_visibility(alm, grid_struct, t_vec, visOpts);
fprintf('   done in %.1f s\n\n', toc(t0));

%% ════════════════════════════════════════════════════════════
%% BLOCK 12  BDS-only baseline PDOP  (LEO absent = accEmpty)
%% ════════════════════════════════════════════════════════════
fprintf(' Computing BDS-only baseline PDOP...\n');

accEmpty = struct( ...
    'visible',   false(Ngrid, 0, Nt), ...
    'elevation', nan(Ngrid, 0, Nt, 'single'), ...
    't_arr',     t_vec, ...
    'meta',      struct('sat_ecef', zeros(3, 0, Nt, 'single')));

dopBdsOpts = struct( ...
    'system_id_LEO',    strings(0,1), ...
    'system_id_GNSS',   repmat("BDS", nBds, 1), ...
    'clock_per_system', true, ...
    'frame',            "ENU", ...
    'use_parallel',     false);

t0 = tic;
dopBDS   = navperf.dop_timeseries(accEmpty, visBDS, grid_struct, t_vec, dopBdsOpts);
bds_pdop = double(dopBDS.PDOP);   % [Ngrid × Nt], Inf = no fix
fprintf('   done in %.1f s  |  BDS PDOP median = %.3f\n\n', ...
    toc(t0), median(bds_pdop(isfinite(bds_pdop))));

%% ════════════════════════════════════════════════════════════
%% BLOCK 13  Main candidate loop
%% ════════════════════════════════════════════════════════════
results    = cell(n_cand, 1);
pdop_store = struct();
enum_cache = containers.Map('KeyType','char','ValueType','any');

t_camp = tic;

for k = 1:n_cand

    row    = T_sel(k,:);
    cid    = char(row.candidate_id);
    family = char(row.family);
    Ns_k   = local_num(row,'Ns', NaN);
    Np_k   = local_num(row,'Np', 44);
    Nd_k   = local_num(row,'Nd',  3);

    fprintf('[%02d/%02d] %s  (%s)\n', k, n_cand, cid, family);
    t_cand = tic;

    %% ── 13a  Reconstruct constellation ──────────────────────
    try
        if strcmp(family,'RNFC')
            cLeo = local_reconstruct_rnfc(row, pool_rnfc, epoch_utc, enum_cache);
        else
            cLeo = local_reconstruct_walker(row, pool_wlc, epoch_utc);
        end
        n_built = local_count_sats(cLeo);
        fprintf('   reconstruct    OK  (%d sats)\n', n_built);
    catch ME
        fprintf('   reconstruct    FAIL: %s\n', ME.message);
        results{k} = local_fail_result(cid, family, grid_mode, row, ...
            'reconstruct_error', ME.message);
        continue
    end

    %% ── 13b  LEO access ─────────────────────────────────────
    try
        accOpts_k = struct( ...
            'min_elevation_deg',     S09C_EL_MASK_DEG, ...
            'sensor_half_angle_deg', 60.0, ...
            'use_RGT_periodicity',   true, ...
            'Np',                    Np_k, ...
            'Nd',                    Nd_k, ...
            'store_sat_ecef',        true);
        [accK, ~] = coverage.compute_access(cLeo, grid_struct, t_vec, accOpts_k);
        fprintf('   compute_access  OK\n');
    catch ME
        fprintf('   compute_access  FAIL: %s\n', ME.message);
        results{k} = local_fail_result(cid, family, grid_mode, row, ...
            'access_error', ME.message);
        continue
    end

    %% ── 13c  Hybrid (LEO+BDS-3) PDOP ────────────────────────
    try
        dopHybOpts = struct( ...
            'system_id_LEO',    repmat("LEO", Ns_k, 1), ...
            'system_id_GNSS',   repmat("BDS", nBds, 1), ...
            'clock_per_system', true, ...
            'frame',            "ENU", ...
            'use_parallel',     false);

        dopTab_k = navperf.dop_timeseries(accK, visBDS, grid_struct, t_vec, dopHybOpts);
        pdop_k   = double(dopTab_k.PDOP);   % [Ngrid × Nt]
        fin_frac = 100 * sum(isfinite(pdop_k(:))) / numel(pdop_k);
        fprintf('   dop_timeseries  OK  (finite=%.1f%%)\n', fin_frac);
    catch ME
        fprintf('   dop_timeseries  FAIL: %s\n', ME.message);
        results{k} = local_fail_result(cid, family, grid_mode, row, ...
            'dop_error', ME.message);
        continue
    end

    %% ── 13d  LEO visibility count matrices ──────────────────
    %  reshape avoids squeeze dim-drop when Nsat=1
    leo_acc_k = local_extract_leo_acc(accK, Ngrid, Nt);

    %% ── 13e  Peak-window metrics ─────────────────────────────
    %  t_vec is Nt×1 col; compute_peak_window_metrics accepts any vector
    metrics_k = navperf.compute_peak_window_metrics( ...
        pdop_k, t_vec, peak_cfg, bds_pdop, leo_acc_k);

    %% ── 13f  Store ───────────────────────────────────────────
    safe_name  = matlab.lang.makeValidName(cid);
    pdop_store.(safe_name) = single(pdop_k);   % single → ~50 % memory saving

    results{k} = struct( ...
        'candidate_id',    cid, ...
        'family',          family, ...
        'environment',     'normal', ...
        'grid_mode',       grid_mode, ...
        'raan_offset_deg', local_num(row,'raan_offset_deg',         0), ...
        'ma_offset_deg',   local_num(row,'mean_anomaly_offset_deg',  0), ...
        'n_sats',          Ns_k, ...
        'error',           '', ...
        'metrics',         metrics_k);

    fprintf('   PDOP_med=%.3f  p95=%.3f  avail3=%.1f%%  (%.1f s)\n\n', ...
        metrics_k.PDOP_median, metrics_k.PDOP_p95, ...
        metrics_k.availability_PDOP3 * 100, toc(t_cand));
end

fprintf(' Loop done: %.1f s total  (%.1f s avg/candidate)\n\n', ...
    toc(t_camp), toc(t_camp)/n_cand);

%% ════════════════════════════════════════════════════════════
%% BLOCK 14  BDS baseline metrics (no LEO contribution)
%% ════════════════════════════════════════════════════════════
bds_m = navperf.compute_peak_window_metrics(bds_pdop, t_vec, peak_cfg);
bds_baseline = struct( ...
    'candidate_id', 'BDS_only_baseline', ...
    'family',       'BDS', ...
    'environment',  'normal', ...
    'error',        '', ...
    'metrics',      bds_m);

fprintf(' BDS baseline: PDOP_med=%.3f  p95=%.3f  avail3=%.1f%%\n\n', ...
    bds_m.PDOP_median, bds_m.PDOP_p95, bds_m.availability_PDOP3*100);

%% ════════════════════════════════════════════════════════════
%% BLOCK 15  Write pdop_full_matrix.mat
%% ════════════════════════════════════════════════════════════
mat_path = fullfile(out_dir,'pdop_full_matrix.mat');
pdop          = pdop_store;                      %#ok<NASGU>
bds_pdop_mat  = single(bds_pdop);               %#ok<NASGU>
t_arr_utc     = t_vec;                           %#ok<NASGU>
grid_deg_info = struct( ...                      %#ok<NASGU>
    'lat_deg', rad2deg(grid_struct.lat), ...
    'lon_deg', rad2deg(grid_struct.lon));
save(mat_path, 'pdop','bds_pdop_mat','t_arr_utc','grid_deg_info', '-v7.3');
fprintf(' Saved: pdop_full_matrix.mat\n');

%% ════════════════════════════════════════════════════════════
%% BLOCK 16b  DOP ranking tables  (Phase B.2)
%% ════════════════════════════════════════════════════════════
[rank_meta, rank_paths] = local_write_dop_rankings(results, bds_m, out_dir);
fprintf(' Saved: %s\n', rank_paths.all_csv);
fprintf(' Saved: %s\n', rank_paths.top_rnfc_csv);
fprintf(' Saved: %s\n', rank_paths.top_wlc_csv);
fprintf(' Saved: %s\n', rank_paths.summary_json);

%% ════════════════════════════════════════════════════════════
%% BLOCK 16  Write campaign_summary.json
%% ════════════════════════════════════════════════════════════
summary.run_id       = run_id;
summary.script       = 'S09C_ccec_dop_executor';
summary.result_level = 'pilot_diagnostic';
summary.official     = false;
summary.grid_mode    = grid_mode;
summary.cycle        = cycle_name;
summary.environment  = 'normal';
summary.n_candidates = n_cand;
summary.n_grid_pts   = Ngrid;
summary.n_epochs     = Nt;
summary.peak_cfg     = peak_cfg;
summary.bds_baseline = bds_baseline;
summary.candidates   = results;
summary.ranking      = rank_meta;

summary_path = fullfile(out_dir,'campaign_summary.json');
fid = fopen(summary_path,'w','n','UTF-8');
fprintf(fid,'%s', jsonencode(summary,'PrettyPrint',true));
fclose(fid);
fprintf(' Saved: campaign_summary.json\n');

%% ════════════════════════════════════════════════════════════
%% BLOCK 17  Write result_manifest.json
%% ════════════════════════════════════════════════════════════
mf.run_id             = run_id;
mf.script             = 'S09C_ccec_dop_executor';
mf.result_level       = 'pilot_diagnostic';
mf.official           = false;
mf.publication_grade  = false;
mf.dop_computed       = true;
mf.pdop_computed      = true;
mf.grid_id            = grid_mode;
mf.grid_n_pts         = Ngrid;
mf.cycle              = cycle_name;
mf.n_epochs           = Nt;
mf.dt_min             = dt_min;
mf.environment        = 'normal';
mf.elevation_mask_deg = S09C_EL_MASK_DEG;
mf.n_candidates       = n_cand;
n_walker_done = sum(cellfun(@(r) contains(upper(string(r.family)), 'WALKER'), results));
n_rnfc_done   = sum(cellfun(@(r) strcmpi(string(r.family), 'RNFC'), results));
mf.n_walker           = n_walker_done;
mf.n_rnfc             = n_rnfc_done;
mf.s09a2_source_dir   = s09a2_dir;
mf.phase9c0_dir       = p9c0_dir;
mf.bds_almanac        = bds_file;
mf.n_bds_sats         = nBds;
mf.ranking            = rank_meta;
mf.timestamp_utc      = char(datetime('now','TimeZone','UTC', ...
    'Format','yyyy-MM-dd''T''HH:mm:ss''Z'));

mf_path = fullfile(out_dir,'result_manifest.json');
fid = fopen(mf_path,'w','n','UTF-8');
fprintf(fid,'%s', jsonencode(mf,'PrettyPrint',true));
fclose(fid);
fprintf(' Saved: result_manifest.json\n');

fprintf('\n============================================================\n');
if n_cand >= 200
    fprintf(' S09C Phase B.2 complete.\n');
else
    fprintf(' S09C Phase B.1 complete.\n');
end
fprintf(' run_id : %s\n', run_id);
fprintf(' output : %s\n', out_dir);
fprintf('============================================================\n\n');

%% ── 写出 last_run 标记（供外部脚本定位输出目录）───────────────────
try
    lrf_path = fullfile('data','paper_results','last_run.txt');
    fid_lrf  = fopen(lrf_path,'w');
    if fid_lrf > 0
        fprintf(fid_lrf,'%s\n', run_id);
        fclose(fid_lrf);
        fprintf('[S09C] last_run.txt → %s\n', run_id);
    end
catch ME_lrf
    warning('[S09C] last_run.txt 写出失败：%s', ME_lrf.message);
end

%% ════════════════════════════════════════════════════════════
%%  LOCAL FUNCTIONS
%% ════════════════════════════════════════════════════════════

%% ── Select prescreen rows matching phase-aware job table ────
function T_out = local_select_phase_jobs(T_pass, T_jobs)
rows = {};
for k = 1:height(T_jobs)
    cid  = string(T_jobs.candidate_id(k));
    raan = local_num_row(T_jobs(k,:), 'raan_offset_deg', NaN);
    ma   = local_num_row(T_jobs(k,:), 'ma_offset_deg', NaN);
    if isnan(ma)
        ma = local_num_row(T_jobs(k,:), 'mean_anomaly_offset_deg', NaN);
    end
    raan_p = local_num_col(T_pass, 'raan_offset_deg');
    ma_col = 'mean_anomaly_offset_deg';
    if ~any(strcmp(T_pass.Properties.VariableNames, ma_col))
        ma_col = 'ma_offset_deg';
    end
    ma_p = local_num_col(T_pass, ma_col);
    mask = strcmp(string(T_pass.candidate_id), cid) ...
        & abs(raan_p - raan) < 1e-6 & abs(ma_p - ma) < 1e-6;
    if ~any(mask)
        error('[S09C] JOB_TABLE job %d (%s RAAN=%g MA=%g) not in prescreen', ...
            k, cid, raan, ma);
    end
    rows{end+1} = T_pass(find(mask, 1, 'first'), :); %#ok<AGROW>
end
T_out = vertcat(rows{:});
end

function v = local_num_row(row, name, default_val)
if ~ismember(name, row.Properties.VariableNames)
    v = default_val; return;
end
raw = row.(name);
if isnumeric(raw), v = double(raw); else, v = str2double(string(raw)); end
if isnan(v), v = default_val; end
end

function v = local_num_col(T, name)
raw = T.(name);
if isnumeric(raw), v = double(raw); else, v = str2double(string(raw)); end
end

%% ── Locate S09A2 run directory ──────────────────────────────
function d = local_find_s09a2_dir(hint)
if ~isempty(hint)
    d = fullfile('data','paper_results', hint);
    assert(exist(d,'dir')>0, '[S09C] PAPER_S09A2_RUN_ID dir not found:\n  %s', d);
    return
end
candidates = [dir('data/paper_results/*s09a2*'); ...
              dir('data/paper_results/*geometry_prescreen*')];
assert(~isempty(candidates), ...
    '[S09C] No S09A2 run directory found in data/paper_results/');
[~,ix] = max([candidates.datenum]);
d = fullfile('data','paper_results', candidates(ix).name);
end

%% ── Locate phase9c0 materialization directory ───────────────
function d = local_find_phase9c0_dir(s09a2_dir, hint)
%  Priority: (1) env override, (2) S09A2 manifest link, (3) auto-search
if ~isempty(hint)
    assert(exist(hint,'dir')>0, ...
        '[S09C] PAPER_S09C_PHASE9C0_DIR not found:\n  %s', hint);
    d = hint; return
end

%  Try S09A2 manifest → source_phase9c0_run_id
mf_path = fullfile(s09a2_dir,'result_manifest.json');
if exist(mf_path,'file')
    try
        mf = jsondecode(fileread(mf_path));
        for fn = {'source_phase9c0_run_id','phase9c0_run_id','source_candidate_catalog'}
            if isfield(mf, fn{1})
                cand = fullfile('data','paper_results', char(mf.(fn{1})));
                if exist(cand,'dir'), d = cand; return; end
            end
        end
    catch; end   % ignore parse errors, fall through
end

%  Auto-search for directory containing pool CSVs
for pat = {'*s09c0*','*phase9c0*','*materialization*'}
    found = dir(fullfile('data','paper_results', pat{1}));
    for di = 1:numel(found)
        p = fullfile('data','paper_results', found(di).name);
        if exist(fullfile(p,'phase9c0_rnfc_candidate_pool.csv'),'file') || ...
           exist(fullfile(p,'phase9c0_walker_candidate_pool.csv'),'file')
            d = p; return
        end
    end
end

error('[S09C] Cannot locate phase9c0 materialization directory.\n%s', ...
    'Set PAPER_S09C_PHASE9C0_DIR or verify data/paper_results/ structure.');
end

%% ── Load Walker + RNFC pool CSVs ────────────────────────────
function [pool_wlc, pool_rnfc] = local_load_pools(p9c0_dir)
wlc_f  = fullfile(p9c0_dir,'phase9c0_walker_candidate_pool.csv');
rnfc_f = fullfile(p9c0_dir,'phase9c0_rnfc_candidate_pool.csv');
assert(exist(wlc_f, 'file')>0, '[S09C] Walker pool not found:\n  %s', wlc_f);
assert(exist(rnfc_f,'file')>0, '[S09C] RNFC pool not found:\n  %s',   rnfc_f);

pool_wlc  = readtable(wlc_f,  'TextType','string');
pool_rnfc = readtable(rnfc_f, 'TextType','string');

%  Convert candidate_id to cellstr for strcmp lookups
pool_wlc.candidate_id  = cellstr(pool_wlc.candidate_id);
pool_rnfc.candidate_id = cellstr(pool_rnfc.candidate_id);
end

%% ── Build grid struct (lat/lon in RADIANS, Ngrid×1) ─────────
function [gs, meta] = local_build_grid_struct(grid_mode)
switch lower(grid_mode)
    case 'pilot_7x7'
        lats = linspace(18, 50, 7);
        lons = linspace(95,125, 7);
        meta = struct('type','latlon_rect','n_lat',7,'n_lon',7);

    case 'debug_3x3'
        lats = linspace(22, 40, 3);
        lons = linspace(110,122, 3);
        meta = struct('type','latlon_rect','n_lat',3,'n_lon',3);

    case 'ccec_poly'
        try
            region = coverage.load_region('China_Coastal_Corridor');
            tbl    = coverage.make_grid(region, 2.0, 2.0, 'latlon');
            gs.lat = tbl.lat(:);   % already rad from coverage.make_grid
            gs.lon = tbl.lon(:);   % Fix-P0-2: removed erroneous deg2rad
            gs.alt = zeros(numel(gs.lat),1);
            meta   = struct('type','polygon_filtered','spacing_deg',2.0);
            return
        catch ME
            warning('[S09C] ccec_poly failed (%s); using pilot_7x7.', ME.message);
            [gs,meta] = local_build_grid_struct('pilot_7x7');
            return
        end

    otherwise
        error('[S09C] Unknown S09C_GRID_MODE: ''%s''. Valid: pilot_7x7, debug_3x3, ccec_poly.', ...
            grid_mode);
end

%  Rectangular grid (pilot_7x7 / debug_3x3)
[LON, LAT] = meshgrid(lons, lats);   % lons→cols, lats→rows
gs.lat = deg2rad(LAT(:));            % Ngrid×1 col, radians
gs.lon = deg2rad(LON(:));            % Ngrid×1 col, radians
gs.alt = zeros(numel(gs.lat), 1);    % Ngrid×1 col, metres (sea level)
end

%% ── Build time vector (Nt×1 COLUMN, UTC) ────────────────────
function [t_vec, epoch_utc, dt_min, Nt] = local_build_time_vector(cycle_name)
epoch_utc = datetime(2025,5,5,0,0,0,'TimeZone','UTC');  % matches S09A2
dt_min    = 10;   % 10-min cadence (matches S09A2 design)

switch lower(cycle_name)
    case 'debug_48h',  Nt =  288;   %  48 h × 6 epochs/h
    case 'cycle_7d',   Nt = 1008;   %   7 d × 144/d
    case 'target_14d', Nt = 2016;   %  14 d × 144/d
    otherwise
        warning('[S09C] Unknown PAPER_S09C_CYCLE ''%s''; using debug_48h.', cycle_name);
        Nt = 288;
end

t_vec = (epoch_utc + minutes((0:Nt-1)*dt_min))';  % Nt×1 col (dop_timeseries req.)
end

%% ── Locate BDS BRDM almanac file ────────────────────────────
function f = local_find_bds_file()
ov = strtrim(getenv('PAPER_BDS_FILE'));
if ~isempty(ov) && exist(ov,'file'), f = ov; return; end

files = dir(fullfile('data','gnss_almanac','BRDM*.rnx'));
if isempty(files)
    files = dir(fullfile('data','gnss_almanac','*.rnx'));
end
assert(~isempty(files), ...
    '[S09C] No BRDM*.rnx in data/gnss_almanac/. Set PAPER_BDS_FILE.');
[~,ix] = max([files.datenum]);
f = fullfile(files(ix).folder, files(ix).name);
end

%% ── Reconstruct Walker-Delta constellation ──────────────────
function c = local_reconstruct_walker(row, pool_wlc, epoch_utc)
cid = char(row.candidate_id);

pmask = strcmp(pool_wlc.candidate_id, cid);
assert(sum(pmask)==1, ...
    '[S09C:Walker] Expected 1 pool row for %s; found %d.', cid, sum(pmask));
p = pool_wlc(pmask,:);

Ns   = local_num(row,'Ns',  NaN);
P    = local_num(row,'P',   NaN);
S    = local_num(row,'S',   NaN);
F    = local_num(row,'F',   NaN);
a    = double(p.semi_major_axis_m_reference);
e    = double(p.ecc);
i_r  = deg2rad(double(p.inclination_deg));
w_r  = deg2rad(double(p.argp_deg));

assert(~any(isnan([Ns P S F a e i_r w_r])), ...
    '[S09C:Walker] NaN in orbital params for %s.', cid);

raan_off = local_num(row,'raan_offset_deg',         0);
ma_off   = local_num(row,'mean_anomaly_offset_deg',  0);

c = validate.build_walker_delta(Ns, P, S, F, a, e, i_r, w_r, epoch_utc);
c = constellation.apply_global_offsets(c, raan_off, ma_off);
end

%% ── Reconstruct RNFC constellation ─────────────────────────
function c = local_reconstruct_rnfc(row, pool_rnfc, epoch_utc, enum_cache)
cid = char(row.candidate_id);
Ns  = local_num(row,'Ns', NaN);
Np  = local_num(row,'Np', NaN);
Nd  = local_num(row,'Nd', NaN);

pmask = strcmp(pool_rnfc.candidate_id, cid);
assert(sum(pmask)==1, ...
    '[S09C:RNFC] Expected 1 pool row for %s; found %d.', cid, sum(pmask));
p = pool_rnfc(pmask,:);

rnfc_idx = double(p.rnfc_candidate_index);
a   = double(p.semi_major_axis_m);
e   = double(p.ecc);
i_r = deg2rad(double(p.inclination_deg));
w_r = deg2rad(double(p.argp_deg));

assert(~any(isnan([Ns Np Nd rnfc_idx a e i_r w_r])), ...
    '[S09C:RNFC] NaN in orbital params for %s.', cid);

%  Cache enumerate_all per (Ns,Np,Nd) — Map is handle, mutates in place
cache_key = sprintf('%d_%d_%d', Ns, Np, Nd);
if isKey(enum_cache, cache_key)
    const_set = enum_cache(cache_key);
else
    const_set = rnfc.enumerate_all(Ns, [Np, Nd], 'deduplicate', true, 'verbose', false);
    enum_cache(cache_key) = const_set;
end

%  Extract by rnfc_candidate_index (D-6 pending: handle cell or struct array)
N_set = numel(const_set);
assert(rnfc_idx >= 1 && rnfc_idx <= N_set, ...
    '[S09C:RNFC] rnfc_candidate_index=%d out of range [1,%d] for %s', ...
    rnfc_idx, N_set, cid);

if iscell(const_set)
    params_k = const_set{rnfc_idx};
else
    params_k = const_set(rnfc_idx);
end

orbit_common = struct('a',a, 'e',e, 'i',i_r, 'argp',w_r);
c = rnfc.params_to_constellation(params_k, orbit_common);
c.epoch_utc = epoch_utc;

raan_off = local_num(row,'raan_offset_deg',         0);
ma_off   = local_num(row,'mean_anomaly_offset_deg',  0);
c = constellation.apply_global_offsets(c, raan_off, ma_off);
end

%% ── Extract LEO visibility count matrices ───────────────────
function la = local_extract_leo_acc(accK, Ngrid, Nt)
%  accK.visible:   [Ngrid × Nsat × Nt] logical
%  accK.elevation: [Ngrid × Nsat × Nt] single (radians; NaN when invisible)
vis3  = accK.visible;
elev3 = double(accK.elevation);
elev3(~vis3) = 0;   % guard against stray elevation values for dark sats
elevDeg3 = rad2deg(elev3);        % 转为度，避免单位混淆

%  reshape avoids squeeze dim-drop when Nsat == 1
la.n_visible  = reshape(sum(vis3,                    2), Ngrid, Nt);
la.n_above_45 = reshape(sum(vis3 & elevDeg3 > 45,    2), Ngrid, Nt);
la.n_above_60 = reshape(sum(vis3 & elevDeg3 > 60,    2), Ngrid, Nt);
% Fix-P0-1: elevation was rad, must compare with degree threshold
% Reference: s09_environmental_performance_eval.m L116-118
end

%% ── Count satellites in constellation struct ────────────────
function n = local_count_sats(c)
if     isfield(c,'sats'), n = numel(c.sats);
elseif isfield(c,'Ns'),   n = c.Ns;
else,                     n = NaN;
end
end

%% ── Safely read a numeric scalar from a table row ───────────
function v = local_num(row, colname, default_val)
if ~ismember(colname, row.Properties.VariableNames)
    v = default_val; return
end
raw = row.(colname);
if isnumeric(raw)
    v = double(raw);
else
    v = str2double(string(raw));
end
if isnan(v), v = default_val; end
end

%% ── NaN result struct for failed candidates ─────────────────
function r = local_fail_result(cid, family, grid_mode, row, err_type, err_msg)
nan_m = struct( ...
    'PDOP_median',        NaN, 'PDOP_p95',           NaN, ...
    'PDOP_p99',           NaN, 'availability_PDOP3', NaN, ...
    'availability_PDOP6', NaN, 'outage_rate_PDOP3',  NaN, ...
    'outage_rate_PDOP6',  NaN, 'dPDOP_median_pct',   NaN, ...
    'dPDOP_p95_pct',      NaN, 'leo_vis_mean',        NaN, ...
    'leo_vis_above_45',   NaN, 'leo_vis_above_60',    NaN, ...
    'n_peak_epochs',      0,   'n_grid_pts',          NaN, ...
    'peak_fraction',      NaN);
r = struct( ...
    'candidate_id',    cid, ...
    'family',          family, ...
    'environment',     'normal', ...
    'grid_mode',       grid_mode, ...
    'raan_offset_deg', local_num(row,'raan_offset_deg',        0), ...
    'ma_offset_deg',   local_num(row,'mean_anomaly_offset_deg', 0), ...
    'n_sats',          local_num(row,'Ns', NaN), ...
    'error',           sprintf('%s: %s', err_type, err_msg), ...
    'metrics',         nan_m);
end

%% ── Read integer from env var ───────────────────────────────
function v = local_env_int(name, default_val)
s = strtrim(getenv(name));
if isempty(s), v = default_val; return; end
v = round(str2double(s));
assert(~isnan(v),'[S09C] Invalid integer in env %s: ''%s''', name, s);
end

%% ── Read string from env var ────────────────────────────────
function v = local_env_str(name, default_val)
s = strtrim(getenv(name));
if isempty(s), v = default_val; else, v = s; end
end

%% ── Manual BDS almanac PRN dedup fallback ───────────────────────────
function alm_out = local_dedup_almanac(alm_in, n_raw)
%LOCAL_DEDUP_ALMANAC  Keep first record per satellite PRN.
%  Fallback when navperf.select_unique_almanac_records is unavailable.
%  Tries field names: prn, sat_id, svid, PRN, satid, sv.

prn_fields = {'prn','sat_id','svid','PRN','satid','sv'};

%  Pass 1: numeric PRN
for fci = 1:numel(prn_fields)
    fn = prn_fields{fci};
    if isfield(alm_in, fn)
        try
            v = arrayfun(@(x) double(x.(fn)), alm_in);
            if numel(v) == n_raw && ~all(isnan(v))
                [~, ia] = unique(v, 'stable');
                alm_out = alm_in(ia);
                fprintf('   manual dedup (numeric ''%s''): %d → %d\n', ...
                    fn, n_raw, numel(alm_out));
                return
            end
        catch; end
    end
end

%  Pass 2: string PRN (e.g. 'C01','C02')
for fci = 1:numel(prn_fields)
    fn = prn_fields{fci};
    if isfield(alm_in, fn)
        try
            v = arrayfun(@(x) string(x.(fn)), alm_in);
            if numel(v) == n_raw
                [~, ia] = unique(v, 'stable');
                alm_out = alm_in(ia);
                fprintf('   manual dedup (string ''%s''): %d → %d\n', ...
                    fn, n_raw, numel(alm_out));
                return
            end
        catch; end
    end
end

%  Cannot dedup
warning('[S09C:BDS:dedup] No recognizable PRN field found; keeping all %d records.', n_raw);
alm_out = alm_in;
end

%% ── BDS-3 PRN filter (keep C19+, remove BDS-2 GEO/IGSO/MEO) ────────
function alm_out = local_filter_bds3(alm_in)
%LOCAL_FILTER_BDS3  Keep only BDS-3 satellites (PRN >= 19).
%  BDS-2 PRNs C01-C14 include GEO sats that dominate China geometry.
%  BDS-3 operational range: C19-C61 (MEO + 3 IGSO + 2 GEO as of 2024).
%  Note: some sources list BDS-3 GEO as C59-C60; keeping them is conservative.

%  First try navperf.filter_bds3_prn if available (D-9b)
try
    alm_out = navperf.filter_bds3_prn(alm_in);
    return
catch
    % not available; use manual PRN threshold
end

%  Manual: extract numeric PRN, keep >= 19
prn_fields = {'prn','sat_id','svid','PRN','satid'};
prn_vec = nan(numel(alm_in), 1);
used_field = '';

for fci = 1:numel(prn_fields)
    fn = prn_fields{fci};
    if isfield(alm_in, fn)
        try
            v = arrayfun(@(x) double(x.(fn)), alm_in);
            if ~all(isnan(v))
                prn_vec = v;
                used_field = fn;
                break
            end
        catch; end
    end
end

if isempty(used_field)
    warning('[S09C:BDS3filter] No PRN field found; cannot filter BDS-2. Keeping all.');
    alm_out = alm_in;
    return
end

mask    = prn_vec >= 19;
alm_out = alm_in(mask);
fprintf('   local_filter_bds3 (field=''%s''): PRN>=19 keeps %d/%d sats\n', ...
    used_field, sum(mask), numel(alm_in));
end

%% ── Write DOP ranking CSV/JSON (Phase B.2) ──────────────────────────
function [meta, paths] = local_write_dop_rankings(results, bds_m, out_dir)
%LOCAL_WRITE_DOP_RANKINGS  Rank hybrid candidates by peak-window DOP gain.
%  Sort key: dPDOP_median_pct descending (higher = more LEO improvement).
%  Tie-break: PDOP_median ascending (lower hybrid PDOP wins).

bds_med = bds_m.PDOP_median;
n_res   = numel(results);
rank    = 1;
rows    = cell(n_res, 23);

for k = 1:n_res
    r = results{k};
    if ~isstruct(r) || ~isfield(r, 'metrics')
        continue
    end
    m = r.metrics;
    gain = m.dPDOP_median_pct;
    if isempty(gain) || isnan(gain)
        if isfinite(bds_med) && isfinite(m.PDOP_median) && bds_med > 0
            gain = (bds_med - m.PDOP_median) / bds_med * 100;
        else
            gain = NaN;
        end
    end
    err_str = '';
    if isfield(r, 'error'), err_str = char(string(r.error)); end
    rows{rank, 1}  = k;
    rows{rank, 2}  = char(string(r.candidate_id));
    rows{rank, 3}  = char(string(r.family));
    rows{rank, 4}  = local_num_struct(r, 'raan_offset_deg', NaN);
    rows{rank, 5}  = local_num_struct(r, 'ma_offset_deg', NaN);
    rows{rank, 6}  = m.PDOP_median;
    rows{rank, 7}  = m.PDOP_p95;
    rows{rank, 8}  = m.availability_PDOP3;
    rows{rank, 9}  = m.leo_vis_mean;
    rows{rank, 10} = gain;
    rows{rank, 11} = err_str;
    % Fix-P0-3: 扩展 ranking CSV 字段
    if isfield(m, 'dPDOP_p95_pct')
        rows{rank, 12} = m.dPDOP_p95_pct;
    else
        rows{rank, 12} = NaN;
    end
    if isfield(m, 'dPDOP_p99_pct')
        rows{rank, 13} = m.dPDOP_p99_pct;
    else
        rows{rank, 13} = NaN;
    end
    if isfield(m, 'leo_vis_above_45')
        rows{rank, 14} = m.leo_vis_above_45;
    else
        rows{rank, 14} = NaN;
    end
    if isfield(m, 'leo_vis_above_60')
        rows{rank, 15} = m.leo_vis_above_60;
    else
        rows{rank, 15} = NaN;
    end
    % C3-C: morning/evening split metrics
    for fi = 1:4
        fn = {'morning_pdop_median','morning_pdop_p95','evening_pdop_median','evening_pdop_p95'};
        if isfield(m, fn{fi})
            rows{rank, 15+fi} = m.(fn{fi});
        else
            rows{rank, 15+fi} = NaN;
        end
    end
    % C4-B: morning/evening dPDOP gain
    for fi = 1:4
        fn = {'bds_morning_pdop_median','bds_evening_pdop_median', ...
              'morning_dPDOP_gain_pct','evening_dPDOP_gain_pct'};
        if isfield(m, fn{fi})
            rows{rank, 19+fi} = m.(fn{fi});
        else
            rows{rank, 19+fi} = NaN;
        end
    end
    rank = rank + 1;
end
rows = rows(1:rank-1, :);

T = cell2table(rows, 'VariableNames', { ...
    'job_index', 'candidate_id', 'family', 'raan_offset_deg', 'ma_offset_deg', ...
    'PDOP_median', 'PDOP_p95', 'availability_PDOP3', 'leo_vis_mean', ...
    'dPDOP_median_pct', 'error', ...
    'dPDOP_p95_pct', 'dPDOP_p99_pct', 'leo_vis_above_45', 'leo_vis_above_60', ...
    'morning_pdop_median', 'morning_pdop_p95', 'evening_pdop_median', 'evening_pdop_p95', ...
    'bds_morning_pdop_median', 'bds_evening_pdop_median', ...
    'morning_dPDOP_gain_pct', 'evening_dPDOP_gain_pct'});

ok = cellfun(@(e) isempty(e), T.error);
T_ok = T(ok, :);
T_ok = sortrows(T_ok, {'dPDOP_median_pct', 'PDOP_median'}, {'descend', 'ascend'});
T_ok.rank = (1:height(T_ok))';

paths.all_csv     = fullfile(out_dir, 'dop_ranking_all.csv');
paths.top_rnfc_csv = fullfile(out_dir, 'dop_ranking_top_rnfc.csv');
paths.top_wlc_csv  = fullfile(out_dir, 'dop_ranking_top_walker.csv');
paths.summary_json = fullfile(out_dir, 'dop_ranking_summary.json');

writetable(T_ok, paths.all_csv);

is_rnfc = strcmpi(string(T_ok.family), 'RNFC');
is_wlc  = contains(upper(string(T_ok.family)), 'WALKER');
Tr = T_ok(is_rnfc, :);
Tw = T_ok(is_wlc,  :);
n_top = 20;
if ~isempty(Tr), writetable(Tr(1:min(n_top,height(Tr)),:), paths.top_rnfc_csv); end
if ~isempty(Tw), writetable(Tw(1:min(n_top,height(Tw)),:), paths.top_wlc_csv);  end

meta.n_ranked = height(T_ok);
meta.n_failed = sum(~ok);
meta.sort_key = 'dPDOP_median_pct desc, PDOP_median asc';
meta.bds_PDOP_median = bds_med;
if ~isempty(Tr)
    meta.top_rnfc_id = char(Tr.candidate_id(1));
    meta.top_rnfc_gain_pct = Tr.dPDOP_median_pct(1);
else
    meta.top_rnfc_id = '';
    meta.top_rnfc_gain_pct = NaN;
end
if ~isempty(Tw)
    meta.top_walker_id = char(Tw.candidate_id(1));
    meta.top_walker_gain_pct = Tw.dPDOP_median_pct(1);
else
    meta.top_walker_id = '';
    meta.top_walker_gain_pct = NaN;
end
if ~isempty(T_ok)
    meta.top_overall_id = char(T_ok.candidate_id(1));
    meta.top_overall_gain_pct = T_ok.dPDOP_median_pct(1);
else
    meta.top_overall_id = '';
    meta.top_overall_gain_pct = NaN;
end

fid = fopen(paths.summary_json, 'w', 'n', 'UTF-8');
fprintf(fid, '%s', jsonencode(meta, 'PrettyPrint', true));
fclose(fid);
end

function v = local_num_struct(s, fn, default_val)
if isfield(s, fn) && ~isempty(s.(fn)) && isfinite(s.(fn))
    v = double(s.(fn));
else
    v = default_val;
end
end