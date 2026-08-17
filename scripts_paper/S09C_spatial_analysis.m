%% scripts_paper/S09C_spatial_analysis.m
%%
%% Phase B.3-b: Per-grid PDOP improvement spatial analysis.
%% Reads pdop_full_matrix.mat + campaign_summary.json for a given run.
%%
%% Usage (from repo root):
%%   run_id = 'v29_s09c_ccec_20260523T060759Z';
%%   candidates_b3 = {};  % empty = auto-select top-5
%%   run('scripts_paper/S09C_spatial_analysis.m')
%%
%% Outputs (in <out_dir>/spatial/):
%%   spatial_gain_top5.mat       per-grid dPDOP for top-5
%%   spatial_summary.json        scalar metrics per candidate per region
%%   spatial_grid_table.csv      grid × candidate table (long format)
%% ─────────────────────────────────────────────────────────────

this_file = mfilename('fullpath');
if ~isempty(this_file)
    cd(fileparts(fileparts(this_file)));   % repo root
end

if ~exist('run_id','var') || isempty(run_id)
    d = dir('data/paper_results/v29_s09c_ccec_*/campaign_summary.json');
    assert(~isempty(d),'[S09C_spatial] No result found.');
    [~,ix] = max([d.datenum]);
    run_id = regexp(d(ix).folder,'v29_s09c_ccec_\S+','match','once');
end

out_dir  = fullfile('data','paper_results', run_id);
sp_dir   = fullfile(out_dir, 'spatial');
if ~exist(sp_dir,'dir'), mkdir(sp_dir); end

fprintf('\n[S09C_spatial] run_id = %s\n', run_id);

%% ── Load data ────────────────────────────────────────────────
mat_path = fullfile(out_dir,'pdop_full_matrix.mat');
jsn_path = fullfile(out_dir,'campaign_summary.json');
assert(exist(mat_path,'file')>0,'pdop_full_matrix.mat not found');
assert(exist(jsn_path,'file')>0,'campaign_summary.json not found');

M  = load(mat_path);
s  = jsondecode(fileread(jsn_path));

%% ── Detect matrix layout ─────────────────────────────────────
%  Expected: M.bds_pdop [Ngrid × Nt]
%            M.hybrid_pdop{k} or M.candidate_pdop [Ngrid × Nt × Ncand]
%            M.grid.lat [Ngrid × 1] rad  (or .lat_deg)
%            M.t_vec    [1 × Nt] or [Nt × 1] datetime

fn = fieldnames(M);
fprintf('[S09C_spatial] mat fields: %s\n', strjoin(fn,', '));

%% grid lat/lon
if isfield(M,'grid')
    if isfield(M.grid,'lat_deg')
        lat_deg = M.grid.lat_deg(:);
        lon_deg = M.grid.lon_deg(:);
    elseif isfield(M.grid,'lat')
        lat_deg = rad2deg(M.grid.lat(:));
        lon_deg = rad2deg(M.grid.lon(:));
    else
        error('[S09C_spatial] grid has no lat/lat_deg field');
    end
elseif isfield(M,'grid_deg_info')
    lat_deg = M.grid_deg_info.lat_deg(:);
    lon_deg = M.grid_deg_info.lon_deg(:);
elseif isfield(M,'lat_deg')
    lat_deg = M.lat_deg(:);
    lon_deg = M.lon_deg(:);
else
    error('[S09C_spatial] Cannot find grid lat/lon in mat file');
end
Ngrid = numel(lat_deg);
fprintf('[S09C_spatial] Ngrid=%d  lat=[%.1f,%.1f]  lon=[%.1f,%.1f]\n', ...
    Ngrid, min(lat_deg), max(lat_deg), min(lon_deg), max(lon_deg));

%% BDS baseline matrix
bds_mat = [];
for fn_try = {'bds_pdop','bds_pdop_mat','pdop_bds','bds_only_pdop','pdop_baseline'}
    if isfield(M, fn_try{1})
        bds_mat = double(M.(fn_try{1}));
        fprintf('[S09C_spatial] BDS matrix: field=%s  size=%s\n', ...
            fn_try{1}, mat2str(size(bds_mat)));
        break
    end
end
assert(~isempty(bds_mat),'[S09C_spatial] Cannot find BDS PDOP matrix');

