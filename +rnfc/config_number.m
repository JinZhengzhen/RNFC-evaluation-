function Nc = config_number(NOmega, Fn, Fd, Fh, Nd)
%CONFIG_NUMBER  RNFC configuration number Nc from phasing integers (He et al. 2025 Eq. (12)).
%
%   Nc = mod( En * arg / gcd(Nd, arg), Fd ),  arg = NOmega*Fn + Fd*Fh,
%   with En from Bézout En*Fn + Ed*Fd = 1 (rnfc.bezout). Eq. (12) in [1].
%
%   INPUTS
%     NOmega  Restricted RAAN plane count N_Ω (—), positive integer scalar.
%     Fn      Phasing integer (—), positive integer with 1 ≤ Fn ≤ Fd and gcd(Fn,Fd)=1.
%     Fd      Denominator integer (—), integer ≥ 1.
%     Fh      Altitude-related index (—), integer with 0 ≤ Fh ≤ Nd−1 (Eq. (3) range).
%     Nd      Repeat integer from Np/Nd (—), positive integer.
%
%   OUTPUTS
%     Nc      Configuration index in [0, Fd), scalar double integer-valued.
%
%   See also: rnfc.bezout, rnfc.sat_per_plane.
%
%   References:
%     [1] He et al., IEEE TAES 61(5), 2025. Eq. (12); Bézout via Eq. (5).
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

[En, ~] = rnfc.bezout(Fn, Fd); % Eq. (5); NotCoprime should not occur after check above

arg = NOmega * Fn + Fd * Fh; % He et al. 2025, Eq. (12) numerator term
g = gcd(Nd, arg);
% Integer quotient arg/g guaranteed since g | arg (property of gcd).
quotient = double(idivide(int64(arg), int64(g)));
raw = En * quotient; % Eq. (12): En * arg / gcd(Nd, arg)

Nc = double(mod(raw, Fd)); % residue mod Fd, consistent with MATLAB mod for negative raw

end
