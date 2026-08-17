function varargout = enumerate_all(Ns, NpNd, varargin)
%ENUMERATE_ALL  Enumerate admissible RNFC parameter tuples for fixed Ns and coprime [Np, Nd] (Fig. 5).
%
%   SYNOPSIS
%     constSet = rnfc.enumerate_all(Ns, NpNd)
%     constSet = rnfc.enumerate_all(Ns, NpNd, optsStruct)
%     [constSet, meta] = rnfc.enumerate_all(Ns, NpNd, ...)
%     meta.total_combinations — Eq. (17) checks (inner k_shift trials);
%       .total_raw_pre_dedupe — accumulated before Ω–M deduplication;
%       .total_valid — numel(constSet) after optional deduplication.
%
%   Part B (opts.deduplicate = true): collapse geometrically identical (Ω,M) multisets via
%   build_omega_M fingerprints (He et al. 2025 §III-A); one build_omega_M call per candidate
%   before unique — O(numel(constSet)) extra cost (e.g. Fig. 6-scale ~600 configs is acceptable).
%
%   INPUTS
%     Ns      Total satellites (—), integer ≥ 4.
%     NpNd    [Np, Nd] with gcd(Np,Nd)=1 (repeat-ground-track integers).
%     Optional third+ arguments: either a single opts struct, or name-value pairs:
%               'Nso_max'      (default 30) — skip Nso > Nso_max
%               'deduplicate' (default true) — merge same (Ω,M) multiset (Part B)
%               'verbose'     (default false) — progress every 1000 raw accumulations
%
%   OUTPUTS
%     constSet  N×1 RNFCParams struct array (possibly 0×0 with empty fields).
%
%   See also: rnfc.build_omega_M, rnfc.params_to_constellation.
%
%   References:
%     [1] He et al., IEEE TAES 61(5), 2025. Fig. 5–6, §III-A equivalence; Fig. 8.
%
% See ARCHITECTURE.md §2.2

if nargin < 2
    error('TWRNFC:rnfc:InvalidInput', 'Ns and NpNd are required.');
end

if ~(isscalar(Ns) && isnumeric(Ns)) || ~(isnumeric(NpNd) && isequal(size(NpNd), [1, 2]))
    error('TWRNFC:rnfc:InvalidInput', 'Ns must be scalar numeric and NpNd must be 1×2.');
end

