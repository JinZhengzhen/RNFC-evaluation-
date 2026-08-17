function dop = compute_DOP(H)
%COMPUTE_DOP  Dilution-of-precision scalars from geometry matrix H [6].
%
%   Forms N = H'*H, then Q = N\\I via left division for numerical stability.
%   GDOP = sqrt(trace(Q)); PDOP from position block; HDOP/VDOP in ENU ordering
%   when H was built with frame='ENU'. TDOP aggregates clock block as
%   sqrt(trace(Qclk)) with Qclk = Q(4:end,4:end).
%
%   INPUTS
%     H  Nsat × nState double, typically nState = 3 + Nclk.
%
%   OUTPUTS
%     dop  Struct: GDOP, PDOP, HDOP, VDOP, TDOP, Nsat_total, Nsat_per_system (optional []).
%
%   See also: navperf.geometry_matrix.
%
%   References:
%     [6] Li et al., J. Geodesy, 93(5), 2019.
%     [2] Misra & Enge, GNSS (DOP definitions).
%
% See ARCHITECTURE.md §2.4

arguments
    H (:,:) double
end

[m, n] = size(H);
dop = struct('GDOP', Inf, 'PDOP', Inf, 'HDOP', Inf, 'VDOP', Inf, 'TDOP', Inf, ...
    'Nsat_total', m, 'Nsat_per_system', []);

if m < 1 || n < 4
    return
end

if any(~isfinite(H(:)))
    return
end

if rank(H) < n
    return
end

N = H.' * H;
if ~all(isfinite(N(:)))
    return
end

cn = cond(N);
if isfinite(cn) && cn > 1e15
    warning('TWRNFC:navperf:IllConditioned', ...
        'H''*H is ill-conditioned (cond=%.3g); DOP may be unreliable or Inf.', cn);
end

Q = N \ eye(n);
if ~all(isfinite(Q(:)))
    return
end

gdop = sqrt(max(0, trace(Q)));
if gdop > 1000
    return
end

if n >= 3
    pdop = sqrt(max(0, sum(diag(Q(1:3, 1:3)))));
    hdop = sqrt(max(0, Q(1, 1) + Q(2, 2)));
    vdop = sqrt(max(0, Q(3, 3)));
else
    pdop = NaN;
    hdop = NaN;
    vdop = NaN;
end

if n > 3
    Qc = Q(4:end, 4:end);
    tdop = sqrt(max(0, trace(Qc)));
else
    tdop = NaN;
end

dop.GDOP = gdop;
dop.PDOP = pdop;
dop.HDOP = hdop;
dop.VDOP = vdop;
dop.TDOP = tdop;

if n > 3
    Hc = H(:, 4:end);
    if all(abs(Hc(:) - round(Hc(:))) < 1e-9) && all(Hc(:) >= -1e-9 & Hc(:) <= 1 + 1e-9)
        dop.Nsat_per_system = sum(Hc, 1).';
    end
end

end
