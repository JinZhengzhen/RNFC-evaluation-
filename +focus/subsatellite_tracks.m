function tracks = subsatellite_tracks(constellation, t_arr)
%SUBSATELLITE_TRACKS  Sub-satellite longitude/latitude tracks for LEO constellations.

arguments
    constellation (1,1) struct
    t_arr (:,1) datetime
end

if ~isfield(constellation, 'sats') || isempty(constellation.sats)
    error('TWRNFC:focus:InvalidInput', 'constellation.sats must be non-empty.');
end
if ~isfield(constellation, 'epoch_utc') || ~isdatetime(constellation.epoch_utc)
    error('TWRNFC:focus:InvalidInput', 'constellation.epoch_utc must be a datetime.');
end
if isempty(t_arr.TimeZone)
    error('TWRNFC:focus:InvalidInput', 't_arr must have a TimeZone.');
end

mu = 3.986004418e14;
sats = constellation.sats(:);
Nsat = numel(sats);
Nt = numel(t_arr);
tSec = seconds(t_arr - constellation.epoch_utc);
coe0 = local_pack_coe(sats);
coeT = orbit.propagate_J2_mean(coe0, tSec);

Nrow = Nsat * Nt;
sat_id = zeros(Nrow, 1);
t_utc = repmat(t_arr(1), Nrow, 1);
lon_deg = nan(Nrow, 1);
lat_deg = nan(Nrow, 1);
altitude_km = nan(Nrow, 1);

rr = 0;
for isat = 1:Nsat
    for it = 1:Nt
        rr = rr + 1;
        coe = struct('a', coeT.a(isat, it), 'e', coeT.e(isat, it), ...
            'i', coeT.i(isat, it), 'RAAN', coeT.RAAN(isat, it), ...
            'argp', coeT.argp(isat, it), 'M', coeT.M(isat, it));
        rEci = orbit.kep2cart(coe, mu);
        rEcef = orbit.eci2ecef_matrix(t_arr(it)) * rEci;
        llh = orbit.ecef2geodetic(double(rEcef));
        sat_id(rr) = isat;
        t_utc(rr) = t_arr(it);
        lon_deg(rr) = local_wrap_lon(rad2deg(llh(2)));
        lat_deg(rr) = rad2deg(llh(1));
        altitude_km(rr) = llh(3) / 1e3;
    end
end

tracks = table(sat_id, t_utc, lon_deg, lat_deg, altitude_km);

end

function coe = local_pack_coe(sats)
n = numel(sats);
coe = struct('a', zeros(n,1), 'e', zeros(n,1), 'i', zeros(n,1), ...
    'RAAN', zeros(n,1), 'argp', zeros(n,1), 'M', zeros(n,1));
for k = 1:n
    if ~isfield(sats(k), 'coe')
        error('TWRNFC:focus:InvalidInput', 'Each satellite must include .coe.');
    end
    s = sats(k).coe;
    coe.a(k) = s.a; coe.e(k) = s.e; coe.i(k) = s.i;
    coe.RAAN(k) = s.RAAN; coe.argp(k) = s.argp; coe.M(k) = s.M;
end
end

function lon = local_wrap_lon(lon)
lon = mod(lon + 180, 360) - 180;
end
