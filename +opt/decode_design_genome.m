function p = decode_design_genome(x, ds)
%DECODE_DESIGN_GENOME  Map 7× genome in [0,1] to RNFC params (discrete decode).
%
%   Returns [] if no feasible tuple under ds constraints.

if numel(x) < 7
    error('TWRNFC:opt:InvalidInput', 'Genome must have at least 7 elements.');
end
x = x(:);
x = min(1, max(0, x));

Np = ds.Np;
Nd = ds.Nd;

Ns_vals = ds.N_s_range(1):ds.N_s_range(2);
i1 = pick_idx(x(1), numel(Ns_vals));
Ns = Ns_vals(i1);

fd_ok = ds.F_d_candidates(mod(Ns, ds.F_d_candidates) == 0);
if isempty(fd_ok)
    p = [];
    return
end
Fd = fd_ok(pick_idx(x(2), numel(fd_ok)));

NO_vals = ds.NOmega_candidates;
NO_vals = NO_vals(NO_vals >= 1 & NO_vals <= Np);
if isempty(NO_vals)
    p = [];
    return
end
NOmega = NO_vals(pick_idx(x(3), numel(NO_vals)));

if ~isKey(ds.F_n_map, Fd)
    p = [];
    return
end
Fn_list = ds.F_n_map(Fd);
Fn = Fn_list(pick_idx(x(4), numel(Fn_list)));
if gcd(Fn, Fd) ~= 1
    p = [];
    return
end

Fh_list = ds.F_h_range(Fd);
Fh = Fh_list(pick_idx(x(5), numel(Fh_list)));

try
    Nc = rnfc.config_number(NOmega, Fn, Fd, Fh, Nd);
    Nso = rnfc.sat_per_plane(NOmega, Fn, Fd, Fh, Nd);
catch
    p = [];
    return
end
Nso_max = 30;
if isfield(ds, 'Nso_max') && ~isempty(ds.Nso_max)
    Nso_max = double(ds.Nso_max);
end
if Nso > Nso_max
    p = [];
    return
end

if isempty(ds.necklace_candidates)
    neckSet = rnfc.necklace_generate(Nso);
else
    neckSet = ds.necklace_candidates;
end
neckValid = cell(0, 1);
for k = 1:numel(neckSet)
    er = neckSet{k};
    if isempty(er) || ~isnumeric(er)
        continue
    end
    er = er(:).';
    if Fd * numel(er) ~= Ns
        continue
    end
    neckValid{end + 1, 1} = er; %#ok<AGROW>
end
if isempty(neckValid)
    p = [];
    return
end
eta = neckValid{pick_idx(x(6), numel(neckValid))};

k_list = 0:(Nso - 1);
mask = arrayfun(@(kk) rnfc.consistency_check(eta, kk, Fd, Nc, Nso), k_list);
k_valid = k_list(mask);
if ~isempty(ds.k_shift_candidates)
    k_valid = k_valid(ismember(k_valid, ds.k_shift_candidates));
end
if isempty(k_valid)
    p = [];
    return
end
k_shift = k_valid(pick_idx(x(7), numel(k_valid)));

p = struct('Ns', Ns, 'Np', Np, 'Nd', Nd, ...
    'NOmega', NOmega, 'Fn', Fn, 'Fd', Fd, 'Fh', Fh, ...
    'eta', eta, 'k_shift', k_shift);

end

function i = pick_idx(u, n)
if n <= 1
    i = 1;
    return
end
u = double(u);
i = min(n, max(1, round(1 + u * (n - 1))));
end
