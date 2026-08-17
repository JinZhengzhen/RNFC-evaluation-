function coe0 = pack_coe_row(sats)
%PACK_COE_ROW  Scalar COE struct with N×1 element vectors from constellation.sats.

arguments
    sats (:, 1) struct
end

Nsat = numel(sats);
req = {'a', 'e', 'i', 'RAAN', 'argp', 'M'};
coe0 = struct('a', zeros(Nsat, 1), 'e', zeros(Nsat, 1), 'i', zeros(Nsat, 1), ...
    'RAAN', zeros(Nsat, 1), 'argp', zeros(Nsat, 1), 'M', zeros(Nsat, 1));
for k = 1:Nsat
    c = sats(k).coe;
    if ~all(isfield(c, req))
        error('TWRNFC:viz:InvalidInput', 'sats(%d).coe missing required COE fields.', k);
    end
    coe0.a(k) = c.a;
    coe0.e(k) = c.e;
    coe0.i(k) = c.i;
    coe0.RAAN(k) = c.RAAN;
    coe0.argp(k) = c.argp;
    coe0.M(k) = c.M;
end

end
