function [mrt_s, art_s] = evaluate_coverage_mrt_art(c, grid, t_arr, accOpts)
%EVALUATE_COVERAGE_MRT_ART  Same path as benchmark: compute_access + fom_revisit.

arguments
    c (1, 1) struct
    grid (1, 1) struct
    t_arr (:, 1) datetime
    accOpts (1, 1) struct
end

[acc, ~] = coverage.compute_access(c, grid, t_arr, accOpts); %#ok<ASGLU>
t_sec = seconds(t_arr - t_arr(1));
w = grid.weights(:);
if numel(w) ~= size(acc.visible, 1)
    error('TWRNFC:validate:InternalError', 'weights vs grid mismatch.');
end
fom = coverage.fom_revisit(acc, t_sec, w);
mrt_s = fom.MRT_region;
art_s = fom.ART_region;

end
