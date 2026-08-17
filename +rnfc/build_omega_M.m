function [OmegaM, m] = build_omega_M(params)
%BUILD_OMEGA_M  Phase-space (Ω, M) for restricted 2-D necklace RNFC (He et al. 2025 Eq. (20)).
%
%   Ω_{i,j*} = 2π·NOmega/(Fd·Np)·(i − 1)
%   M_{i,j*} = (2π/Nso)·[G_N(j*) − 1 + k·(i − 1)] − (2π·Nc/(Fd·Nso))·(i − 1),
%   with G_N(j*) = eta(j*), k = k_shift, Nso = sat_per_plane(...), Nc = config_number(...).
%
%   Enumeration (satellite columns): outer index i = 1..Fd (Flower planes), inner j* = 1..Nnso.
%
%   OUTPUT
%     OmegaM  2×Ns, rows Ω and M (rad), each in [0, 2π).
%     m       Struct with Nso, Nc, Nnso, sym_eta, Ns_check for debugging (ARCHITECTURE name ''m'').
%
% See ARCHITECTURE.md §2.2

arguments
    params (1,1) struct
end

req = {'Ns', 'Np', 'Nd', 'NOmega', 'Fn', 'Fd', 'Fh', 'eta', 'k_shift'};
for r = 1:numel(req)
    if ~isfield(params, req{r})
        error('TWRNFC:rnfc:InvalidInput', 'params missing required field ''%s''.', req{r});
    end
end

Ns = params.Ns;
Np = params.Np;
Nd = params.Nd;
NOmega = params.NOmega;
Fn = params.Fn;
Fd = params.Fd;
Fh = params.Fh;
eta = params.eta;
k_shift = params.k_shift;

if ~isfinite(Ns) || ~isfinite(Np) || ~isfinite(Nd) || ~isfinite(NOmega) || ...
        ~isfinite(Fn) || ~isfinite(Fd) || ~isfinite(Fh) || ~isfinite(k_shift)
    error('TWRNFC:rnfc:InvalidInput', 'params fields must be finite numbers.');
end

if Ns ~= floor(Ns) || Np ~= floor(Np) || Nd ~= floor(Nd) || NOmega ~= floor(NOmega) || ...
        Fn ~= floor(Fn) || Fd ~= floor(Fd) || Fh ~= floor(Fh) || k_shift ~= floor(k_shift)
    error('TWRNFC:rnfc:InvalidInput', 'Integer-valued params required.');
end

if Ns < 1 || Np < 1 || Nd < 1 || Fd < 1 || Fn < 1
    error('TWRNFC:rnfc:InvalidInput', 'Ns, Np, Nd, Fd, Fn must be positive integers.');
end

if gcd(Np, Nd) ~= 1
    error('TWRNFC:rnfc:NotCoprime', 'Require gcd(Np,Nd) = 1 (coprime repeat integers).');
end

if gcd(Fn, Fd) ~= 1
    error('TWRNFC:rnfc:NotCoprime', 'Require gcd(Fn,Fd) = 1 (He et al. 2025 Eq. (5)).');
end

if NOmega < 1 || NOmega > Np
    error('TWRNFC:rnfc:InvalidInput', 'NOmega must satisfy 1 <= NOmega <= Np.');
end

if Fn < 1 || Fn > Fd
    error('TWRNFC:rnfc:InvalidInput', 'Fn must satisfy 1 <= Fn <= Fd.');
end

if Fh < 0 || Fh > Nd - 1
    error('TWRNFC:rnfc:InvalidInput', 'Fh must satisfy 0 <= Fh <= Nd-1.');
end

if k_shift < 0
    error('TWRNFC:rnfc:InvalidInput', 'k_shift must be a non-negative integer.');
end

if ~isvector(eta) || isempty(eta)
    error('TWRNFC:rnfc:InvalidInput', 'eta must be a non-empty vector.');
end

eta_row = eta(:).';
Nnso = numel(eta_row);
if size(eta, 1) ~= 1 || size(eta, 2) ~= Nnso
    error('TWRNFC:rnfc:InvalidInput', 'eta must be a 1×Nnso strictly ascending integer row vector.');
end

if any(eta_row ~= floor(eta_row)) || any(~isfinite(eta_row))
    error('TWRNFC:rnfc:InvalidInput', 'eta entries must be finite integers.');
end

if any(diff(eta_row) <= 0)
    error('TWRNFC:rnfc:InvalidInput', 'eta must be strictly ascending with no duplicates.');
end

Ns_check = Fd * Nnso;
if Ns ~= Ns_check
    error('TWRNFC:rnfc:InvalidInput', ...
        'params.Ns (%d) must equal Fd*Nnso (%d).', Ns, Ns_check);
end

Nso = rnfc.sat_per_plane(NOmega, Fn, Fd, Fh, Nd); % Eq. (13)
Nc = rnfc.config_number(NOmega, Fn, Fd, Fh, Nd); % Eq. (12)

if any(eta_row < 1) || any(eta_row > Nso)
    error('TWRNFC:rnfc:InvalidInput', 'eta entries must lie in [1, Nso] (Nso from sat_per_plane).');
end

if k_shift > Nso - 1
    error('TWRNFC:rnfc:InvalidInput', 'k_shift must satisfy 0 <= k_shift <= Nso-1.');
end

if ~rnfc.consistency_check(eta_row, k_shift, Fd, Nc, Nso)
    error('TWRNFC:rnfc:InconsistentNecklace', ...
        'k_shift=%d does not satisfy Sym(eta) | (k*Fd-Nc) (He et al. 2025 Eq. (17)).', k_shift);
end

sym_eta = rnfc.necklace_symmetry(eta_row, Nso);

% Satellite order: fixed i (plane index), inner j* (necklace slot): repelem / repmat pattern.
i_full = repelem(1:Fd, Nnso);
j_full = repmat(1:Nnso, 1, Fd);
eta_full = eta_row(j_full);

RAAN_raw = (2 * pi * NOmega / (Fd * Np)) .* (i_full - 1);
M_raw = (2 * pi / Nso) .* (eta_full - 1 + k_shift .* (i_full - 1)) ...
    - (2 * pi * Nc / (Fd * Nso)) .* (i_full - 1);

OmegaM = zeros(2, Ns);
OmegaM(1, :) = mod(RAAN_raw, 2 * pi);
OmegaM(2, :) = mod(M_raw, 2 * pi);

m = struct('Nso', Nso, 'Nc', Nc, 'Nnso', Nnso, 'sym_eta', sym_eta, 'Ns_check', Ns_check);

end
