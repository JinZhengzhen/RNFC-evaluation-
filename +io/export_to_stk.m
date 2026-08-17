function export_to_stk(constellation, t_arr, filepath)
%EXPORT_TO_STK  STK ASCII .sat with classical elements (stk.v.11.0 style).
%
%   Epoch taken from t_arr(1) UTC; elements from constellation.sats(k).coe.
%   Semi-major axis in km; angles in degrees (Mean Anomaly).

arguments
    constellation (1, 1) struct
    t_arr (:, 1) datetime
    filepath (1, 1) string
end

if ~isfield(constellation, 'sats') || isempty(constellation.sats)
    error('TWRNFC:io:InvalidInput', 'constellation.sats required.');
end
if any(~strcmpi(string(t_arr.TimeZone), "UTC"))
    error('TWRNFC:io:InvalidInput', 't_arr must be UTC.');
end

out = filepath;
if ~endsWith(lower(out), ".sat")
    out = out + ".sat";
end
out = string(resolve_write_path(out));
d = fileparts(char(out));
if ~isempty(d) && ~isfolder(d)
    mkdir(d);
end

epoch = t_arr(1);
epochStr = string(char(epoch, 'dd MMM yyyy HH:mm:ss.SSS')) + " UTCG";

fid = fopen(char(out), 'w');
if fid < 0
    error('TWRNFC:io:WriteFailed', 'Cannot open %s.', out);
end
cleaner = onCleanup(@() fclose(fid));
fprintf(fid, 'stk.v.11.0\n');

Nsat = numel(constellation.sats);
for k = 1:Nsat
    c = constellation.sats(k).coe;
    req = {'a', 'e', 'i', 'RAAN', 'argp', 'M'};
    if ~all(isfield(c, req))
        error('TWRNFC:io:InvalidInput', 'sats(%d).coe incomplete.', k);
    end
    sma_km = c.a / 1000;
    fprintf(fid, 'BEGIN Satellite\n');
    fprintf(fid, '    Name Sat%04d\n', k);
    fprintf(fid, '    BEGIN Classical\n');
    fprintf(fid, '        J2000Name J2000\n');
        fprintf(fid, '        Epoch %s\n', char(epochStr));
    fprintf(fid, '        CoordSystem J2000\n');
    fprintf(fid, '        SemiMajorAxis %.9g km\n', sma_km);
    fprintf(fid, '        Eccentricity %.9g\n', c.e);
    fprintf(fid, '        Inclination %.9g deg\n', rad2deg(c.i));
    fprintf(fid, '        RAAN %.9g deg\n', rad2deg(c.RAAN));
    fprintf(fid, '        ArgOfPerigee %.9g deg\n', rad2deg(c.argp));
    fprintf(fid, '        MeanAnomaly %.9g deg\n', rad2deg(c.M));
    fprintf(fid, '    END Classical\n');
    fprintf(fid, 'END Satellite\n\n');
end

end
