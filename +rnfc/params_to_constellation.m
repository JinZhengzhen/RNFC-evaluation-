function const0 = params_to_constellation(params, orbit_common)
%PARAMS_TO_CONSTELLATION  Build Constellation struct from RNFC params and shared orbit elements.
%
%   Calls rnfc.build_omega_M for (Ω, M) per satellite; semimajor axis, eccentricity, inclination,
%   and argument of perigee are copied from orbit_common (He et al. 2025 Eq. (20) context).
%
%   See also: rnfc.build_omega_M, rnfc.enumerate_all, orbit.kep2cart.
%
%   References:
%     [1] He et al., IEEE TAES 61(5), 2025. Eq. (20).
%
% See ARCHITECTURE.md §2.2

arguments
    params (1,1) struct
    orbit_common (1,1) struct
end

R_E = 6378137.0; % m, WGS-84 equatorial radius (orbit module convention)

reqP = {'Ns', 'Np', 'Nd', 'NOmega', 'Fn', 'Fd', 'Fh', 'eta', 'k_shift'};
for r = 1:numel(reqP)
    if ~isfield(params, reqP{r})
        error('TWRNFC:rnfc:InvalidInput', 'params missing required field ''%s''.', reqP{r});
    end
end

reqO = {'a', 'e', 'i', 'argp'};
for r = 1:numel(reqO)
    if ~isfield(orbit_common, reqO{r})
        error('TWRNFC:rnfc:InvalidInput', 'orbit_common missing required field ''%s''.', reqO{r});
    end
end

a = orbit_common.a;
e = orbit_common.e;
i_inc = orbit_common.i;
argp = orbit_common.argp;

if ~isscalar(a) || ~isscalar(e) || ~isscalar(i_inc) || ~isscalar(argp)
    error('TWRNFC:rnfc:InvalidInput', 'orbit_common fields must be scalars.');
end

if ~(isfloat(a) && isfloat(e) && isfloat(i_inc) && isfloat(argp))
    error('TWRNFC:rnfc:InvalidInput', 'orbit_common fields must be double scalars.');
end

if ~isfinite(a) || ~isfinite(e) || ~isfinite(i_inc) || ~isfinite(argp)
    error('TWRNFC:rnfc:InvalidElement', 'orbit_common elements must be finite.');
end

if a <= R_E
    error('TWRNFC:rnfc:InvalidElement', 'Semi-major axis must be greater than Earth equatorial radius (R_E).');
end

if e < 0 || e >= 1
    error('TWRNFC:rnfc:InvalidElement', 'Eccentricity must satisfy 0 <= e < 1.');
end

if i_inc < 0 || i_inc > pi
    error('TWRNFC:rnfc:InvalidElement', 'Inclination must satisfy 0 <= i <= pi rad.');
end

[OmegaM, ~] = rnfc.build_omega_M(params);

if ~isequal(size(OmegaM), [2, params.Ns])
    error('TWRNFC:rnfc:InvalidInput', 'build_omega_M must return a 2×Ns matrix.');
end

Ns = params.Ns;
sats(Ns) = struct('coe', [], 'id', []); %#ok<PRELIM> % 1×Ns struct array

% LOOP-JUSTIFIED: struct array assembly per ARCHITECTURE; Ns is small in RNFC designs.
for k = 1:Ns
    sats(k).coe = struct( ...
        'a', a, ...
        'e', e, ...
        'i', i_inc, ...
        'argp', argp, ...
        'RAAN', OmegaM(1, k), ...
        'M', OmegaM(2, k));
    sats(k).id = k;
end

const0 = struct();
const0.sats = sats;
const0.common = orbit_common;
const0.epoch_utc = datetime(2025, 1, 1, 0, 0, 0, 'TimeZone', 'UTC');
const0.meta = struct('type', 'RNFC', 'params', params, ...
    'Nrange_ratio', params.NOmega / params.Np);

end
