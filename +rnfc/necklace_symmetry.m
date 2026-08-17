function sym = necklace_symmetry(eta, Nso)
%NECKLACE_SYMMETRY  Minimal cyclic shift stabilizing necklace index set η (He et al. 2025 Eq. (15)).
%
%   Sym(η) = min{ n ∈ {1,...,Nso} : η equals {(η(j)+n−1) mod Nso + 1} as multisets/sorted sets }
%   using 1-based indices η ⊆ {1,...,Nso}. See [1] Eq. (15); enumeration context [2].
%
%   INPUTS
%     eta  Strictly increasing positive integers in [1,Nso], row or column vector; no repeats.
%     Nso  Necklace length (—), positive integer scalar.
%
%   OUTPUTS
%     sym  Smallest stabilizing shift n, scalar double integer with 1 ≤ sym ≤ Nso and sym | Nso.
%
%   See also: rnfc.necklace_generate.
%
%   References:
%     [1] He et al., IEEE TAES 61(5), 2025. Eq. (15).
%     [2] Cattell, Ruskey, Sawada et al., J. Algorithms, 37(2), 2000 (necklace generation).
%
% See ARCHITECTURE.md §2.2

arguments
    eta double
    Nso (1,1) double
end

if ~isfinite(Nso) || Nso ~= floor(Nso) || Nso < 1
    error('TWRNFC:rnfc:InvalidInput', 'Nso must be a finite positive integer.');
end

if isempty(eta)
    error('TWRNFC:rnfc:InvalidInput', 'eta must be non-empty.');
end

if ~isvector(eta)
    error('TWRNFC:rnfc:InvalidInput', 'eta must be a vector.');
end

eta_col = eta(:);
Nnso = numel(eta_col);

if any(~isfinite(eta_col)) || any(eta_col ~= floor(eta_col))
    error('TWRNFC:rnfc:InvalidInput', 'eta entries must be finite integers.');
end

if any(eta_col < 1) || any(eta_col > Nso)
    error('TWRNFC:rnfc:InvalidInput', 'eta entries must satisfy 1 ≤ η(j) ≤ Nso.');
end

if numel(unique(eta_col)) ~= Nnso
    error('TWRNFC:rnfc:InvalidInput', 'eta must contain no duplicate indices.');
end

eta_sorted = sort(eta_col).'; % sorted row vector for Eq. (15) comparison

% LOOP-JUSTIFIED: symmetry search is sequential by definition; smallest valid n required (Eq. (15)).
for n = 1:Nso
    shifted = mod(eta_sorted + n - 1, Nso) + 1; % 1-based cyclic shift (paper mod mapped to 1..Nso)
    shifted = sort(shifted);
    if isequal(shifted, eta_sorted)
        sym = double(n);
        return;
    end
end

error('TWRNFC:rnfc:NoSymmetry', 'Internal: n=Nso always stabilizes η; symmetry search failed.');

end
