function ds = build_design_space(bounds)
%BUILD_DESIGN_SPACE  Normalize YAML/struct bounds to DesignSpace (He 2025 §III-B).
%
%   See ARCHITECTURE.md §2.6; reference rnfc.enumerate_all Fig. 5 loop.
%
%   REQUIRED bounds fields:
%     .Np, .Nd (coprime integers), .I_deg, .alpha_deg
%     .N_s  scalar or [min max]
%   OPTIONAL: .F_d, .NOmega, .F_n, .F_h, .necklaces, .k_shift (vectors / cells)
%
%   OUTPUT ds:
%     .Np .Nd .I_deg .alpha_deg .N_s_range
%     .F_d_candidates  .NOmega_candidates
%     .F_n_map   containers.Map (key double Fd, value 1×K Fn row)
%     .F_h_range containers.Map (key Fd, value 1×V Fh row; default 0:(Nd-1))
%     .necklace_candidates  cell of eta rows, or {} to enumerate at runtime
%     .k_shift_candidates  1×K vector or [] for all valid k per (eta,Fd,Nc,Nso)
%     .total_configs_estimate

if nargin ~= 1 || ~isstruct(bounds)
    error('TWRNFC:opt:InvalidInput', 'bounds must be a struct.');
end

req = {'Np', 'Nd', 'I_deg', 'alpha_deg', 'N_s'};
for k = 1:numel(req)
    if ~isfield(bounds, req{k})
        error('TWRNFC:opt:InvalidInput', 'bounds missing .%s.', req{k});
    end
end

Np = double(bounds.Np);
Nd = double(bounds.Nd);
if gcd(Np, Nd) ~= 1
    error('TWRNFC:opt:NotCoprime', 'Require gcd(Np,Nd) == 1 (RGT integers).');
end

I_deg = double(bounds.I_deg);
alpha_deg = double(bounds.alpha_deg);
Ns = bounds.N_s;
if isscalar(Ns)
    Ns_range = [Ns, Ns];
elseif numel(Ns) == 2
    Ns_range = double(Ns(:)).';
    Ns_range = sort(Ns_range);
else
    error('TWRNFC:opt:InvalidInput', 'bounds.N_s must be scalar or [min max].');
end

if Ns_range(1) < 4 || Ns_range(2) < Ns_range(1)
    error('TWRNFC:opt:InvalidInput', 'N_s range invalid (require Ns >= 4 per enumerate_all).');
end

% F_d union of divisors over N_s in range
if isfield(bounds, 'F_d') && ~isempty(bounds.F_d)
    F_d_candidates = unique(double(bounds.F_d(:)).', 'stable');
else
    divUnion = [];
    for Nsx = Ns_range(1):Ns_range(2)
        divUnion = union(divUnion, find(mod(Nsx, (1:Nsx)) == 0).');
    end
    F_d_candidates = unique(divUnion, 'stable');
end
F_d_candidates = F_d_candidates(F_d_candidates >= 1);

if isfield(bounds, 'NOmega') && ~isempty(bounds.NOmega)
    NOmega_candidates = unique(double(bounds.NOmega(:)).', 'stable');
else
    NOmega_candidates = 1:Np;
end
NOmega_candidates = NOmega_candidates(NOmega_candidates >= 1 & NOmega_candidates <= Np);

F_n_map = containers.Map('KeyType', 'double', 'ValueType', 'any');
for id = 1:numel(F_d_candidates)
    Fd = F_d_candidates(id);
    if isfield(bounds, 'F_n') && ~isempty(bounds.F_n)
        fn = unique(double(bounds.F_n(:)).', 'stable');
        fn = fn(fn >= 1 & fn <= Fd & arrayfun(@(x) gcd(x, Fd) == 1, fn));
    else
        fn = find(arrayfun(@(x) gcd(x, Fd) == 1, 1:Fd));
    end
    F_n_map(Fd) = fn;
end

F_h_range = containers.Map('KeyType', 'double', 'ValueType', 'any');
for id = 1:numel(F_d_candidates)
    Fd = F_d_candidates(id);
    if isfield(bounds, 'F_h') && ~isempty(bounds.F_h)
        fh = unique(double(bounds.F_h(:)).', 'stable');
        fh = fh(fh >= 0 & fh <= Nd - 1);
    else
        fh = 0:(Nd - 1);
    end
    F_h_range(Fd) = fh;
end

if isfield(bounds, 'Nso_max') && ~isempty(bounds.Nso_max)
    Nso_max_b = double(bounds.Nso_max);
else
    Nso_max_b = [];
end

necklace_candidates = {};
if isfield(bounds, 'necklaces') && ~isempty(bounds.necklaces)
    necklace_candidates = bounds.necklaces;
    if ~iscell(necklace_candidates)
        error('TWRNFC:opt:InvalidInput', 'bounds.necklaces must be a cell array of eta rows.');
    end
end

k_shift_candidates = [];
if isfield(bounds, 'k_shift') && ~isempty(bounds.k_shift)
    k_shift_candidates = unique(double(bounds.k_shift(:)).', 'stable');
end

ds = struct();
ds.Np = Np;
ds.Nd = Nd;
ds.I_deg = I_deg;
ds.alpha_deg = alpha_deg;
ds.N_s_range = Ns_range;
ds.F_d_candidates = F_d_candidates;
ds.NOmega_candidates = NOmega_candidates;
ds.F_n_map = F_n_map;
ds.F_h_range = F_h_range;
ds.necklace_candidates = necklace_candidates;
ds.k_shift_candidates = k_shift_candidates;
if ~isempty(Nso_max_b)
    ds.Nso_max = Nso_max_b;
end

ds.total_configs_estimate = opt.enumerate_design_params(ds, 'countOnly', true);

if ds.total_configs_estimate > 1e6
    warning('TWRNFC:opt:LargeDesignSpace', ...
        'Estimated configurations (~%.3g) exceed 1e6; enumeration may be slow.', ...
        ds.total_configs_estimate);
end

end
