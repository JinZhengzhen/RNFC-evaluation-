function neckSet = necklace_generate(Nso)
%NECKLACE_GENERATE  Enumerate binary necklaces as 1-based index sets (Cattell et al. FKM).
%
%   A length-Nso binary word is a necklace if cyclic rotations are identified. Each distinct
%   necklace is represented by the sorted row vector of positions where the bit is 1; the
%   all-zero necklace is [] (empty double). Equivalently N_2(Nso) representatives (He et al.
%   §III-A; Cattell et al. 2000, FKM / Lyndon decomposition).
%
%   INPUTS
%     Nso  Necklace length (—), integer 1 ≤ Nso ≤ 30 (project ceiling).
%
%   OUTPUTS
%     neckSet  N×1 cell; each cell is 1×K double (strictly increasing) or [] (all zeros).
%              Order follows FKM DFS: all-zero necklace is first (reproducible).
%
%   See also: rnfc.necklace_symmetry, rnfc.enumerate_all.
%
%   References:
%     [1] Cattell, Ruskey, Sawada et al., J. Algorithms, 37(2), 267-282, 2000 (FKM).
%     [2] He et al., IEEE TAES 61(5), 2025. §III-A (binary necklaces).
%
% See ARCHITECTURE.md §2.2

arguments
    Nso (1,1) double
end

if ~isfinite(Nso) || Nso ~= floor(Nso)
    error('TWRNFC:rnfc:InvalidInput', 'Nso must be a finite integer.');
end

if Nso < 1 || Nso > 30
    error('TWRNFC:rnfc:InvalidInput', 'Nso must satisfy 1 ≤ Nso ≤ 30.');
end

a = zeros(1, Nso); % trial binary word a(1..Nso), 1-based indices per project convention
neckSet = cell(0, 1); % column accumulator

a(1) = 0;
gen_fkm(2, 1);

a(1) = 1;
gen_fkm(2, 1);

neckSet = neckSet(:);

    % LOOP-JUSTIFIED: FKM / Lyndon recursion for necklaces is inherently sequential (Cattell et al.).
    function gen_fkm(t, p)
        if t > Nso
            if mod(Nso, p) == 0 % periodic representative completes a necklace class (Lyndon period | Nso)
                idx = find(a == 1); % 1-based satellite slots (project convention)
                neckSet{end + 1, 1} = idx(:).'; % row vector; [] when all zeros
            end
            return;
        end

        a(t) = a(t - p);
        gen_fkm(t + 1, p);

        if a(t - p) == 0 % binary alphabet: only strict lift when lower symbol was 0
            a(t) = 1;
            gen_fkm(t + 1, t);
        end
    end
end
