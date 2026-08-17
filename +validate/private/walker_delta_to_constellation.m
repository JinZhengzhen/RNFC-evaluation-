function c = walker_delta_to_constellation(Ns, P, S, F, a, e, i_rad, argp, epoch_utc)
%WALKER_DELTA_TO_CONSTELLATION  Circular Walker delta: Ω_i = 2π·i/P, M-phase per [2].

arguments
    Ns (1, 1) double {mustBeInteger, mustBePositive}
    P (1, 1) double {mustBeInteger, mustBePositive}
    S (1, 1) double {mustBeInteger, mustBePositive}
    F (1, 1) double {mustBeInteger}
    a (1, 1) double
    e (1, 1) double
    i_rad (1, 1) double
    argp (1, 1) double
    epoch_utc (1, 1) datetime
end

if P * S ~= Ns
    error('TWRNFC:validate:InvalidInput', 'Walker requires P*S == Ns.');
end

sats(Ns) = struct('coe', [], 'id', []);
idx = 1;
for p = 0:(P - 1)
    RAAN = 2 * pi * p / P;
    for s = 0:(S - 1)
        M = 2 * pi * s / S + 2 * pi * double(F) / double(Ns) * p;
        sats(idx).coe = struct('a', a, 'e', e, 'i', i_rad, ...
            'RAAN', RAAN, 'argp', argp, 'M', mod(M, 2 * pi));
        sats(idx).id = idx;
        idx = idx + 1;
    end
end
c = struct('sats', sats, 'epoch_utc', epoch_utc);

end
