%% scripts_paper/S09C_rnfc_param_analysis.m
%%
%% Phase B.3-d: RNFC parameter landscape analysis.
%% Groups all RNFC candidates by (Np, Nd) design and summarises gain.
%%
%% Usage (from repo root):
%%   run_id = 'v29_s09c_ccec_20260523T060759Z';
%%   run('scripts_paper/S09C_rnfc_param_analysis.m')
%%
%% Outputs (in <out_dir>/rnfc_params/):
%%   rnfc_param_grid.csv         (Np,Nd,idx) × gain metrics
%%   rnfc_param_summary.json
%% ─────────────────────────────────────────────────────────────

this_file = mfilename('fullpath');
if ~isempty(this_file)
    cd(fileparts(fileparts(this_file)));   % repo root
end

if ~exist('run_id','var') || isempty(run_id)
    d = dir('data/paper_results/v29_s09c_ccec_*/campaign_summary.json');
    assert(~isempty(d));
    [~,ix] = max([d.datenum]);
    run_id = regexp(d(ix).folder,'v29_s09c_ccec_\S+','match','once');
end

out_dir = fullfile('data','paper_results',run_id);
rp_dir  = fullfile(out_dir,'rnfc_params');
if ~exist(rp_dir,'dir'), mkdir(rp_dir); end

T_all  = readtable(fullfile(out_dir,'dop_ranking_all.csv'),'TextType','string');
T_rnfc = T_all(strcmpi(T_all.family,'RNFC'),:);
fprintf('\n[S09C_rnfc_param] Total RNFC rows: %d\n', height(T_rnfc));

%% ── Parse (Ns, Np, Nd, idx, RAAN_off, MA_off) from candidate_id ──
%  Expected format: RNFC_Ns24_Np13_Nd1_idx0001  (then optional _RAAN/_MA suffix)
pat = 'Ns(\d+)_Np(\d+)_Nd(\d+)_idx(\d+)';
tok = regexp(T_rnfc.candidate_id, pat, 'tokens','once');

Ns_v  = nan(height(T_rnfc),1);
Np_v  = nan(height(T_rnfc),1);
Nd_v  = nan(height(T_rnfc),1);
idx_v = nan(height(T_rnfc),1);
for k = 1:height(T_rnfc)
    if ~isempty(tok{k})
        Ns_v(k)  = str2double(tok{k}{1});
        Np_v(k)  = str2double(tok{k}{2});
        Nd_v(k)  = str2double(tok{k}{3});
        idx_v(k) = str2double(tok{k}{4});
    end
end

T_rnfc.Ns = Ns_v; T_rnfc.Np = Np_v;
T_rnfc.Nd = Nd_v; T_rnfc.idx = idx_v;

%% ── Aggregate by (Np, Nd, idx) design ───────────────────────
designs = unique(T_rnfc(:,{'Ns','Np','Nd','idx'}),'rows');
fprintf('\n[S09C_rnfc_param] Unique RNFC designs: %d\n\n', height(designs));

rows_out = {};
fprintf('%-4s %-4s %-4s %-5s  %6s  %6s  %6s  %6s  %5s\n', ...
    'Ns','Np','Nd','idx','max%','mean%','min%','std%','n_phase');
fprintf('%s\n', repmat('-',1,55));

for di = 1:height(designs)
    ns_d = designs.Ns(di); np_d = designs.Np(di);
    nd_d = designs.Nd(di); ix_d = designs.idx(di);
    mask = T_rnfc.Ns==ns_d & T_rnfc.Np==np_d & ...
           T_rnfc.Nd==nd_d & T_rnfc.idx==ix_d;
    g = T_rnfc.dPDOP_median_pct(mask);
    v = T_rnfc.leo_vis_mean(mask);
    fprintf('%-4d %-4d %-4d %-5d  %6.2f  %6.2f  %6.2f  %6.2f  %5d\n', ...
        ns_d, np_d, nd_d, ix_d, max(g), mean(g), min(g), std(g), sum(mask));
    rows_out{end+1} = {ns_d, np_d, nd_d, ix_d, max(g), mean(g), ...
        min(g), std(g), sum(mask), mean(v)};
end

T_out = cell2table(vertcat(rows_out{:}), ...
    'VariableNames',{'Ns','Np','Nd','idx','gain_max','gain_mean', ...
    'gain_min','gain_std','n_phase_variants','leo_vis_mean'});
[~,isort] = sort(T_out.gain_max,'descend');
T_out = T_out(isort,:);
T_out.design_rank = (1:height(T_out))';

writetable(T_out, fullfile(rp_dir,'rnfc_param_grid.csv'));
fprintf('\n[S09C_rnfc_param] Saved: rnfc_params/rnfc_param_grid.csv\n');

%% ── RAAN/MA phase sensitivity for top design ─────────────────
top_design = T_out(1,:);
fprintf('\n=== Phase sensitivity: Np=%d Nd=%d idx=%d ===\n', ...
    top_design.Np, top_design.Nd, top_design.idx);
mask_top = T_rnfc.Np == top_design.Np & ...
           T_rnfc.Nd == top_design.Nd & ...
           T_rnfc.idx == top_design.idx;
T_top_phase = T_rnfc(mask_top, :);
[~,isrt] = sort(T_top_phase.dPDOP_median_pct,'descend');
T_top_phase = T_top_phase(isrt,:);
fprintf('%-4s %-40s %8s %6s\n','Rk','candidate_id','PDOP_med','dPDOP%');
fprintf('%s\n', repmat('-',1,65));
for k = 1:height(T_top_phase)
    fprintf('%-4d %-40s %8.3f %6.2f%%\n', k, ...
        T_top_phase.candidate_id{k}(1:min(40,end)), ...
        T_top_phase.PDOP_median(k), T_top_phase.dPDOP_median_pct(k));
end

%% ── Walker vs RNFC summary ───────────────────────────────────
T_wlc = T_all(contains(upper(T_all.family),'WALKER'),:);
fprintf('\n=== Walker vs RNFC aggregate ===\n');
fprintf('Walker (n=%d): gain max=%.2f%%  mean=%.2f%%  std=%.2f%%\n', ...
    height(T_wlc), max(T_wlc.dPDOP_median_pct), ...
    mean(T_wlc.dPDOP_median_pct), std(T_wlc.dPDOP_median_pct));
fprintf('RNFC   (n=%d): gain max=%.2f%%  mean=%.2f%%  std=%.2f%%\n', ...
    height(T_rnfc), max(T_rnfc.dPDOP_median_pct), ...
    mean(T_rnfc.dPDOP_median_pct), std(T_rnfc.dPDOP_median_pct));

%% ── Save summary JSON ────────────────────────────────────────
out_struct.run_id = run_id;
out_struct.n_rnfc_designs = height(designs);
out_struct.top_design = table2struct(T_out(1,:));
out_struct.walker_gain_max  = max(T_wlc.dPDOP_median_pct);
out_struct.walker_gain_mean = mean(T_wlc.dPDOP_median_pct);
out_struct.rnfc_gain_max    = max(T_rnfc.dPDOP_median_pct);
out_struct.rnfc_gain_mean   = mean(T_rnfc.dPDOP_median_pct);
fid = fopen(fullfile(rp_dir,'rnfc_param_summary.json'),'w','n','UTF-8');
fprintf(fid,'%s', jsonencode(out_struct,'PrettyPrint',true));
fclose(fid);
fprintf('[S09C_rnfc_param] Saved: rnfc_params/rnfc_param_summary.json\n\n');