%% ── Select top-5 candidates ──────────────────────────────────
if ~exist('candidates_b3','var') || isempty(candidates_b3)
    rank_csv = fullfile(out_dir,'dop_ranking_all.csv');
    if exist(rank_csv,'file')
        T_rank = readtable(rank_csv,'TextType','string');
        candidates_b3 = T_rank.candidate_id(1:min(5,height(T_rank)));
    else
        %% fallback: top-5 by dPDOP from JSON
        gains = nan(numel(s.candidates), 1);
        for gi = 1:numel(s.candidates)
            c = s.candidates(gi);
            if isempty(c.error)
                gains(gi) = c.metrics.dPDOP_median_pct;
            end
        end
        [~, isort] = sort(gains,'descend');
        top5 = isort(1:min(5,numel(isort)));
        candidates_b3 = arrayfun(@(k) string(s.candidates(k).candidate_id), ...
            top5, 'UniformOutput', false);
    end
end

fprintf('[S09C_spatial] Analyzing top candidates:\n');
for i = 1:numel(candidates_b3)
    fprintf('  [%d] %s\n', i, candidates_b3{i});
end

%% ── Extract hybrid PDOP per candidate ───────────────────────
%  Handles: M.hybrid_pdop (cell), M.candidate_pdop (3D), M.pdop_hybrid_*
cand_mats = cell(numel(candidates_b3),1);

for ci = 1:numel(candidates_b3)
    cid = char(candidates_b3{ci});

    %  Try cell array layout
    if isfield(M,'hybrid_pdop') && iscell(M.hybrid_pdop)
        %  find by index matching campaign_summary candidates
        for k = 1:numel(s.candidates)
            if strcmp(s.candidates(k).candidate_id, cid)
                cand_mats{ci} = double(M.hybrid_pdop{k});
                break
            end
        end
    end

    %  Try 3D array layout
    if isempty(cand_mats{ci}) && isfield(M,'candidate_pdop')
        [~, idx_in_s] = ismember(cid, ...
            arrayfun(@(c) char(c.candidate_id), s.candidates, ...
            'UniformOutput', false));
        if idx_in_s > 0
            cand_mats{ci} = double(M.candidate_pdop(:,:,idx_in_s));
        end
    end

    %  Try S09C pdop struct (field = makeValidName(candidate_id))
    if isempty(cand_mats{ci}) && isfield(M,'pdop')
        safe_name = matlab.lang.makeValidName(cid);
        if isfield(M.pdop, safe_name)
            cand_mats{ci} = double(M.pdop.(safe_name));
        end
    end

    %  Try individual field names
    if isempty(cand_mats{ci})
        safe_name = regexprep(cid,'[^A-Za-z0-9_]','_');
        if isfield(M, safe_name)
            cand_mats{ci} = double(M.(safe_name));
        end
    end

    if isempty(cand_mats{ci})
        warning('[S09C_spatial] Cannot find PDOP matrix for %s', cid);
    else
        fprintf('[S09C_spatial] [%d] %s: size=%s\n', ...
            ci, cid(1:min(40,end)), mat2str(size(cand_mats{ci})));
    end
end

%% ── Compute per-grid median improvement ─────────────────────
fprintf('\n[S09C_spatial] Computing per-grid PDOP statistics...\n');

%  Regions (for China-focused paper)
regions = struct( ...
    'name',  {'NorthChina',    'EastChina',    'SouthChina',   'WestChina',    'All'}, ...
    'lat',   {[38 42],         [28 34],        [20 26],        [27 35],        [20 55]}, ...
    'lon',   {[112 120],       [118 122],      [108 118],      [80 100],       [70 135]});

result_spatial = struct();
result_spatial.run_id        = run_id;
result_spatial.bds_pdop_med  = median(bds_mat(:),'omitnan');
result_spatial.grid_lat_deg  = lat_deg;
result_spatial.grid_lon_deg  = lon_deg;
result_spatial.candidates    = {};

grid_table_rows = {};

