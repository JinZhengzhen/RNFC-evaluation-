%% S09D_spatial_d3.m — Phase D3 ccec_poly 空间分析 + Figure 5 + P1 leo_vis
% [LOCAL ONLY — DO NOT PUSH]

repo_root = fileparts(fileparts(mfilename('fullpath')));
cd(repo_root);
run(fullfile(repo_root,'setup_paths.m'));
addpath(fullfile(repo_root,'scripts_paper'));

setenv('PAPER_S09A2_RUN_ID', 'v29_s09a2_geometry_prescreen_20260520T042513Z');
setenv('PAPER_S09C_PHASE9C0_DIR', 'data/paper_results/v29_s09c0_materialization_20260519T154909Z');
setenv('S09C_GRID_MODE', 'ccec_poly');
setenv('PAPER_S09C_CYCLE', 'cycle_7d');
setenv('PAPER_S09C_MAX_JOBS', '6');
setenv('PAPER_S09C_CANDIDATE_IDS', '');

d_pb = 'data/paper_results/v29_s09c_ccec_20260523T060759Z';
d3_out = fullfile(d_pb, 'phase_d3');
if ~exist(d3_out,'dir'), mkdir(d3_out); end

%% Top-3 phase-aware jobs
T_jobs = table( ...
    ["RNFC_Ns24_Np13_Nd1_idx0001"; "RNFC_Ns24_Np13_Nd1_idx0004"; "WLC_Ns24_P2_S12_F1_RGT13_1"], ...
    ["RNFC"; "RNFC"; "WALKER-LOWCOST"], ...
    [90; 270; 0], [90; 180; 0], ...
    'VariableNames', {'candidate_id','family','raan_offset_deg','ma_offset_deg'});
job_csv = fullfile(d3_out,'d3_top3_jobs.csv');
writetable(T_jobs, job_csv);
setenv('PAPER_S09C_JOB_TABLE', job_csv);

candidates_fig = {'RNFC_Ns24_Np13_Nd1_idx0001', 'RNFC_Ns24_Np13_Nd1_idx0004', 'WLC_Ns24_P2_S12_F1_RGT13_1'};
run_meta = struct();

for el_val = [30, 10]
    setenv('PAPER_S09C_EL_MASK', num2str(el_val));
    fprintf('\n[D3] ccec_poly cycle_7d el=%g° 开始...\n', el_val);
    t0 = tic;
    run(fullfile(repo_root,'scripts_paper','S09C_ccec_dop_executor.m'));
    elapsed = toc(t0);
    rid = strtrim(fileread('data/paper_results/last_run.txt'));
    fprintf('[D3] el=%g° 完成 run_id=%s  (%.0f s)\n', el_val, rid, elapsed);

    if el_val == 30
        run_id_d3 = rid;
    end
    run_meta.(sprintf('el%d', el_val)) = struct('run_id', rid, 'elapsed_s', elapsed);

  run_id = rid;
    candidates_b3 = candidates_fig;
    run('scripts_paper/S09C_spatial_analysis.m');

    M = load(fullfile('data','paper_results',run_id,'spatial','spatial_gain_top5.mat'));
    rs = M.result_spatial;
    for ci = 1:numel(rs.candidates)
        c = rs.candidates{ci};
        cid = char(c.candidate_id);
        grid_s = struct('lat', deg2rad(rs.grid_lat_deg(:)), 'lon', deg2rad(rs.grid_lon_deg(:)));
        gain_v = c.gain_grid(:);
        if el_val == 30
            fig_path = fullfile(d3_out, 'fig5a_spatial_gain_el30.png');
        else
            fig_path = fullfile(d3_out, 'fig5b_spatial_gain_el10.png');
        end
        opts = struct('title', sprintf('%s dPDOP gain @el=%g° (ccec_poly cycle_7d)', cid, el_val), ...
            'colorbar_label', 'dPDOP gain (%)', 'clim', [-2, 10], ...
            'visible', 'off', 'marker_size', 80);
        opts.cmap = parula(256);
        ax = viz.plot_global_metric_map(grid_s, gain_v, opts);
        fig = ax.Parent;
        saveas(fig, fig_path);
        try
            exportgraphics(fig, strrep(fig_path,'.png','.pdf'), 'ContentType', 'vector');
        catch
        end
        close(fig);
        fprintf('[D3] 保存 %s\n', fig_path);
    end
