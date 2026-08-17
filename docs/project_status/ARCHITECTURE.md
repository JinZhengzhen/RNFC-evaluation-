# Time-Windowed RNFC for Regional LEO Navigation Augmentation

## Project Architecture Specification (MATLAB R2022b+)

> **READ THIS FIRST.** This document is the single source of truth for the project structure, interfaces, and conventions. Any AI coding agent (Cursor / Copilot / Claude) MUST consult this document before generating or modifying code, and MUST refuse to silently change any signature, dependency, or convention defined herein.

---

## 0. GLOBAL HARD CONSTRAINTS — DO NOT VIOLATE

1. **Unidirectional dependency.** Modules follow the dependency graph in §1.3. Reverse imports are forbidden.
2. **Frozen interfaces.** All public function signatures in §2 are frozen. To change one, update this document first, then ask the user for approval.
3. **SI units everywhere internally.** meters, seconds, radians. Unit conversion ONLY at `+viz/`, `+io/` boundaries.
4. **Time convention.** Internal time = UTC seconds since epoch + Julian Date when needed. Local time appears ONLY inside `+tempwin/` and `+viz/`.
5. **Frame convention.** Default frame = ECI (J2000) unless function name says otherwise. ECI↔ECEF goes through `orbit.eci2ecef_matrix`.
6. **Tensor shape convention.** Visibility / access tensors are `(Ngrid, Nsat, Nt)`. Time arrays are column vectors `Nt × 1`.
7. **Formula provenance.** Every implemented formula MUST carry a comment `% Eq. (XX) in [Author Year]` referencing the paper.
8. **Vectorize.** No explicit loops over time, satellites, or grid points unless justified by a comment `% LOOP-JUSTIFIED: <reason>`.
9. **Test coverage.** Every public function ships with ≥1 unit test in `tests/` and ≥1 boundary test.
10. **Configuration-driven.** No hardcoded paths or scenario parameters. Everything goes through `configs/*.yaml`.
11. **No silent failures.** Use `error('TWRNFC:<id>', '<msg>')` with namespaced IDs.
12. **Reproducibility.** Future publication-oriented runs under `data/paper_results/<run_id>/` carry frozen provenance through `result_manifest.json`, `data_asset_manifest.json`, and a config snapshot. Legacy outputs in `data/results/` remain audit material, not publication evidence.

---

## 1. Top-Level Architecture

### 1.1 Design Philosophy

```

Rigor          → every formula annotated with paper citation

Loose coupling → modules talk only through documented data contracts

Usability      → every module ships a runnable demo

```

TW-RNFC-LEO/

├── README.md

├── ARCHITECTURE.md

├── CODE_STATUS.md

├── RESULT_LEVELS.md

├── DATA_ASSET_MANIFEST.md

├── CLOCK_MODEL_DECISION.md

├── BDS_FILTER_CONTRACT.md

├── setup_paths.m

├── run_all_tests.m

│

├── +orbit/        [M1] Orbital mechanics primitives

├── +rnfc/         [M2] RNFC constellation generator

├── +coverage/     [M3] Geometric coverage analysis

├── +navperf/      [M4] DOP / availability / PPP-proxy

├── +tempwin/      [M5] Time-window weighted FOMs

├── +opt/          [M6] Enumeration & multi-objective optimizer

├── +viz/          [M7] Plotting & figure export

├── +io/           [M8] YAML config + STK/GMAT export

├── +validate/     [M9] Cross-validation against STK & literature

│

├── configs/

├── data/

│   ├── gnss_almanac/

│   ├── region_shapes/

│   ├── results/                 (legacy / working / smoke archive)

│   └── paper_results/            (future paper pipeline root)

│       └── <run_id>/             (future paper run directory)

│           ├── result_manifest.json

│           ├── data_asset_manifest.json

│           ├── config_snapshot/

│           ├── source_data/

│           ├── paper_figures/

│           ├── figure_manifest.json

│           ├── logs/

│           └── reports/

│

├── docs/

├── scripts_paper/               (only candidate paper entry)

├── scripts_legacy/              (isolated legacy drivers; not paper entry)

├── tests/

└── root-level s*.m drivers      (engineering / legacy; not publication entry)