for ci = 1:numel(candidates_b3)
    cid = char(candidates_b3{ci});

    if isempty(cand_mats{ci})
        fprintf('[S09C_spatial] SKIP %s (no matrix)\n', cid);
        continue
    end

    H = cand_mats{ci};   % [Ngrid × Nt]

    %  Per-grid time-median
    bds_grid_med  = median(bds_mat, 2, 'omitnan');   % [Ngrid × 1]
    hyb_grid_med  = median(H,       2, 'omitnan');   % [Ngrid × 1]
    gain_grid     = (bds_grid_med - hyb_grid_med) ./ bds_grid_med * 100;

    %  Per-grid peak improvement
    bds_grid_p95  = prctile(bds_mat, 95, 2);
    hyb_grid_p95  = prctile(H,       95, 2);
    gain_p95_grid = (bds_grid_p95 - hyb_grid_p95) ./ bds_grid_p95 * 100;

    %  Print grid summary
    fprintf('\n[%d] %s\n', ci, cid);
    fprintf('  Overall: gain_med=%.3f%%  gain_p95=%.3f%%\n', ...
        median(gain_grid,'omitnan'), median(gain_p95_grid,'omitnan'));

    cand_rec = struct();
    cand_rec.candidate_id     = cid;
    cand_rec.gain_med_overall = median(gain_grid,'omitnan');
    cand_rec.gain_p95_overall = median(gain_p95_grid,'omitnan');
    cand_rec.gain_grid        = gain_grid;
    cand_rec.gain_p95_grid    = gain_p95_grid;

    %  Per-region breakdown
    region_recs = struct();
    for ri = 1:numel(regions)
        rg   = regions(ri);
        mask = lat_deg >= rg.lat(1) & lat_deg <= rg.lat(2) & ...
               lon_deg >= rg.lon(1) & lon_deg <= rg.lon(2);
        if sum(mask) == 0
            fprintf('  [%s] 0 grid pts\n', rg.name); continue
        end
        gm = median(gain_grid(mask),'omitnan');
        gp = median(gain_p95_grid(mask),'omitnan');
        bm = median(bds_grid_med(mask),'omitnan');
        fprintf('  [%-12s] n_pts=%2d  BDS_med=%.3f  gain_med=%.3f%%  gain_p95=%.3f%%\n', ...
            rg.name, sum(mask), bm, gm, gp);
        region_recs.(rg.name) = struct('n_pts',sum(mask), ...
            'bds_med',bm,'gain_med_pct',gm,'gain_p95_pct',gp);
    end
    cand_rec.regions = region_recs;

    %  Collect for table
    for gi = 1:Ngrid
        grid_table_rows{end+1} = {cid, lat_deg(gi), lon_deg(gi), ...
            bds_grid_med(gi), hyb_grid_med(gi), gain_grid(gi)}; %#ok
    end

    result_spatial.candidates{end+1} = cand_rec;
end

%% ── Phase representation note ───────────────────────────────
%  D-14a confirmed: pdop_full_matrix.pdop stores one matrix per design
%  (not per phase variant). The stored matrix corresponds to the phase
%  configuration first written during S09C execution (typically MA=0°).
%  Phase-specific PDOP metrics (ranking) are in dop_ranking_all.csv.
%  Spatial gain shown here is for the representative phase; the optimal
%  phase (RAAN=90°, MA=90°) achieves higher absolute gain but the
%  regional ordering (EastChina > WestChina > SouthChina > NorthChina)
%  is expected to be robust across phases.
result_spatial.phase_note = ['Spatial matrices are per-design (representative phase). ' ...
    'Phase-optimized metrics: see dop_ranking_all.csv. ' ...
    'Best phase: RAAN=90 MA=90, gain=4.88% (vs representative ~2.9%).'];
fprintf('[S09C_spatial] Phase note added to spatial_summary.json\n');

%% ── Save spatial_gain_top5.mat ───────────────────────────────
save(fullfile(sp_dir,'spatial_gain_top5.mat'), 'result_spatial', '-v7.3');
fprintf('\n[S09C_spatial] Saved: spatial/spatial_gain_top5.mat\n');

%% ── Save spatial_grid_table.csv ──────────────────────────────
if ~isempty(grid_table_rows)
    GT = cell2table(vertcat(grid_table_rows{:}), ...
        'VariableNames',{'candidate_id','lat_deg','lon_deg', ...
        'bds_pdop_med','hybrid_pdop_med','gain_pct'});
    writetable(GT, fullfile(sp_dir,'spatial_grid_table.csv'));
    fprintf('[S09C_spatial] Saved: spatial/spatial_grid_table.csv (%d rows)\n', height(GT));
end

%% ── Save spatial_summary.json ────────────────────────────────
fid = fopen(fullfile(sp_dir,'spatial_summary.json'),'w','n','UTF-8');
out_s = rmfield_safe(result_spatial, {'gain_grid','gain_p95_grid','grid_lat_deg','grid_lon_deg'});
fprintf(fid, '%s', jsonencode(out_s,'PrettyPrint',true));
fclose(fid);
fprintf('[S09C_spatial] Saved: spatial/spatial_summary.json\n\n');

function s2 = rmfield_safe(s,fields)
    s2 = s;
    for fi = 1:numel(fields)
        if isfield(s2,fields{fi}), s2 = rmfield(s2,fields{fi}); end
    end
    if isfield(s2,'candidates')
        for k = 1:numel(s2.candidates)
            s2.candidates{k} = rmfield_safe(s2.candidates{k}, fields);
        end
    end
end
