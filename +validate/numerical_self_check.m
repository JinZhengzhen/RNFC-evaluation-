function report = numerical_self_check()
%NUMERICAL_SELF_CHECK  Degenerate NFC check when N_Ω = N_p (He 2025 §III context).
%
%   report fields:
%     .NOmega_equals_Np   RNFC sample satisfies NOmega == Np
%     .omega_range_ok      RAAN samples uniformly spaced on [0, 2π)
%     .sat_count_match     Walker Δ with same N_s has matching RAAN multiset
%     .details             numeric diagnostics

arguments
end

report = struct( ...
    'NOmega_equals_Np', false, ...
    'omega_range_ok', false, ...
    'sat_count_match', false, ...
    'details', struct());

% Small paper-scale case: Ns=10, Np=11, Nd=6 admits NOmega==Np configurations.
Ns = 10;
Np = 11;
Nd = 6;
optsEn = struct('deduplicate', false, 'Nso_max', 40, 'verbose', false);
C = rnfc.enumerate_all(Ns, [Np, Nd], optsEn);
ix = find([C.NOmega] == Np, 1, 'first');
if isempty(ix)
    report.details.message = 'No admissible tuple with NOmega==Np for Ns=10,Np=11,Nd=6.';
    return
end
p = C(ix);
if p.NOmega ~= Np
    report.details.message = 'Internal: NOmega mismatch.';
    return
end
report.NOmega_equals_Np = true;
report.details.sample_params = p;

[OmegaM, ~] = rnfc.build_omega_M(p);
Om = mod(OmegaM(1, :), 2 * pi);
Ou = unique(round(Om, 8));
if numel(Ou) < 2
    report.details.unique_Omega = Ou;
    return
end
Ou_sorted = sort(Ou(:).');
wrap_gaps = diff([Ou_sorted, Ou_sorted(1) + 2 * pi]);
g0 = 2 * pi / numel(Ou_sorted);
report.details.max_gap_rad = max(wrap_gaps);
report.details.mean_gap_rad = g0;
report.omega_range_ok = max(abs(wrap_gaps - g0)) < 0.06 * g0;

d_step = 2 * pi * p.NOmega / (p.Fd * p.Np);
report.details.Delta_Omega_step_rad = d_step;
report.details.NFC_plane_spacing_ref_rad = 2 * pi / Np;

P = p.Fd;
S = Ns / P;
if mod(Ns, P) ~= 0
    report.details.walker_skip = 'Ns not divisible by Fd';
    report.sat_count_match = false;
    return
end

epoch = datetime(2025, 6, 1, 0, 0, 0, 'TimeZone', 'UTC');
a = orbit.rgt_semi_major_axis(Np, Nd, deg2rad(80));
w = walker_delta_to_constellation(Ns, P, S, 0, a, 0.001, deg2rad(80), 0, epoch);
OmW = zeros(1, Ns);
for k = 1:Ns
    OmW(k) = mod(w.sats(k).coe.RAAN, 2 * pi);
end
Om_s = sort(round(Om * 1e6));
OmW_s = sort(round(OmW * 1e6));
report.details.raan_multiset_equal = isequal(Om_s, OmW_s);
report.sat_count_match = numel(unique(round(Om, 6))) == P ...
    && numel(unique(round(OmW, 6))) == P ...
    && report.details.raan_multiset_equal;

end
