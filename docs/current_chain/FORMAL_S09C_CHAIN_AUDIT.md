# FORMAL_S09C_CHAIN_AUDIT

Audit scope: is `scripts_paper/S09C_ccec_dop_executor.m` statically ready to be the formal CCEC chain for a new run tonight?
Audit method: read-only source and manifest inspection. MATLAB was not run.

## Gate

FORMAL_S09C_READY = NO

## Blocking findings

### B1. BRDM selection is implicit and currently points 13 days after t0

- `local_find_bds_file()` uses `max([files.datenum])` when `PAPER_BDS_FILE` is unset.
- On disk, DOY 125-138 exist; default resolves to DOY 138 = 2025-05-18.
- Simulation t0 is 2025-05-05.
- `PAPER_BDS_FILE` can pin one file, but S09C still cannot accept a file set, DOY range, asset id or checksum.
- Evidence: `scripts_paper/S09C_ccec_dop_executor.m` lines 715-727; file inventory.

### B2. S09C reuses one broadcast record per PRN for the entire cycle

- `select_unique_almanac_records(alm_raw, epoch_utc)` picks one record per PRN, closest to t0, with no age limit.
- S09C then passes this fixed record list to `gnss_visibility` with default `ephemeris_mode="single"`.
- The same record is propagated for 48h, 7d or 14d. `bds_broadcast_position` wraps `tk` to +/- one week, so far-from-TOE times are not rejected.
- Evidence: S09C lines 243-290; `+navperf/select_unique_almanac_records.m`; `+navperf/bds_broadcast_position.m` local_wrap_week_seconds.

### B3. Four authoritative V29 manifests record DOY 131, six days after t0

- 060759Z, 093412Z, 121715Z and 123817Z all record `BRDM00DLR_S_20251310000_01D_MN.rnx`.
- DOY 131 = 2025-05-11; S09C t0 = 2025-05-05.
- The paths in the manifests point to `<LEGACY_PROJECT_ROOT>`, an older absolute path.
- This is evidence that the historical sealed-number trace already has a time alignment question. The V32 package is sealed; this audit does not modify it.

### B4. `load_multiday_brdm` is not wired into S09C

- The function exists and is used by tests (`tests/paper_multiday_data_test.m`).
- S09C has no reference to it.
- Evidence: rg over core/S09C; `ops/RISK_REGISTER.md` RISK-R0-EPH-003 OPEN.

### B5. `select_ephemeris_by_toe` is not wired into S09C

- The function is called only by `navperf.gnss_visibility_multiday` and tests.
- S09C does not set `opts.ephemeris_mode="multiday"`, so the per-epoch TOE branch is never reached.
- Evidence: `+navperf/gnss_visibility.m` lines 35-40, 180-203; S09C line 290; RISK-R0-EPH-004 OPEN.

### B6. S09C omits the health filter

- `BDS_FILTER_CONTRACT.md` defines chain order including `filter_healthy_almanac`.
- Root `s09_environmental_performance_eval.m` calls `filter_healthy_almanac`.
- S09C calls only `filter_bds3_prn` via `local_filter_bds3`.
- RINEX health is currently stored as `"RINEX"` for every record, so the practical effect may be small, but the chain is out of contract.
- Evidence: S09C lines 932-975; `+navperf/filter_healthy_almanac.m`.

### B7. BDS-3 count mismatch

- `filter_bds3_prn` keeps PRN 19-46 and 59-62.
- Static parse of all 14 BRDM files: 48 unique C PRNs, 29 kept.
- S09C comment says "expect 44-46".
- Evidence: S09C line 274; static PRN parse.

### B8. `last_run.txt` is written by S09C and read by derived scripts

- S09C writes `data/paper_results/last_run.txt` (lines 530-541).
- `S09C_peak_window.m`, `S09C_phase_robustness.m`, `S09C_urban_blockage.m`, `S09D_p2_leo_vis.m`, `S09D_spatial_d3.m`, `S09D_temporal_stability_d1.m` read it.
- A rerun changes the pointer and silently changes derived input.
- `scripts_paper/README.md` forbids `latest.txt` as machine input; `last_run.txt` has the same problem.

### B9. S09C manifest is not written through the paper manifest gate

- S09C writes `result_manifest.json` manually with `jsonencode`.
- It does not call `write_result_manifest.m`, so required fields are missing: `data_asset_id`, `evaluator_version`, `clock_model`, `bds_filter_version`, BRDM SHA256, config snapshot.
- Evidence: S09C lines 485-518; `scripts_paper/paper_utils/write_result_manifest.m` required fields.

### B10. Candidate input defaults are not frozen

- `local_find_s09a2_dir()` defaults to latest `*s09a2*` / `*geometry_prescreen*` by datenum.
- `local_find_phase9c0_dir()` auto-searches pool CSVs if env unset.
- Balanced default selection takes the first N rows per family, not an explicit candidate contract.
- Explicit overrides exist (`PAPER_S09A2_RUN_ID`, `PAPER_S09C_PHASE9C0_DIR`, `PAPER_S09C_CANDIDATE_IDS`, `PAPER_S09C_JOB_TABLE`), but they are not required.

## Non-blocking / already-good observations

- RNFC and Walker arms share the identical BDS visibility state in S09C.
- Grid, time vector, elevation mask and peak config are shared by both arms.
- Output directory is isolated under `data/paper_results/<run_id>/`.
- Explicit env overrides allow a single fixed BRDM file and fixed candidate ids without editing S09C.
- `coverage.compute_access`, `navperf.gnss_visibility`, `navperf.dop_timeseries`, `navperf.compute_peak_window_metrics` form a coherent core.

## What would make FORMAL_S09C_READY = YES

1. Explicit BRDM file set / DOY range / data asset id with SHA256, no `max(datenum)`.
2. Wire `load_multiday_brdm` and `ephemeris_mode="multiday"`.
3. Wire `select_ephemeris_by_toe` with a human-approved TOE contract (direction, max age, boundary, missing record behavior).
4. Re-add `filter_healthy_almanac` to S09C or explicitly document why it is intentionally omitted.
5. Remove `last_run.txt` from scientific input routing and pass explicit run dirs.
6. Write `result_manifest.json` through `write_result_manifest.m` with `data_asset_id`, `evaluator_version`, `clock_model`, `bds_filter_version` and BRDM hashes.
7. Freeze candidate ids and all config values in a config snapshot.
8. Confirm the historical V29 DOY 131 time alignment before using those numbers for any new claim.
