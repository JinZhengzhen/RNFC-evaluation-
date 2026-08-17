function conv = ppp_convergence_proxy(visLEO_only, visGNSS, t_arr)
%PPP_CONVERGENCE_PROXY  Simplified PPP convergence proxy from LEO LOS geometry change [1].
%
%   For each grid point, averages (over LEO satellites with ≥2 visible epochs) the mean
%   temporal variance of the LOS unit vector u = (r_sat - r_user)/||·||. Larger ⇒ faster
%   geometric observability refresh (cf. Li et al. 2019 GPS Solutions — simplified here).
%
%   REQUIRED on visLEO_only.meta:
%     .sat_ecef   3×Nsat×Nt (m)
%     .user_ecef  3×Ngrid (m), user positions aligned with .visible rows
%
%   visGNSS  Reserved for masking / joint statistics; may be [].

if nargin < 3
    error('TWRNFC:navperf:InvalidInput', 'Three inputs required: visLEO_only, visGNSS,  t_arr.');
end
if nargin < 2
    visGNSS = [];
end
if ~(isstruct(visLEO_only) && isscalar(visLEO_only))
    error('TWRNFC:navperf:InvalidInput', 'visLEO_only must be a scalar struct.');
end
if ~(isdatetime(t_arr) && size(t_arr, 2) == 1)
    error('TWRNFC:navperf:InvalidInput', 't_arr must be an Nt×1 datetime column.');
end

if ~isfield(visLEO_only, 'visible') || ~isfield(visLEO_only, 'meta')
    error('TWRNFC:navperf:InvalidInput', 'visLEO_only must have .visible and .meta.');
end
if ~isfield(visLEO_only.meta, 'sat_ecef') || ~isfield(visLEO_only.meta, 'user_ecef')
    error('TWRNFC:navperf:InvalidInput', 'visLEO_only.meta.sat_ecef and .user_ecef are required.');
end
if isfield(visLEO_only, 't_arr') && ~isequal(visLEO_only.t_arr, t_arr)
    error('TWRNFC:navperf:InvalidInput', 'visLEO_only.t_arr must match t_arr.');
end
if ~isempty(visGNSS) && isstruct(visGNSS) && isfield(visGNSS, 't_arr') && ...
        ~isequal(visGNSS.t_arr, t_arr)
    error('TWRNFC:navperf:InvalidInput', 'visGNSS.t_arr must match t_arr.');
end

vis = visLEO_only.visible;
sat = double(visLEO_only.meta.sat_ecef);
user = double(visLEO_only.meta.user_ecef);

[Ngrid, Nsat, Nt] = size(vis);
if size(sat, 2) ~= Nsat || size(sat, 3) ~= Nt
    error('TWRNFC:navperf:InvalidInput', 'sat_ecef size mismatch with .visible.');
end
if size(user, 2) ~= Ngrid
    error('TWRNFC:navperf:InvalidInput', 'user_ecef must be 3×Ngrid.');
end

proxy = zeros(Ngrid, 1);

% LOOP-JUSTIFIED: Ngrid/ Nsat are O(10²), Nt is O(10³); no grid-sized inner dimensions.
for g = 1:Ngrid
    vals = [];
    ug = user(:, g);
    for s = 1:Nsat
        idx = find(squeeze(vis(g, s, :)));
        idx = idx(:);
        if numel(idx) < 2
            continue
        end
        U = zeros(3, numel(idx));
        for k = 1:numel(idx)
            ti = idx(k);
            los = sat(:, s, ti) - ug;
            rn = norm(los);
            if rn < 1 || ~isfinite(rn)
                continue
            end
            U(:, k) = los ./ rn;
        end
        vv = mean(var(U, 0, 2));
        if isfinite(vv)
            vals(end + 1, 1) = vv; %#ok<AGROW>
        end
    end
    if isempty(vals)
        proxy(g) = 0;
    else
        proxy(g) = mean(vals); %#ok<NASGU>
    end
end

conv = struct('proxy', proxy, 't_arr', t_arr);

end
