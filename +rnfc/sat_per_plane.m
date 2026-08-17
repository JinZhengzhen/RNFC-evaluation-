function Nso = sat_per_plane(NOmega, Fn, Fd, Fh, Nd)
%SAT_PER_PLANE  Satellites per orbital plane N_so from RNFC integers (He et al. 2025 Eq. (13)).
%
%   Nso = Nd / gcd(Nd, arg),  arg = NOmega*Fn + Fd*Fh. Integer division exact since g | Nd.
%   Input contract matches rnfc.config_number (same domain constraints).
%
%   INPUTS
%     NOmega  Restricted RAAN plane count N_Ω (—), positive integer scalar.
%     Fn      Phasing integer (—), positive integer with 1 ≤ Fn ≤ Fd and gcd(Fn,Fd)=1.
%     Fd      Denominator integer (—), integer ≥ 1.
%     Fh      Altitude-related index (—), integer with 0 ≤ Fh ≤ Nd−1 (Eq. (3) range).
%     Nd      Repeat integer from Np/Nd (—), positive integer.
%
%   OUTPUTS
%     Nso     Satellites per plane (—), positive integer scalar double; always divides Nd.
%
%   See also: rnfc.config_number.
%
%   References:
%     [1] He et al., IEEE TAES 61(5), 2025. Eq. (13).
%
% See ARCHITECTURE.md §2.2

arguments
    NOmega (1,1) double
    Fn (1,1) double
    Fd (1,1) double
    Fh (1,1) double
    Nd (1,1) double
end

if ~isfinite(NOmega) || ~isfinite(Fn) || ~isfinite(Fd) || ~isfinite(Fh) || ~isfinite(Nd)
    error('TWRNFC:rnfc:InvalidInput', 'All inputs must be finite (no NaN/Inf).');
end

if NOmega ~= floor(NOmega) || Fn ~= floor(Fn) || Fd ~= floor(Fd) || Fh ~= floor(Fh) || Nd ~= floor(Nd)
    error('TWRNFC:rnfc:InvalidInput', 'All inputs must be integers.');
end

if NOmega < 1 || Fn < 1 || Fd < 1 || Nd < 1
    error('TWRNFC:rnfc:InvalidInput', 'NOmega, Fn, Fd, Nd must be positive integers.');
end

if Fn > Fd
    error('TWRNFC:rnfc:InvalidInput', 'Fn must satisfy 1 ≤ Fn ≤ Fd.');
end

if gcd(Fn, Fd) ~= 1
    error('TWRNFC:rnfc:NotCoprime', 'Require gcd(Fn,Fd) = 1 (He et al. 2025).');
end

if Fh < 0 || Fh > Nd - 1
    error('TWRNFC:rnfc:InvalidInput', 'Fh must satisfy 0 ≤ Fh ≤ Nd−1 (Eq. (3)).');
end

arg = NOmega * Fn + Fd * Fh; % He et al. 2025, Eq. (13)
g = gcd(Nd, arg);
Nso = double(idivide(int64(Nd), int64(g))); % Nd/gcd(Nd,arg); g | Nd ⇒ exact quotient

end
