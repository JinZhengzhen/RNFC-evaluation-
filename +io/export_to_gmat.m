function export_to_gmat(rnfc_params, filepath)
%EXPORT_TO_GMAT  Minimal GMAT script: spacecraft Keplerian + propagator + report.
%
%   rnfc_params — RNFCParams (§2.2); optional .I_deg (default 80), .epoch_utc.
%   Uses EarthFixed for ITRF-style ECEF initial state (GMAT naming).

arguments
    rnfc_params (1, 1) struct
    filepath (1, 1) string
end

req = {'Ns', 'Np', 'Nd', 'NOmega', 'Fn', 'Fd', 'Fh', 'eta', 'k_shift'};
for r = 1:numel(req)
    if ~isfield(rnfc_params, req{r})
        error('TWRNFC:io:InvalidInput', 'rnfc_params missing .%s.', req{r});
    end
end
I_deg = 80;
if isfield(rnfc_params, 'I_deg')
    I_deg = double(rnfc_params.I_deg);
end
a = orbit.rgt_semi_major_axis(rnfc_params.Np, rnfc_params.Nd, deg2rad(I_deg));
orbit_common = struct('a', a, 'e', 0.001, 'i', deg2rad(I_deg), 'argp', 0);
c = rnfc.params_to_constellation(rnfc_params, orbit_common);
if isfield(rnfc_params, 'epoch_utc') && ~isempty(rnfc_params.epoch_utc)
    epoch = rnfc_params.epoch_utc;
else
    epoch = c.epoch_utc;
end
if ~isa(epoch, 'datetime')
    error('TWRNFC:io:InvalidInput', 'epoch_utc must be datetime UTC.');
end
epoch.TimeZone = 'UTC';

out = filepath;
if ~endsWith(lower(out), ".script")
    out = out + ".script";
end
out = string(resolve_write_path(out));
d = fileparts(char(out));
if ~isempty(d) && ~isfolder(d)
    mkdir(d);
end

fid = fopen(char(out), 'w');
if fid < 0
    error('TWRNFC:io:WriteFailed', 'Cannot open %s.', out);
end
cl = onCleanup(@() fclose(fid));

fprintf(fid, '%% Auto-generated RNFC -> GMAT (TW-RNFC-LEO)\n');
fprintf(fid, 'GMAT SolarSystem.EphemerisSource = ''DE405'';\n');
fprintf(fid, 'GMAT SolarSystem.Earth.PotentialFile = ''JGM3'';\n\n');

for k = 1:numel(c.sats)
    sc = sprintf('SC%d', k);
    co = c.sats(k).coe;
    TA = meanAnomalyToTrueAnomaly(co.M, co.e);
    fprintf(fid, 'Create Spacecraft %s\n', sc);
    fprintf(fid, '%s.DateFormat = UTCGregorian;\n', sc);
    fprintf(fid, '%s.Epoch = ''%s'';\n', sc, char(epoch, 'yyyy-MM-dd HH:mm:ss.SSS'));
    fprintf(fid, '%s.CoordinateSystem = EarthFixed;\n', sc);
    fprintf(fid, '%s.DisplayStateType = Keplerian;\n', sc);
    fprintf(fid, '%s.SMA = %.12g;\n', sc, co.a / 1000);
    fprintf(fid, '%s.ECC = %.12g;\n', sc, co.e);
    fprintf(fid, '%s.INC = %.12g;\n', sc, rad2deg(co.i));
    fprintf(fid, '%s.RAAN = %.12g;\n', sc, rad2deg(co.RAAN));
    fprintf(fid, '%s.AOP = %.12g;\n', sc, rad2deg(co.argp));
    fprintf(fid, '%s.TA = %.12g;\n', sc, rad2deg(TA));
    fprintf(fid, '\n');
end

fprintf(fid, 'Create Propagator DefaultProp;\n');
fprintf(fid, 'DefaultProp.Type = RungeKutta89;\n');
fprintf(fid, 'DefaultProp.InitialStepSize = 60;\n');
fprintf(fid, 'DefaultProp.Accuracy = 1e-12;\n');
fprintf(fid, 'DefaultProp.MinStep = 0.001;\n');
fprintf(fid, 'DefaultProp.MaxStep = 2700;\n');
fprintf(fid, 'DefaultProp.EpochFormat = UTCGregorian;\n');
fprintf(fid, 'DefaultProp.Epoch = ''%s'';\n', char(epoch, 'yyyy-MM-dd HH:mm:ss.SSS'));

fprintf(fid, '\nCreate ReportFile Rpt;\n');
fprintf(fid, 'Rpt.Filenamereport = ''GMAT_RNFC_report.txt'';\n');
fprintf(fid, 'Rpt.Add = {SC1.EarthFixed.X, SC1.EarthFixed.Y, SC1.EarthFixed.Z};\n');
fprintf(fid, 'Rpt.WriteReport = true;\n');

end

function TA = meanAnomalyToTrueAnomaly(M, e)
M = mod(M, 2 * pi);
E = M;
for iter = 1:40
    E_prev = E;
    E = M + e * sin(E);
    if abs(E - E_prev) < 1e-14
        break;
    end
end
TA = 2 * atan2(sqrt(1 + e) * sin(E / 2), sqrt(1 - e) * cos(E / 2));
TA = mod(TA, 2 * pi);
end