```

### 1.3 Dependency Graph (STRICTLY ENFORCED)

```

                +orbit  (no deps)

                  ↑

        ┌─────────┼─────────┐

     +rnfc    +coverage  +navperf

        ↑         ↑          ↑

        └─────────┼──────────┘

                +tempwin

                  ↑

                +opt

                  ↑

                scripts/

   +viz, +io, +validate are horizontal utilities,

   callable from any upper layer.

```

Reverse dependency = compile-time error. No exceptions.

Paper workflow boundary: `scripts_paper/` orchestrates future publication-oriented runs and may only write into `data/paper_results/<run_id>/`. Root-level `s*.m` drivers and `scripts_legacy/` remain outside the default paper path. `latest.txt` and bare `data/results/*.mat` are not publication inputs.

---

## 2. Module Specifications

> Each module lists: **public signatures** (frozen), **data contracts** (struct fields), **test anchors**.

> AI agents implement bodies; signatures and field names are non-negotiable.

### 2.1 Module M1 — `+orbit/`

#### Public Functions

```matlab

function [r, v]      = orbit.kep2cart(coe, mu)

function coe         = orbit.cart2kep(r, v, mu)

function a           = orbit.rgt_semi_major_axis(Np, Nd, i_inc, opts)

function coe_t       = orbit.propagate_J2_mean(coe0, t_arr, opts)

function R_eci2ecef  = orbit.eci2ecef_matrix(t_utc, opts)

function llh         = orbit.ecef2geodetic(r_ecef)

function [az,el,rng] = orbit.topocentric(r_sat_ecef, llh_obs)

function Tr          = orbit.repeat_period(Np, Nd)

function dOmega      = orbit.J2_node_rate(a, e, i_inc)

function dArgp       = orbit.J2_argp_rate(a, e, i_inc)

function dM          = orbit.J2_mean_motion_correction(a, e, i_inc)

```

#### Data Contract

```matlab

coe = struct( ...

  'a',    [], ... % semi-major axis (m)

  'e',    [], ... % eccentricity

  'i',    [], ... % inclination (rad)

  'RAAN', [], ... % right ascension of ascending node (rad)

  'argp', [], ... % argument of perigee (rad)

  'M',    []  ... % mean anomaly (rad)

);

```

#### Test Anchors

- `kep2cartcart2kep` round-trip ≤ 1e-9 relative error.
- `rgt_semi_major_axis(89, 6, deg2rad(80))` ≈ 6927 km (matches Sec. IV-A of He et al. 2025).
- 14-day J2-mean propagation vs. STK HPOP (J2 only) → < 100 m radial.
- `J2_argp_rate(a=7000000, e=0.001, i=deg2rad(63.4349))` ≈ 0 (critical inclination, Molniya orbit design rationale).

---

### 2.2 Module M2 — `+rnfc/`

#### Public Functions

```matlab

function neckSet     = rnfc.necklace_generate(Nso)

function sym         = rnfc.necklace_symmetry(eta, Nso)

function [En, Ed]    = rnfc.bezout(Fn, Fd)

function Nc          = rnfc.config_number(NOmega, Fn, Fd, Fh, Nd)

function Nso         = rnfc.sat_per_plane(NOmega, Fn, Fd, Fh, Nd)

function valid       = rnfc.consistency_check(eta, k, Fd, Nc, Nso)

function [OmegaM, m] = [rnfc.build](http://rnfc.build)_omega_M(params)

function constSet    = rnfc.enumerate_all(Ns, NpNd, opts)

function const0      = rnfc.params_to_constellation(params, orbit_common)

```

#### Data Contracts

```matlab

RNFCParams = struct( ...

  'Ns',      [], ...

  'Np',      [], ...

  'Nd',      [], ...

  'NOmega',  [], ... % paper symbol N_Ω

  'Fn',      [], ...

  'Fd',      [], ...

  'Fh',      [], ...

  'eta',     [], ... % necklace index set, 1×Nnso

  'k_shift', []  ...

);

Constellation = struct( ...

  'sats',      struct('coe',{}, 'id',{}), ...

  'common',    struct('a',[], 'e',[], 'i',[], 'argp',[]), ...

  'epoch_utc', [], ...

  'meta',      struct('type','RNFC', 'params',[], 'Nrange_ratio',[]) ...

);

```

#### Test Anchors

- Reproduce paper Fig. 4 worked example: `Np/Nd=11/6, NOmega=8, Fd=5, Nc=3, Nso=6, eta=[1,2], k=3`.
- When `NOmega == Np`, output must equal a standard NFC.
- `enumerate_all(20, [89 6], default_opts)` produces > Walker count (qualitatively matches paper Fig. 6 cardinality claim).

#### Formula References (mandatory inline comments)

- Eq. (3), (5), (10), (11), (12), (13), (14), (15), (17), (20) of He et al. 2025.

---

### 2.3 Module M3 — `+coverage/`

#### Public Functions

```matlab

function grid             = coverage.make_grid(region, dlat, dlon, mode)

function region           = coverage.load_region(name)

function [accessTab, sky] = coverage.compute_access(constellation, grid, t_arr, opts)

function fom              = coverage.fom_revisit(accessTab, t_arr, weights)

function visStat          = coverage.visible_stats(accessTab)

```

#### Data Contracts

```matlab

Grid = struct( ...

  'lat',     [], ... % Ngrid×1, rad

  'lon',     [], ... % Ngrid×1, rad

  'alt',     [], ... % Ngrid×1, m (default 0)

  'weights', [], ... % Ngrid×1, area weights summing to region area

  'name',    ''  ...

);

AccessTable = struct( ...

  'visible',   [], ... % logical Ngrid × Nsat × Nt (sparse if memory > 4 GB)

  'elevation', [], ... % single Ngrid × Nsat × Nt, NaN where not visible

  't_arr',     [], ... % Nt×1

  'meta',      struct() ...

);

```

#### Performance Mandates

- Use RGT periodicity: simulate one `Tr = Nd * sidereal_day`, replicate for longer windows.
- Vectorize line-of-sight test using ECEF matmul; avoid per-satellite loops.
- For `Ngrid  Nsat  Nt > 1e8`, use `single` precision and `gpuArray` if available.

#### Test Anchors

- Single-satellite, single-grid-point: max elevation matches manual calculation < 0.01°.
- Replicated RGT coverage statistics ≡ full-time simulation (relative diff < 1e-6).

---

### 2.4 Module M4 — `+navperf/`

#### Public Functions

```matlab

function alm     = navperf.load_gnss_almanac(file, sys)

function visGNSS = navperf.gnss_visibility(alm, grid, t_arr, opts)

function H       = navperf.geometry_matrix(sat_pos_ecef, user_pos_ecef, opts)

function dop     = navperf.compute_DOP(H)

function dopTab  = navperf.dop_timeseries(accessLEO, accessGNSS, grid, t_arr, opts)

function avail   = navperf.availability(dopTab, threshold, mask_window)

function conv    = navperf.ppp_convergence_proxy(visLEO_only, visGNSS, t_arr)

```

#### Data Contracts

```matlab

DOPTable = struct( ...

  'GDOP', [], 'PDOP', [], 'HDOP', [], 'VDOP', [], 'TDOP', [], ...

  'nVis_LEO', [], 'nVis_GNSS', [], 'nVis_total', [], ...

  't_arr', [] ...

);

NavMetrics = struct( ...

  'avail_PDOP6',     [], ...

  'avail_PDOP3',     [], ...

  'mean_PDOP_window',[], ...

  'worst_PDOP_window',[], ...

  'conv_time_proxy', [] ...

);

```

#### Formula Specifications

Single-system geometry row:

```

H_i = [ -ex_i, -ey_i, -ez_i, 1 ]

```

GNSS+LEO joint matrix with separate clock columns:

```

H = [ H_GNSS , 1_NgGNSS , 0_NgGNSS ;

      H_LEO  , 0_NLEO   , 1_NLEO   ]

Q   = inv(H' * H)

GDOP = sqrt(trace(Q))

PDOP = sqrt(Q11+Q22+Q33)

HDOP = sqrt(Q11+Q22)   (in local ENU)

VDOP = sqrt(Q33)

```

#### Test Anchors

- Pure-GPS DOP at known user location matches RTKLIB output within 1%.
- Adding LEO sats must monotonically decrease GDOP (sanity).

---

### 2.5 Module M5 — `+tempwin/`

#### Public Functions

```matlab

function win    = tempwin.define_window(spec, t_arr, location)

function fomW   = tempwin.weighted_fom(fom, mask, mode)

function mrt_w  = tempwin.windowed_MRT(accessTab, mask, t_arr, opts)

function art_w  = tempwin.windowed_ART(accessTab, mask, t_arr, weights)

function avail_w = tempwin.windowed_availability(dopTab, threshold, mask)

```

#### Mathematical Definitions (binding)

Let `T = ⋃ [t_a^k, t_b^k]` be the demand window union, `{t_k^(p)}` the access epochs at grid point p.

**Windowed-MRT (mode='cut')**:

```

MRT_w(p) = max_k  | [t_k^(p), t_{k+1}^(p)] ∩ T |

```

**Windowed-MRT (mode='span')**: gap counts in full, even if extending outside T.

**Windowed-ART (weighted)**:

```

ART_w(p) = ( ∫_T  τ(t) dt ) / |T|

where τ(t) = t − last_access_time(t)

```

#### Pitfalls (MUST handle)

- Simulation length ≥ `lcm(Tr, 1 sidereal_day) × 7` to mitigate local-time drift.
- Time-zone conversion goes through `datetime` with `TimeZone` set; never ad-hoc offsets.
- Cross-window stitching: vectorize via `cumsum(mask) + diff`; no inner loops.

#### Test Anchors

- Synthetic single-satellite, regular access every 1 h, window [7,9]∪[17,19] → MRT_w must equal 1 h (cut) or 22 h (span).

---

### 2.6 Module M6 — `+opt/`

#### Public Functions

```matlab

function [best, allRes]  = opt.exhaustive(designSpace, evalFcn, opts)

function [pareto, hist]  = opt.nsga2_rnfc(designSpace, objFcns, opts)

function space           = [opt.build](http://opt.build)_design_space(bounds)

function objs            = opt.objective_navperf(rnfc_params, scenario)

```

#### Data Contracts

```matlab

DesignSpace = struct( ...

  'Ns_range',     [], ... % [min max]

  'NpNd_set',     {}, ... % cell of [Np Nd]

  'inc_range',    [], ...

  'alpha_range',  [], ...

  'NOmega_mode',  ''  ... % 'enum_all' | 'sweep' | 'fixed_ratio'

);

ParetoFront = struct( ...

  'X',    [], ... % design parameters

  'F',    [], ... % objective values

  'meta', struct() ...

);

```

#### Test Anchors

- `exhaustive` on a 10-point toy space matches a brute-force Python reference.
- `nsga2_rnfc` returns non-dominated solutions only.

---

### 2.7 Module M7 — `+viz/`

```matlab

function viz.plot_omega_M(constellation, varargin)

function viz.plot_groundtrack(constellation, t_arr)

function viz.plot_region_coverage(grid, fom_per_point, region)

function viz.plot_dop_timeseries(dopTab, mask)

function viz.plot_availability_map(grid, avail)

function viz.plot_pareto(pareto)

function viz.export_figure(h, path, opts)

```

All figures must accept a `style` option `'paper'` | `'screen'`) and produce reproducible output.

---

### 2.8 Module M8 — `+io/`

```matlab

function cfg = io.load_yaml(path)

function [io.save](http://io.save)_results(result, path, tag)

function io.export_to_stk(constellation, t_span, path)

function io.export_to_gmat(constellation, path)

```

Use a third-party YAML parser `yamlmatlab` or built-in if R2024a+).

---

### 2.9 Module M9 — `+validate/`

```matlab

function rep = [validate.compare](http://validate.compare)_with_stk(constellation, stk_result_csv)

function rep = validate.numerical_self_check()

function rep = validate.benchmark_walker(scenario)

```

---

## 3. Configuration Schema

`configs/*.yaml` MUST follow this schema:

```yaml

scenario:

  name: <string>

  region: <string>             # 'GBA' | 'global' | 'lat_band:<a>_<b>'

  epoch_utc: <ISO8601>

  duration_days: <integer>

orbit_common:

  Np_Nd_options: [[Np, Nd], ...]

  inc_deg: <float>

  ecc: <float>

  argp_deg: <float>

sensor:

  type: cone

  half_angle_deg: <float>

  min_elevation_deg: <float>

constellation_search:

  Ns_range: [<int>, <int>]

  NOmega_ratio_range: [<float>, <float>]

time_window:

  tz: <IANA tz string>

  daily_intervals: [[h_start, h_end], ...]

navigation:

  reference_gnss:

    - {sys: <GPS|BDS|GAL>, almanac: <path>}

  dop_threshold_PDOP: <float>

objectives:

  - {name: <string>, weight: <float>}

```

---

## 4. Coding Standards

- **MATLAB version**: R2023b minimum. `arguments` block REQUIRED for all public functions.
- **Naming**: `lowerCamel` for variables, `lower_snake` for files within packages, `UpperCamel` for structs and classes.
- **Docstrings**: Each public function starts with a help block:
  ```matlab

  function ... = name(...)

  %NAME  One-line summary.

  %   Detailed description, referencing [ARCHITECTURE.md](http://ARCHITECTURE.md) §x.y.

  %

  %   INPUTS

  %     a   description (units)

  %   OUTPUTS

  %     b   description (units)

  %

  %   See also: related funcs.

  %

  %   References:

  %     [1] He et al., IEEE TAES 61(5), 2025. Eq. (xx).

  ```
- **Errors**: `error('TWRNFC:<module>:<id>', 'msg')`.
- **Logging**: use a thin wrapper `io.log(level, fmt, ...)`. No `disp` in library code.

---

## 5. Testing Policy

- Framework: built-in `matlab.unittest`.
- Each public function: file `tests/<package>_<func>_test.m`, class-based.
- Naming: `test_<behavior>` methods.
- `run_all_tests.m` runs the full suite and exits with non-zero on failure (CI-ready).

---

## 6. Milestones & Acceptance

| Milestone | Acceptance criterion |

|-----------|----------------------|

| M1 Skeleton | All stub functions exist; `run_all_tests.m` runs and reports todo. |

| M2 Orbit | RGT semi-major matches paper; J2 propagation < 100 m vs. STK over 14 days. |

| M3 RNFC | Reproduces paper Fig. 4 and Fig. 8 numerically. |

| M4 Coverage | GBA single-sat access vs. STK error < 1 s. |

| M5 NavPerf | DOP vs. RTKLIB error < 1%. |

| M6 Tempwin | Synthetic windowed-MRT test passes. |

| M7 Optimizer | Reproduces paper Case 1 enumeration counts. |

| M8 Paper-ready | GBA Pareto front + Walker benchmark generated. |

---

## 7. AI Agent Workflow Contract

When invoked to implement or modify code, the agent MUST:

1. Restate which constraint(s) from §0 apply.
2. Restate the affected function signature from §2 verbatim.
3. Cite the formula reference if applicable.
4. Generate code + matching test in `tests/`.
5. Refuse to modify any other file unless explicitly asked.
6. If a signature change seems necessary, STOP and report; do not silently edit.

---

## 8. References

- He, X., Gao, X., Bao, L., Shao, S., Jia, G. "Restricted 2-D Necklace Flower Constellation Design Theory for Discontinuous Coverage." *IEEE Trans. Aerospace and Electronic Systems*, 61(5), 2025. — primary reference for §2.2.
- Mortari, D., Wilkins, M.P., Bruccoleri, C. "The Flower Constellations." *J. Astronaut. Sci.*, 52(1/2), 2004.
- Arnas, D., Casanova, D., Tresaco, E. "2D Necklace Flower Constellations." *Acta Astronautica*, 142, 2018.
- Cattell, K., Ruskey, F., Sawada, J., et al. "Fast algorithms to generate necklaces..." *J. Algorithms*, 37(2), 2000.
- Vallado, D.A. *Fundamentals of Astrodynamics and Applications*, 4th ed., 2013.
- Li, X., et al. "LEO constellation-augmented multi-GNSS for rapid PPP convergence." *J. Geodesy*, 93(5), 2019.
- Han, Y., et al. "LEO navigation augmentation constellation design with the multi-objective optimization approaches." *Chin. J. Aeronaut.*, 34(4), 2021.
- González, Á. "Measurement of areas on a sphere using Fibonacci and latitude–longitude lattices." *Math. Geosci.*, 42(1), 2010.

