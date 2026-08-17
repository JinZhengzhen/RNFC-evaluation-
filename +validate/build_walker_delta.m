function c = build_walker_delta(Ns, P, S, F, a, e, i_rad, argp, epoch_utc)
%BUILD_WALKER_DELTA  Public entry to Walker Δ ephemerides (wraps private implementation).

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

c = walker_delta_to_constellation(Ns, P, S, F, a, e, i_rad, argp, epoch_utc);

end