Ns = double(Ns);
NpNd = double(NpNd(:).');

if ~isfinite(Ns) || ~all(isfinite(NpNd))
    error('TWRNFC:rnfc:InvalidInput', 'Ns and NpNd entries must be finite.');
end

if Ns ~= floor(Ns) || any(NpNd ~= floor(NpNd))
    error('TWRNFC:rnfc:InvalidInput', 'Ns and NpNd must be integers.');
end

if Ns < 4
    error('TWRNFC:rnfc:InvalidInput', 'Ns must satisfy Ns >= 4.');
end

Np = NpNd(1);
Nd = NpNd(2);
if Np < 1 || Nd < 1
    error('TWRNFC:rnfc:InvalidInput', 'Np and Nd must be positive integers.');
end

if gcd(Np, Nd) ~= 1
    error('TWRNFC:rnfc:NotCoprime', 'Require gcd(Np,Nd) = 1.');
end

opts = parse_enumerate_opts(varargin{:});

if ~isfield(opts, 'Nso_max')
    opts.Nso_max = 30;
end
if ~isfield(opts, 'deduplicate')
    opts.deduplicate = true;
end
if ~isfield(opts, 'verbose')
    opts.verbose = false;
end

opts.deduplicate = logical(opts.deduplicate);
opts.verbose = logical(opts.verbose);

Nso_max = opts.Nso_max;
if ~isscalar(Nso_max) || ~isfinite(Nso_max) || Nso_max ~= floor(Nso_max) || Nso_max < 0
    error('TWRNFC:rnfc:InvalidInput', 'opts.Nso_max must be a non-negative integer scalar.');
end

if ~(islogical(opts.deduplicate) && isscalar(opts.deduplicate))
    error('TWRNFC:rnfc:InvalidInput', 'opts.deduplicate must be a scalar logical.');
end

if ~(islogical(opts.verbose) && isscalar(opts.verbose))
    error('TWRNFC:rnfc:InvalidInput', 'opts.verbose must be a scalar logical.');
end

tmp = cell(0, 1);
accCount = 0;
nConsistencyChecks = 0;
fd_row = reshape(find(mod(Ns, (1:Ns)) == 0), 1, []);

% LOOP-JUSTIFIED: discrete search over admissible RNFC integer design space (Fig. 5); no closed form.
for NOmega = 1:Np
    for ifd = 1:numel(fd_row)
        Fd = fd_row(ifd);
        for Fn = 1:Fd
            if gcd(Fn, Fd) ~= 1
                continue;
            end
            for Fh = 0:(Nd - 1)
                Nc = rnfc.config_number(NOmega, Fn, Fd, Fh, Nd);
                Nso = rnfc.sat_per_plane(NOmega, Fn, Fd, Fh, Nd);
                if Nso > Nso_max
                    continue;
                end

                neckSet = rnfc.necklace_generate(Nso);
                for ii = 1:numel(neckSet)
                    eta_cell = neckSet{ii};
                    Nnso = numel(eta_cell);
                    if Fd * Nnso ~= Ns
                        continue;
                    end
                    eta_row = eta_cell(:).';
                    for k_shift = 0:(Nso - 1)
                        nConsistencyChecks = nConsistencyChecks + 1;
                        try
                            if ~rnfc.consistency_check(eta_row, k_shift, Fd, Nc, Nso)
                                continue;
                            end
                            current = struct( ...
                                'Ns', Ns, 'Np', Np, 'Nd', Nd, ...
                                'NOmega', NOmega, 'Fn', Fn, 'Fd', Fd, 'Fh', Fh, ...
                                'eta', eta_row, 'k_shift', k_shift);
                            tmp{end + 1, 1} = current; %#ok<AGROW>
                            accCount = accCount + 1;
                            if opts.verbose && mod(accCount, 1000) == 0
                                fprintf('rnfc.enumerate_all: accumulated %d configurations (Ns=%g, Np/Nd=%g/%g).\n', ...
                                    accCount, Ns, Np, Nd);
                            end
                        catch ME
                            warning('TWRNFC:rnfc:EnumerateSkip', ...
                                'Skipping (NOmega=%d, Fn=%d, Fd=%d, Fh=%d, k=%d): %s', ...
                                NOmega, Fn, Fd, Fh, k_shift, ME.message);
                        end
                    end
                end
            end
        end
    end
end

if isempty(tmp)
    constSet = struct( ...
        'Ns', {}, 'Np', {}, 'Nd', {}, 'NOmega', {}, ...
        'Fn', {}, 'Fd', {}, 'Fh', {}, 'eta', {}, 'k_shift', {});
else
    constSet = vertcat(tmp{:});
end

rawPreDedupe = numel(constSet);

if opts.deduplicate && ~isempty(constSet)
    % Performance: one rnfc.build_omega_M per surviving candidate for Ω–M multiset fingerprint.
    constSet = dedupe_const_set_by_omega_fingerprint(constSet);
end

varargout{1} = constSet;
if nargout >= 2
    meta = struct();
    meta.total_combinations = nConsistencyChecks;
    meta.total_raw_pre_dedupe = rawPreDedupe;
    meta.total_valid = numel(constSet);
    varargout{2} = meta;
end

end

%% -------------------------------------------------------------------------

function opts = parse_enumerate_opts(varargin)
opts = struct();
if nargin == 0
    return;
end
if nargin == 1 && isstruct(varargin{1})
    opts = varargin{1};
    return;
end
if mod(nargin, 2) ~= 0
    error('TWRNFC:rnfc:InvalidInput', ...
        'Optional arguments must be one opts struct or name-value pairs.');
end
allowed = {'Nso_max', 'deduplicate', 'verbose'};
for ii = 1:2:nargin
    name = varargin{ii};
    if ~(ischar(name) || isstring(name))
        error('TWRNFC:rnfc:InvalidInput', 'Name-value option names must be char or string.');
    end
    key = char(name);
    if ~ismember(key, allowed)
        error('TWRNFC:rnfc:InvalidInput', 'Unknown option ''%s''.', key);
    end
    opts.(key) = varargin{ii + 1};
end
end

function S = dedupe_const_set_by_omega_fingerprint(S)
% Dedup by multiset of (Ω,M) rows: sortrows on [Ω M] per satellite, round, json fingerprint.
n = numel(S);
fingerprints = strings(n, 1);

% LOOP-JUSTIFIED: deduplication requires per-config fingerprint; vectorization not applicable.
for k = 1:n
    [OmegaM, ~] = rnfc.build_omega_M(S(k));
    sorted = sortrows(OmegaM.');
    sorted = round(sorted, 9);
    fingerprints(k) = string(jsonencode(sorted));
end

[~, ia, ~] = unique(fingerprints, 'stable');
S = S(ia);
end
