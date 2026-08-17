function [En, Ed] = bezout(Fn, Fd)
%BEZOUT  Integer coefficients for Bézout identity En*Fn + Ed*Fd = 1 (coprime Fn, Fd).
%
%   Solves for En, Ed with En·Fn + Ed·Fd = 1 when gcd(Fn,Fd) = 1 (He et al. 2025 Eq. (5));
%   prerequisite for rnfc.config_number. Uses MATLAB extended gcd (Knuth TAOCP Vol. 2 §4.5.2).
%
%   INPUTS
%     Fn  Coprime positive integer phasing parameter (—), scalar double.
%     Fd  Coprime positive integer phasing parameter (—), scalar double.
%
%   OUTPUTS
%     En  Bézout coefficient (—), scalar double integer-valued.
%     Ed  Bézout coefficient (—), scalar double integer-valued.
%
%   See also: rnfc.config_number, rnfc.sat_per_plane.
%
%   References:
%     [1] He et al., IEEE TAES 61(5), 2025. Eq. (5).
%     [2] Knuth, The Art of Computer Programming, Vol. 2, §4.5.2 (Extended Euclidean Algorithm).
%
% See ARCHITECTURE.md §2.2

% Arguments avoid {mustBeFinite} so NaN reaches explicit InvalidInput (tests § Test 4).
arguments
    Fn (1,1) double
    Fd (1,1) double
end

if ~isfinite(Fn) || ~isfinite(Fd)
    error('TWRNFC:rnfc:InvalidInput', 'Fn and Fd must be finite (no NaN/Inf).');
end

if Fn <= 0 || Fd <= 0
    error('TWRNFC:rnfc:InvalidInput', 'Fn and Fd must be positive integers.');
end

if Fn ~= floor(Fn) || Fd ~= floor(Fd)
    error('TWRNFC:rnfc:InvalidInput', 'Fn and Fd must be integers.');
end

[g, En, Ed] = gcd(Fn, Fd); % Knuth §4.5.2; Bézout coefficients via built-in extended gcd

if g ~= 1
    error('TWRNFC:rnfc:NotCoprime', 'gcd(Fn,Fd) must be 1 for En*Fn+Ed*Fd=1 (He et al. 2025 Eq. (5)).');
end

En = double(En);
Ed = double(Ed);

end
