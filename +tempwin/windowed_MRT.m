function mrt_w = windowed_MRT(accessTab, mask, t_arr, opts)
%WINDOWED_MRT  Windowed maximum revisit time: 'cut' or 'span' mode [1].
%
%   cut:  MRT_w = max contiguous duration where (in T) ∧ ¬visible (demand gap).
%   span: among consecutive access pairs (t_a,t_b), max (t_b−t_a) iff open interval
%         intersects demand window union; requires opts.window_spec (+ opts.location).

arguments
    accessTab (1,1) struct
    mask (:,1) {mustBeA(mask, 'logical')}
    t_arr (:,1) datetime
    opts (1,1) struct
end

if ~isfield(accessTab, 'visible')
    error('TWRNFC:tempwin:InvalidInput', 'accessTab.visible required.');
end
vis = accessTab.visible;
sz = size(vis);
if numel(sz) ~= 3
    error('TWRNFC:tempwin:InvalidInput', 'visible must be Ngrid×Nsat×Nt.');
end
Ngrid = sz(1);
Nt = sz(3);

if numel(mask) ~= Nt || numel(t_arr) ~= Nt
    error('TWRNFC:tempwin:InvalidInput', 'mask and t_arr must be Nt×1.');
end

if isfield(accessTab, 't_arr') && ~isempty(accessTab.t_arr) && isdatetime(accessTab.t_arr)
    if numel(accessTab.t_arr) ~= Nt
        error('TWRNFC:tempwin:InvalidInput', 'accessTab.t_arr length mismatch.');
    end
    if max(abs(seconds(t_arr(:) - accessTab.t_arr(:)))) > max(1e-3, 1e-9 * seconds(t_arr(end) - t_arr(1)))
        error('TWRNFC:tempwin:InvalidInput', 't_arr must match accessTab.t_arr.');
    end
end

mode = "cut";
if isfield(opts, 'mode')
    mode = lower(string(opts.mode));
end
if ~(mode == "cut" || mode == "span")
    error('TWRNFC:tempwin:InvalidInput', 'opts.mode must be cut or span.');
end

t_sec = seconds(t_arr - t_arr(1));
mrt_w = zeros(Ngrid, 1);

if mode == "cut"
    for g = 1:Ngrid
        vis_line = squeeze(any(vis(g, :, :), 2));
        vis_line = logical(vis_line(:));
        if numel(vis_line) ~= Nt
            error('TWRNFC:tempwin:InvalidState', 'visibility row length mismatch.');
        end
        prob = mask(:) & ~vis_line;
        mrt_w(g) = max_demand_gap_seconds(prob, t_sec);
    end
else
    if ~isfield(opts, 'window_spec')
        error('TWRNFC:tempwin:InvalidInput', 'span mode requires opts.window_spec (define_window spec).');
    end
    wspec = opts.window_spec;
    wloc = struct();
    if isfield(opts, 'location')
        wloc = opts.location;
    end
    for g = 1:Ngrid
        vis_line = squeeze(any(vis(g, :, :), 2));
        vis_line = logical(vis_line(:).');
        idx = find(vis_line);
        if numel(idx) < 2
            mrt_w(g) = 0;
            continue
        end
        best = 0;
        for k = 1:numel(idx) - 1
            ia = idx(k);
            ib = idx(k + 1);
            dt = t_sec(ib) - t_sec(ia);
            if dt <= 0
                continue
            end
            if open_interval_intersects_window(t_arr(ia), t_arr(ib), wspec, wloc)
                best = max(best, dt);
            end
        end
        mrt_w(g) = best;
    end
end

end

function mg = max_demand_gap_seconds(prob, t_sec)

prob = logical(prob(:));
Nt = numel(prob);
if Nt < 2
    mg = 0;
    return
end

d = diff([0; prob; 0]);
st = find(d == 1);
en = find(d == -1) - 1;
gaps = zeros(0, 1);

for r = 1:numel(st)
    i0 = st(r);
    i1 = en(r);
    if i0 > Nt || i1 > Nt || i0 < 1 || i1 < i0
        continue
    end
    if i1 < Nt
        g = t_sec(i1 + 1) - t_sec(i0);
    else
        g = t_sec(Nt) - t_sec(i0);
    end
    gaps(end + 1, 1) = g; %#ok<AGROW>
end

if isempty(gaps)
    mg = 0;
else
    mg = max(gaps);
end

end

function ok = open_interval_intersects_window(ta, tb, wspec, wloc)
% Test a few interior points; dense grid handles most cases.

if tb <= ta
    ok = false;
    return
end
n = min(7, max(2, round(seconds(tb - ta) / 60)));
tt = ta + seconds((1:n)' / (n + 1) * seconds(tb - ta));
ww = tempwin.define_window(wspec, tt, wloc);
ok = any(ww);

end
