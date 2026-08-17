function valid = consistency_check(eta, k, Fd, Nc, Nso)
%CONSISTENCY_CHECK  Necklace consistency: Sym(η) divides (k·Fd − Nc) (He et al. 2025 Eq. (17)).
%
%   For RNFC restricted RAAN spacing, adjacent-plane mean anomaly shifts must align with the
%   cyclic symmetry of satellite occupancy necklace η; equivalently Sym(η) | (k·Fd − Nc), or
%   mod(k·Fd − Nc, Sym(η)) == 0.
%
%   INPUTS
%     η    Sorted-incidence row indices (1×Nnso), integers in [1,Nso], strictly increasing.
%     k    Shifting parameter (—), integer with 0 ≤ k ≤ Nso−1.
%     Fd   Denominator phasing integer (—), positive integer.
%     Nc   Configuration number (—), integer with 0 ≤ Nc < Fd (rnfc.config_number range).
%     Nso  Satellites per orbital plane (—), positive integer (necklace length).
%
%   OUTPUTS
%     valid  Logical scalar; true iff Eq. (17) holds.
%
%   See also: rnfc.necklace_symmetry, rnfc.necklace_generate, rnfc.enumerate_all.
%
%   References:
%     [1] He et al., IEEE TAES 61(5), 2025. Eq. (17).
%
% See ARCHITECTURE.md §2.2

arguments
    eta (1,:) double
    k (1,1) double
    Fd (1,1) double
    Nc (1,1) double
    Nso (1,1) double
end

if ~all(isfinite(eta)) || ~isfinite(k) || ~isfinite(Fd) || ~isfinite(Nc) || ~isfinite(Nso)
    error('TWRNFC:rnfc:InvalidInput', 'All inputs must be finite (no NaN/Inf).');
end

if isempty(eta)
    error('TWRNFC:rnfc:InvalidInput', 'eta must be a non-empty row vector of positive integers.');
end

eta_col = eta(:);
if any(eta_col ~= floor(eta_col)) || any(k ~= floor(k)) || any(Fd ~= floor(Fd)) || ...
        any(Nc ~= floor(Nc)) || any(Nso ~= floor(Nso))
    error('TWRNFC:rnfc:InvalidInput', 'eta, k, Fd, Nc, and Nso must be integers.');
end

if any(eta_col < 1)
    error('TWRNFC:rnfc:InvalidInput', 'eta entries must be positive integers.');
end

if Nso < 1
    error('TWRNFC:rnfc:InvalidInput', 'Nso must be a positive integer.');
end

if any(eta_col > Nso)
    error('TWRNFC:rnfc:InvalidInput', 'eta entries must satisfy η(j) ≤ Nso.');
end

if numel(unique(eta_col)) ~= numel(eta_col)
    error('TWRNFC:rnfc:InvalidInput', 'eta must contain no duplicate indices.');
end

if k < 0 || k > Nso - 1
    error('TWRNFC:rnfc:InvalidInput', 'k must satisfy 0 <= k <= Nso-1.');
end

if Fd < 1
    error('TWRNFC:rnfc:InvalidInput', 'Fd must be a positive integer.');
end

if Nc < 0 || Nc >= Fd
    error('TWRNFC:rnfc:InvalidInput', 'Nc must satisfy 0 ≤ Nc < Fd.');
end

sym_eta = rnfc.necklace_symmetry(eta, Nso);
valid = logical(mod(k * Fd - Nc, sym_eta) == 0);

end
