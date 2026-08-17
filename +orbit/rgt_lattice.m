function T = rgt_lattice(varargin)
%RGT_LATTICE  Enumerate LEO-compatible repeating-ground-track candidates.
%
%   T = orbit.rgt_lattice(opts) returns coprime Np/Nd candidates whose RGT
%   semi-major axes fall inside the requested altitude band. This is a
%   design-space helper only; it does not replace manually configured RGT
%   sweeps.
%
%   Options:
%     Nd_range            default 1:6
%     altitude_km_bounds  default [300 1500]
%     inclination_deg     default 80
%     ecc                 default 0.001
%     argp_deg            default 0
%     Np_max              default derived from Nd_range
%     include_invalid     default false

opts = local_parse_opts(varargin{:});

R_EARTH = 6378137.0; % m, WGS84
MU_EARTH = 3.986004418e14; % m^3/s^2

rows = repmat(local_blank_row(), 0, 1);
rr = 0;
incRad = deg2rad(opts.inclination_deg);
argpRad = deg2rad(opts.argp_deg);

for iNd = 1:numel(opts.Nd_range)
    Nd = double(opts.Nd_range(iNd));
    for Np = 1:opts.Np_max
        if gcd(Np, Nd) ~= 1
            continue
        end
        row = local_blank_row();
        row.Np = Np;
        row.Nd = Nd;
        row.inclination_deg = opts.inclination_deg;
        row.ecc = opts.ecc;
        row.argp_deg = opts.argp_deg;
        row.repeat_days = Nd;
        row.orbits_per_day = Np / Nd;
        try
            a = orbit.rgt_semi_major_axis(Np, Nd, incRad, ...
                'eccentricity', opts.ecc, 'argp_rad', argpRad);
            row.semi_major_axis_m = a;
            row.altitude_km = (a - R_EARTH) / 1e3;
            row.orbital_period_min = 2 * pi * sqrt(a^3 / MU_EARTH) / 60;
            inBand = row.altitude_km >= opts.altitude_km_bounds(1) && ...
                row.altitude_km <= opts.altitude_km_bounds(2);
            row.valid = inBand;
            if inBand
                row.reject_reason = "";
            else
                row.reject_reason = "altitude_out_of_bounds";
            end
        catch ME
            row.valid = false;
            row.reject_reason = string(ME.identifier);
        end
        if row.valid || opts.include_invalid
            rr = rr + 1;
            rows(rr, 1) = row; %#ok<AGROW>
        end
    end
end

if isempty(rows)
    T = struct2table(local_blank_row());
    T = T([], :);
else
    T = struct2table(rows);
    T = sortrows(T, {'Nd', 'Np'});
end

end

function row = local_blank_row()
row = struct( ...
    'Np', NaN, ...
    'Nd', NaN, ...
    'semi_major_axis_m', NaN, ...
    'altitude_km', NaN, ...
    'repeat_days', NaN, ...
    'orbital_period_min', NaN, ...
    'orbits_per_day', NaN, ...
    'inclination_deg', NaN, ...
    'ecc', NaN, ...
    'argp_deg', NaN, ...
    'valid', false, ...
    'reject_reason', "");
end

function opts = local_parse_opts(varargin)
opts = struct( ...
    'Nd_range', 1:6, ...
    'altitude_km_bounds', [300 1500], ...
    'inclination_deg', 80, ...
    'ecc', 0.001, ...
    'argp_deg', 0, ...
    'Np_max', NaN, ...
    'include_invalid', false);

if nargin == 1 && isstruct(varargin{1})
    opts = local_merge(opts, varargin{1});
elseif nargin > 0
    if mod(nargin, 2) ~= 0
        error('TWRNFC:orbit:InvalidInput', 'Options must be a struct or name-value pairs.');
    end
    for k = 1:2:nargin
        opts.(char(varargin{k})) = varargin{k + 1};
    end
end

opts.Nd_range = unique(double(opts.Nd_range(:).'), 'stable');
opts.Nd_range = opts.Nd_range(isfinite(opts.Nd_range) & opts.Nd_range >= 1 & opts.Nd_range == floor(opts.Nd_range));
if isempty(opts.Nd_range)
    error('TWRNFC:orbit:InvalidInput', 'Nd_range must contain positive integers.');
end

opts.altitude_km_bounds = double(opts.altitude_km_bounds(:).');
if numel(opts.altitude_km_bounds) ~= 2 || any(~isfinite(opts.altitude_km_bounds)) || ...
        opts.altitude_km_bounds(1) >= opts.altitude_km_bounds(2)
    error('TWRNFC:orbit:InvalidInput', 'altitude_km_bounds must be [min max].');
end

if ~isfinite(opts.inclination_deg) || opts.inclination_deg < 0 || opts.inclination_deg > 180
    error('TWRNFC:orbit:InvalidInput', 'inclination_deg must be in [0, 180].');
end
if ~isfinite(opts.ecc) || opts.ecc < 0 || opts.ecc >= 1
    error('TWRNFC:orbit:InvalidInput', 'ecc must satisfy 0 <= ecc < 1.');
end
if ~isfinite(opts.argp_deg)
    error('TWRNFC:orbit:InvalidInput', 'argp_deg must be finite.');
end
if ~isfinite(opts.Np_max)
    opts.Np_max = max(ceil(25 * max(opts.Nd_range)), 120);
end
opts.Np_max = double(opts.Np_max);
if opts.Np_max < 1 || opts.Np_max ~= floor(opts.Np_max)
    error('TWRNFC:orbit:InvalidInput', 'Np_max must be a positive integer.');
end
opts.include_invalid = logical(opts.include_invalid);
end

function out = local_merge(base, extra)
out = base;
names = fieldnames(extra);
for k = 1:numel(names)
    out.(names{k}) = extra.(names{k});
end
end
