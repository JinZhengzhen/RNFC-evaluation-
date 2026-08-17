function plot_omega_M(rnfc_params, opts)
%PLOT_OMEGA_M  RNFC satellite layout in (Ω, M) space (He 2025 Fig. 8 style).
%
%   Gray dashed diagonals: reference “admissible” locus family M ≡ Ω + c (mod 2π);
%   black filled circles: satellites at build_omega_M(·) phases.
%
%   opts: .show_lines (true), .label_planes (false), .save_path (''),
%         .style ('paper'|'screen'), .page ('column'|'full'), .font_size
%
%   Axes: Ω, M in degrees [0, 360) for readability; same rotational sense as Ω,M in Eq. (20).

arguments
    rnfc_params (1, 1) struct
    opts (1, 1) struct = struct()
end

opts = local_default_opts(opts);

[OmegaM, ~] = rnfc.build_omega_M(rnfc_params);
Omega = OmegaM(1, :);
M = OmegaM(2, :);
Om_deg = rad2deg(Omega);
M_deg = rad2deg(M);
Om_deg = mod(Om_deg, 360);
M_deg = mod(M_deg, 360);

fig = figure('Color', 'w', 'Visible', 'on');
ax = axes(fig);
hold(ax, 'on');

if opts.show_lines
    % Diagonal reference lines in (Ω, M) — paper-style guide (Fig. 8).
    om = linspace(0, 360, 181);
    for c = 0:45:315
        mline = mod(om + c, 360);
        plot(ax, om, mline, '--', 'Color', [0.72 0.72 0.72], 'LineWidth', 0.9);
    end
end

plot(ax, Om_deg, M_deg, 'o', 'MarkerSize', 6, 'LineWidth', 1.2, ...
    'MarkerEdgeColor', 'k', 'MarkerFaceColor', 'k');

if opts.label_planes
    Ns = numel(Om_deg);
    for k = 1:Ns
        text(ax, Om_deg(k) + 4, M_deg(k), sprintf('%d', k), ...
            'FontSize', max(6, ax.FontSize - 2), 'Color', [0.2 0.2 0.2]);
    end
end

hold(ax, 'off');
xlabel(ax, '\Omega (deg)');
ylabel(ax, 'M (deg)');
title(ax, 'RNFC (\Omega, M) layout');
axis(ax, 'equal');
xlim(ax, [0, 360]);
ylim(ax, [0, 360]);
grid(ax, 'on');

apply_figure_style(ax, opts);

if strlength(strtrim(opts.save_path)) > 0
    viz.export_figure(fig, opts.save_path, struct('format', 'pdf', 'dpi', 300, 'width_cm', 8.5));
end

end

function o = local_default_opts(opts)
o = opts;
if ~isfield(o, 'show_lines')
    o.show_lines = true;
end
if ~isfield(o, 'label_planes')
    o.label_planes = false;
end
if ~isfield(o, 'save_path')
    o.save_path = "";
end
o.save_path = string(o.save_path);
if ~isfield(o, 'style')
    o.style = "paper";
end
if ~isfield(o, 'page')
    o.page = "column";
end
end
