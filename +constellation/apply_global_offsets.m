function cOut = apply_global_offsets(cIn, RAAN_global_offset_deg, M_global_offset_deg)
%APPLY_GLOBAL_OFFSETS  Rotate all satellites by common RAAN/M offsets.
%
%   cOut = constellation.apply_global_offsets(cIn, dRAAN_deg, dM_deg)
%   preserves the constellation's relative geometry and only changes the
%   absolute phase of every satellite.

arguments
    cIn (1,1) struct
    RAAN_global_offset_deg (1,1) double = 0
    M_global_offset_deg (1,1) double = 0
end

if ~isfield(cIn, 'sats') || isempty(cIn.sats)
    error('TWRNFC:constellation:InvalidInput', 'constellation.sats must be non-empty.');
end

cOut = cIn;
dRAAN = deg2rad(RAAN_global_offset_deg);
dM = deg2rad(M_global_offset_deg);

for k = 1:numel(cOut.sats)
    if ~isfield(cOut.sats(k), 'coe')
        error('TWRNFC:constellation:InvalidInput', 'Each satellite must include .coe.');
    end
    coe = cOut.sats(k).coe;
    if ~isfield(coe, 'RAAN') || ~isfield(coe, 'M')
        error('TWRNFC:constellation:InvalidInput', 'Each .coe must include RAAN and M.');
    end
    cOut.sats(k).coe.RAAN = local_wrap_2pi(coe.RAAN + dRAAN);
    cOut.sats(k).coe.M = local_wrap_2pi(coe.M + dM);
end

if ~isfield(cOut, 'meta') || ~isstruct(cOut.meta)
    cOut.meta = struct();
end
cOut.meta.RAAN_global_offset_deg = RAAN_global_offset_deg;
cOut.meta.M_global_offset_deg = M_global_offset_deg;

end

function x = local_wrap_2pi(x)
x = mod(x, 2*pi);
x(x < 0) = x(x < 0) + 2*pi;
end
