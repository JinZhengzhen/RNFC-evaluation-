function r_ecef = bds_almanac_simplified(eph, t_utc)
%BDS_ALMANAC_SIMPLIFIED  Legacy almanac-style BDS position (no harmonic / GEO terms).
%
%   Matches pre-Phase-8-BDS gnss_visibility propagation for regression tests.

arguments
    eph (1,1) struct
    t_utc (:,1) datetime
end

mu = 3.986004418e14;
omegaE = 7.2921151467e-5;
Nt = numel(t_utc);

a = eph.sqrtA^2;
n_mean = sqrt(mu / a^3);
toe_dt = eph.epoch_utc;
if isempty(toe_dt.TimeZone)
    toe_dt.TimeZone = 'UTC';
end
tk = seconds(t_utc - toe_dt);

M = eph.M0 + n_mean .* tk;
Omega = eph.Omega0 + (eph.OmegaDot - omegaE) .* tk - omegaE .* eph.toa;

a_f = repmat(a, Nt, 1);
e_f = repmat(eph.e, Nt, 1);
i_f = repmat(eph.i, Nt, 1);
argp_f = repmat(eph.omega, Nt, 1);
RAAN_f = Omega(:);
M_f = M(:);

coe_flat = struct('a', a_f, 'e', e_f, 'i', i_f, 'RAAN', RAAN_f, 'argp', argp_f, 'M', M_f);
[r_flat, ~] = orbit.kep2cart(coe_flat, mu);
r_ecef = reshape(r_flat, 3, Nt);

end
