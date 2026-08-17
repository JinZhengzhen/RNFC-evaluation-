function varargout = enumerate_design_params(ds, varargin)
%ENUMERATE_DESIGN_PARAMS  All RNFC param tuples consistent with DesignSpace (He 2025 §III-B).
%
%   Same feasibility rules as rnfc.enumerate_all, filtered by ds candidates.
%
%   [plist] = enumerate_design_params(ds)
%   n       = enumerate_design_params(ds, 'countOnly', true)
%
% See also: opt.build_design_space, rnfc.enumerate_all.

p = inputParser;
p.addParameter('countOnly', false, @(x) islogical(x) && isscalar(x));
p.parse(varargin{:});
countOnly = p.Results.countOnly;

Np = ds.Np;
Nd = ds.Nd;
Nso_max = 30;
if isfield(ds, 'Nso_max') && ~isempty(ds.Nso_max)
    Nso_max = double(ds.Nso_max);
end

accCount = 0;
tmp = cell(0, 1);

for Ns = ds.N_s_range(1):ds.N_s_range(2)
    for NOmega = ds.NOmega_candidates(:).'
        NOmega = double(NOmega);
        if NOmega < 1 || NOmega > Np
            continue;
        end
        for Fd = ds.F_d_candidates(:).'
            Fd = double(Fd);
            if mod(Ns, Fd) ~= 0
                continue;
            end
            if ~isKey(ds.F_n_map, Fd)
                continue;
            end
            Fn_list = ds.F_n_map(Fd);
            Fh_list = ds.F_h_range(Fd);
            for Fn = Fn_list(:).'
                Fn = double(Fn);
                if gcd(Fn, Fd) ~= 1
                    continue;
                end
                for Fh = Fh_list(:).'
                    Fh = double(Fh);
                    try
                        Nc = rnfc.config_number(NOmega, Fn, Fd, Fh, Nd);
                        Nso = rnfc.sat_per_plane(NOmega, Fn, Fd, Fh, Nd);
                    catch
                        continue;
                    end
                    if Nso > Nso_max
                        continue;
                    end

                    if isempty(ds.necklace_candidates)
                        neckSet = rnfc.necklace_generate(Nso);
                    else
                        neckSet = ds.necklace_candidates;
                    end

                    for ii = 1:numel(neckSet)
                        eta_cell = neckSet{ii};
                        if isempty(eta_cell) || ~isnumeric(eta_cell)
                            continue;
                        end
                        eta_row = eta_cell(:).';
                        Nnso = numel(eta_row);
                        if Fd * Nnso ~= Ns
                            continue;
                        end

                        for k_shift = 0:(Nso - 1)
                            if ~isempty(ds.k_shift_candidates) && ...
                                    ~ismember(k_shift, ds.k_shift_candidates)
                                continue;
                            end
                            if ~rnfc.consistency_check(eta_row, k_shift, Fd, Nc, Nso)
                                continue;
                            end

                            accCount = accCount + 1;
                            if ~countOnly
                                current = struct( ...
                                    'Ns', Ns, 'Np', Np, 'Nd', Nd, ...
                                    'NOmega', NOmega, 'Fn', Fn, 'Fd', Fd, 'Fh', Fh, ...
                                    'eta', eta_row, 'k_shift', k_shift);
                                tmp{end + 1, 1} = current; %#ok<AGROW>
                            end
                        end
                    end
                end
            end
        end
    end
end

if countOnly
    varargout{1} = accCount;
    return
end

if isempty(tmp)
    plist = struct( ...
        'Ns', {}, 'Np', {}, 'Nd', {}, 'NOmega', {}, ...
        'Fn', {}, 'Fd', {}, 'Fh', {}, 'eta', {}, 'k_shift', {});
else
    plist = vertcat(tmp{:});
end
varargout{1} = plist;

end
