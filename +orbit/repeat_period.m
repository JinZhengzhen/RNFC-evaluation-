function Tr = repeat_period(Np, Nd)
%REPEAT_PERIOD  Ground-repeat period Tr from integers Np and Nd.
%
%   Detailed description in ARCHITECTURE.md §2.1 (M1). For RNFC RGT design,
%   this implementation uses Tr = Nd * T_sidereal_day.
%
%   INPUTS
%     Np  Integer orbit revolutions per repeat (—).
%     Nd  Integer Earth rotations per repeat (—).
%
%   OUTPUTS
%     Tr  Repeat period (s).
%
%   See also: orbit.rgt_semi_major_axis.
%
%   References:
%     [1] He et al., IEEE TAES 61(5), 2025. Eq. (2).
%
% See ARCHITECTURE.md §2.1

arguments
    Np (1,1) double
    Nd (1,1) double
end

if ~(isfinite(Np) && isfinite(Nd) && Np > 0 && Nd > 0 && Np == fix(Np) && Nd == fix(Nd))
    error('TWRNFC:orbit:InvalidRepeatFactor', ...
        'Np and Nd must be positive finite integers.');
end

if gcd(Np, Nd) ~= 1
    error('TWRNFC:orbit:InvalidRepeatFactor', ...
        'Np and Nd must be coprime (gcd(Np,Nd)=1).');
end

T_sidereal_day = 86164.0905; % s, WGS84-compatible convention in project spec

% Eq. (2) in [He et al. 2025]: Tr = Np*Tp = Nd*Td.
% RNFC convention here uses Td ≈ T_sidereal_day (ARCHITECTURE.md §2.1 context).
Tr = Nd .* T_sidereal_day;

end
