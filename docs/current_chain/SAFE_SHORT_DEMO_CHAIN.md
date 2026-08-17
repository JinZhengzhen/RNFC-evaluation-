# SAFE_SHORT_DEMO_CHAIN

Purpose: statically define a short demo that reproduces the current repo functionality with no `latest`, `last_run`, `max(datenum)`, legacy script or review mirror as input.
This is a call contract, not a code implementation. MATLAB execution is not authorised this session.

## Design goal

Use the existing core packages directly and write all outputs to `REPORT_WORKSPACE` outside the repo.

## Explicit input set

| Input | Contract |
|---|---|
| BRDM file list | `data/gnss_almanac/BRDM00DLR_S_20251250000_01D_MN.rnx` and `...20251260000...` for cross-day safety |
| Simulation window | `2025-05-05T00:00:00Z`, 2-6 h, dt 10 min |
| Grid | one CCEC/GBA user point or `pilot_3x3`; lat/lon rad, alt m |
| Candidates | explicit `candidate_id` rows from `phase9c0_rnfc_candidate_pool.csv` and `phase9c0_walker_candidate_pool.csv` |
| BDS state | BDS-3 only, explicit file hashes |
| Output | REPORT_WORKSPACE, never `data/paper_results/last_run.txt` |

## Call contract

### Step 1: load multi-day BRDM

`navperf.load_multiday_brdm(file_list, "BDS")`
- input: cell array of explicit paths
- output: `almRaw`, `file_info` with path, filename, counts, date range, sha256
- this function is the existing multiday loader; it is not called by S09C, but it exists and is tested

### Step 2: BDS-3 and health filter

`navperf.filter_bds3_prn(almRaw)`
`navperf.filter_healthy_almanac(almBds3)`
- output: 29 PRN BDS-3 subset, health-cleaned
- this restores the documented `BDS_FILTER_CONTRACT.md` health step that S09C omits

### Step 3: GNSS visibility

`navperf.gnss_visibility(almBds3Healthy, grid, t_vec, visOpts)`
- visOpts:
  - min_elevation_deg: 10
  - store_sat_ecef: true
  - ephemeris_mode: "multiday"
  - max_toe_age_hours: 2.0 (PROVISIONAL, human must approve)
- output: `visBDS.visible`, `.elevation`, `.meta.sat_ecef`
- dims: Ngrid x Nsat x Nt, 3 x Nsat x Nt; m ECEF; UTC
- this path already calls `select_ephemeris_by_toe` internally

### Step 4: BDS-only baseline

- build `accEmpty` with 0 LEO sats
- `navperf.dop_timeseries(accEmpty, visBDS, grid, t_vec, dopOpts)`
- dopOpts: `system_id_GNSS` = BDS per sat, `clock_per_system=true`, `frame="ENU"`
- output: `bds_pdop` Ngrid x Nt

### Step 5: candidate constellation

RNFC:
- read one row from `phase9c0_rnfc_candidate_pool.csv` by exact `candidate_id`
- `rnfc.enumerate_all(Ns, [Np,Nd], "deduplicate", true)`
- select `params(rnfc_candidate_index)`
- `rnfc.params_to_constellation(params, orbit_common)`
- `constellation.apply_global_offsets(c, raan_offset_deg, mean_anomaly_offset_deg)`
- set `c.epoch_utc = t0`

Walker:
- read one row from `phase9c0_walker_candidate_pool.csv` by exact `candidate_id`
- `validate.build_walker_delta(Ns,P,S,F,a,e,i_rad,argp,t0)`
- `constellation.apply_global_offsets(...)`

### Step 6: LEO access

`coverage.compute_access(cLeo, grid, t_vec, accOpts)`
- accOpts: min_elevation_deg, sensor_half_angle_deg=60, use_RGT_periodicity=true, Np, Nd, store_sat_ecef=true
- output: `accessTab.visible/elevation/meta.sat_ecef`

### Step 7: hybrid DOP

`navperf.dop_timeseries(accessTab, visBDS, grid, t_vec, dopOpts)`
- system_id_LEO = "LEO" per sat, system_id_GNSS = "BDS" per sat
- clock_per_system=true, frame="ENU"

### Step 8: peak-window metrics

`navperf.compute_peak_window_metrics(pdop_k, t_vec, peak_cfg, bds_pdop, leo_acc)`
- peak_cfg: Asia/Shanghai, [7,9], [17,19]
- output: standard metrics struct

### Step 9: serialization to REPORT_WORKSPACE

- JSON: inputs, BRDM hashes, config, metrics
- CSV: per-candidate metrics
- optionally MAT: pdop matrices
- no `last_run.txt`, no `data/paper_results` write

## Why this chain is safe

- Explicit BRDM list, explicit candidate ids, explicit grid/time.
- Uses tested multiday loader and per-epoch TOE selection.
- Writes outside repo.
- Does not call S09C, root s*, scripts_legacy, or REVIEW_REPO.
- Does not read `last_run.txt`, `latest.txt`, or auto `max(datenum)`.

## Static readiness

SAFE_SHORT_DEMO_STATICALLY_DEFINED = YES

## Before any MATLAB run, human must confirm

1. TOE contract: direction, max age, boundary, missing record behavior.
2. Exact BRDM file list and SHA256.
3. Exact candidate ids from the frozen pool.
4. Grid/time/duration.
5. MATLAB authorisation and output path.