end

%% spatial_summary_d3.csv
summary_rows = {};
for el_val = [30, 10]
    fld = sprintf('el%d', el_val);
    rid = run_meta.(fld).run_id;
    GT = readtable(fullfile('data','paper_results',rid,'spatial','spatial_grid_table.csv'));
    for cid = {'RNFC_Ns24_Np13_Nd1_idx0001','RNFC_Ns24_Np13_Nd1_idx0004','WLC_Ns24_P2_S12_F1_RGT13_1'}
        mask = strcmp(GT.candidate_id, cid{1});
        if ~any(mask), continue; end
        g = GT.gain_pct(mask);
        summary_rows(end+1,:) = {cid{1}, el_val, mean(g,'omitnan'), ...
            prctile(g,25), prctile(g,75), mean(g>0,'omitnan')*100, max(g), min(g)}; %#ok<AGROW>
    end
end
T_sp = cell2table(summary_rows, 'VariableNames', ...
    {'candidate_id','el_mask_deg','mean_gain','p25_gain','p75_gain','pct_positive_gain','max_gain','min_gain'});
writetable(T_sp, fullfile(d3_out,'spatial_summary_d3.csv'));

%% P1: merge leo_vis into Phase B ranking (el=10° pilot_7x7, P0-correct C4-C source)
T_pb = readtable(fullfile(d_pb,'dop_ranking_all.csv'),'TextType','string');
for col = {'leo_vis_above_45','leo_vis_above_60','dPDOP_p95_pct','dPDOP_p99_pct'}
    if ~any(strcmp(T_pb.Properties.VariableNames, col{1}))
        T_pb.(col{1}) = nan(height(T_pb),1);
    end
end

% Phase B 主表为 pilot_7x7 @ el=10°；使用 C4-C 全 8 job 重跑结果（非 ccec_poly D3）
p1_src_rid = 'v29_s09c_ccec_20260523T100545Z';
T_patch = readtable(fullfile('data','paper_results',p1_src_rid,'dop_ranking_all.csv'),'TextType','string');

for ri = 1:height(T_pb)
    for pi = 1:height(T_patch)
        if strcmp(string(T_pb.candidate_id(ri)), string(T_patch.candidate_id(pi))) && ...
                abs(double(T_pb.raan_offset_deg(ri)) - double(T_patch.raan_offset_deg(pi))) < 1e-6 && ...
                abs(double(T_pb.ma_offset_deg(ri)) - double(T_patch.ma_offset_deg(pi))) < 1e-6
            if any(strcmp(T_patch.Properties.VariableNames,'leo_vis_above_45'))
                T_pb.leo_vis_above_45(ri) = T_patch.leo_vis_above_45(pi);
                T_pb.leo_vis_above_60(ri) = T_patch.leo_vis_above_60(pi);
            end
            if any(strcmp(T_patch.Properties.VariableNames,'dPDOP_p95_pct'))
                T_pb.dPDOP_p95_pct(ri) = T_patch.dPDOP_p95_pct(pi);
                T_pb.dPDOP_p99_pct(ri) = T_patch.dPDOP_p99_pct(pi);
            end
        end
    end
end

writetable(T_pb, fullfile(d_pb,'dop_ranking_all.csv'));
writetable(T_pb, fullfile(d3_out,'dop_ranking_all_p1.csv'));

is_rnfc = contains(upper(string(T_pb.family)),'RNFC');
is_wlk  = contains(upper(string(T_pb.family)),'WALKER') | contains(upper(string(T_pb.family)),'WLC');
r45 = mean(T_pb.leo_vis_above_45(is_rnfc & ~isnan(T_pb.leo_vis_above_45)), 'omitnan');
w45 = mean(T_pb.leo_vis_above_45(is_wlk & ~isnan(T_pb.leo_vis_above_45)), 'omitnan');
fprintf('\n[P1] leo_vis_above_45 ratio (patched rows): %.2f×\n', r45/max(w45,1e-6));
fprintf('[P1] NaN leo_vis_above_45: %d / %d rows\n', ...
    sum(isnan(T_pb.leo_vis_above_45)), height(T_pb));

save(fullfile(d3_out,'d3_state.mat'), 'run_id_d3', 'run_meta');
fprintf('\n[D3] run_id_d3=%s\n', run_id_d3);
fprintf('[D3] phase_d3 → %s\n', d3_out);
