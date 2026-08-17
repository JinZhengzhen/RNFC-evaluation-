function fomW = weighted_fom(fom, mask, mode)
%WEIGHTED_FOM  Restrict or mask-weight a FOM tensor [1].
%
%   mode 'restrict': fom .* mask_broadcast (outside window → 0 / NaN for divide)
%   mode 'weight':   For last dimension Nt matching mask, sum(fom.*m,dim)/sum(m)

arguments
    fom
    mask {mustBeA(mask, 'logical')}
    mode (1,1) string
end

m = logical(mask(:).');
md = lower(strtrim(mode));

if md == "restrict"
    fomW = apply_mask_restrict(fom, m);
elseif md == "weight"
    fomW = apply_mask_weight(fom, m);
else
    error('TWRNFC:tempwin:InvalidInput', 'mode must be restrict or weight.');
end

end

function y = apply_mask_restrict(fom, mrow)

if ~isnumeric(fom)
    error('TWRNFC:tempwin:InvalidInput', 'restrict mode requires numeric fom.');
end
sz = size(fom);
nd = numel(sz);
Nt = sz(end);
if numel(mrow) ~= Nt
    error('TWRNFC:tempwin:InvalidInput', 'fom last dimension must match mask length.');
end
v = reshape(mrow, [ones(1, nd - 1), Nt]);
y = fom .* v;

end

function y = apply_mask_weight(fom, mrow)

if ~isnumeric(fom)
    error('TWRNFC:tempwin:InvalidInput', 'weight mode requires numeric fom.');
end
sz = size(fom);
nd = numel(sz);
Nt = sz(end);
if numel(mrow) ~= Nt
    error('TWRNFC:tempwin:InvalidInput', 'fom last dimension must match mask length.');
end
v = reshape(mrow, [ones(1, nd - 1), Nt]);
wm = sum(mrow);
if wm <= 0
    error('TWRNFC:tempwin:InvalidInput', 'sum(mask) must be positive.');
end
y = sum(fom .* v, nd) ./ wm;

end
