# CANONICAL_MATLAB_CHAIN

Generated: 2026-08-17
Auditor: MATLAB Canonical Call-Chain Recovery Auditor (Codex)
Method: read-only static recovery from source, config, git, run manifests and call graph.
MATLAB was NOT executed. No repository file was modified.

Repo root: <PROJECT_ROOT>
HEAD: 459913b (live merge-base check: ANCESTOR_OK)

## Gate summary

| Gate | Value |
|---|---|
| CHAIN_RESOLVED | YES |
| SAFE_SHORT_DEMO_STATICALLY_DEFINED | YES |
| MATLAB_PREFLIGHT_RECOMMENDED | YES |
| FORMAL_S09C_READY | NO |

The three requested data flows are all present and recoverable:

A. BDS-only: `BRDM -> load_gnss_almanac -> select_unique_almanac_records -> filter_bds3_prn -> gnss_visibility -> dop_timeseries -> compute_peak_window_metrics`.
B. RNFC+BDS: same BDS pipeline plus `rnfc.enumerate_all -> params_to_constellation -> coverage.compute_access -> dop_timeseries`.
C. Walker+BDS: same BDS pipeline plus `validate.build_walker_delta -> constellation.apply_global_offsets -> coverage.compute_access -> dop_timeseries`.

S09C currently shares one BDS state for B, C and the BDS-only baseline. That is good. The blockers are in BRDM selection, TOE semantics, health filtering, serialization and derived-script input routing, not in the absence of a chain.

## 1. Current formal candidate chain (scripts_paper/S09C_ccec_dop_executor.m)

### 1.1 Entry and environment

| Item | Value | Evidence |
|---|---|---|
| Entry | `scripts_paper/S09C_ccec_dop_executor.m` | S09C header |
| Path setup | `cd(repo_root); run(setup_paths.m); addpath(scripts_paper)` | S09C lines 46-49 |
| Run id | `PAPER_RUN_ID`, else `v29_s09c_ccec_<UTC timestamp>` | lines 63-89 |
| Candidate filter | `PAPER_S09C_JOB_TABLE` or `PAPER_S09C_CANDIDATE_IDS` | lines 129-189 |
| Grid | `S09C_GRID_MODE`, default `pilot_7x7` | lines 67, 658-695 |
| Time | `PAPER_S09C_CYCLE`, default `debug_48h`, start `2025-05-05T00:00:00Z`, dt 10 min | lines 68, 698-712 |
| Elevation | `PAPER_S09C_EL_MASK`, default 10 deg | lines 70-78 |
| Output | `data/paper_results/<run_id>/` | lines 99-101 |
| last_run | S09C writes `data/paper_results/last_run.txt` | lines 530-541 |

### 1.2 Candidate/run input chain

| Step | File | Function | Caller | Inputs | Output | Implicit input risk | Actually called? |
|---|---|---|---|---|---|---|---|
| RGT lattice | `scripts_paper/S09A_rgt_lattice_feasibility.m` | local tables | S09B | phase9a CSV/JSON | `phase9b_*` design matrices | S09B defaults to hard-coded phase9a run id | YES, historical production path |
| Design matrix | `scripts_paper/S09B_design_matrix_builder.m` | local builders | S09C0 | phase9a outputs | `phase9b_*` CSVs, no BRDM | S09C0 defaults to `20260518T160004Z_phase9b_design_matrix` | YES, historical production path |
| Candidate pool | `scripts_paper/S09C0_candidate_materialization.m` | local pool builders | S09A2, S09C | phase9b CSVs | `phase9c0_*_candidate_pool.csv`, phase scan jobs | S09A2 auto-finds latest phase9c0 if env unset | YES, historical production path |
| Geometry prescreen | `scripts_paper/S09A2_geometry_prescreen.m` | local run_one_job | S09C | phase9c0 pool/job tables | `geometry_prescreen_results.csv` | S09C default picks latest s09a2 by datenum | YES, historical production path |
| Candidate selection | `scripts_paper/S09C_ccec_dop_executor.m` | local selection | S09C main loop | prescreen CSV + pool CSVs | T_sel | default picks first balanced N, not a frozen list | YES |

RNFC candidates are materialized as `(Ns,Np,Nd,rnfc_candidate_index)` plus orbit common. Walker candidates are materialized as `(Ns,P,S,F,a,e,i,argp)` plus RGT reference. Both can be explicitly addressed by `candidate_id` through `PAPER_S09C_CANDIDATE_IDS` or a job table. The default path is not frozen.

### 1.3 BDS raw input and BRDM selection

| Item | Value |
|---|---|
| Raw input | `data/gnss_almanac/BRDM00DLR_S_2025<doy>0000_01D_MN.rnx`, DOY 125-138 on disk |
| Default selection | `local_find_bds_file()`: env `PAPER_BDS_FILE`, else `dir('BRDM*.rnx')` and `max(datenum)` |
| Current default result | DOY 138 (`2025138`), i.e. 2025-05-18 |
| Simulation epoch | 2025-05-05T00:00:00Z |
| Explicit override | `PAPER_BDS_FILE` can pin one file without editing S09C |
| Cannot do | S09C cannot accept a file list / DOY range / asset id; `load_multiday_brdm` is not called |

Evidence: S09C lines 715-727; file inventory DOY 125-138; simulation start line 699.

### 1.4 BRDM parse and ephemeris record selection

| Step | File/Function | Caller | Callee | Input | Key struct fields | Output | Dims/units | Time system | Alternative | Actually called? |
|---|---|---|---|---|---|---|---|---|---|---|
| Parse | `+navperf/load_gnss_almanac.m` | S09C line 243 | parse_rinex_nav | `bds_file`, `"BDS"` | sys, prn, health, e, i, OmegaDot, sqrtA, Omega0, omega, M0, toa, gps_week, epoch_utc, toe_utc, orbit_type | Nx1 struct | angles rad, sqrtA sqrt(m), toa s, epoch/toe UTC datetime | BDT week seconds converted to UTC | `load_multiday_brdm` exists | YES |
| One record per PRN | `+navperf/select_unique_almanac_records.m` | S09C line 251 | select_unique_almanac_records | alm_raw, epoch_utc | prn, epoch_utc | one record per PRN | N_unique x 1 | UTC | `select_ephemeris_by_toe` exists | YES, S09C |
| Per-epoch TOE | `+navperf/select_ephemeris_by_toe.m` | `navperf.gnss_visibility_multiday` | select_ephemeris_by_toe | almRaw, t_arr, max_toe_age_hours | prn, toe_utc | eph_index(Nprn,Nt), validity_mask | index logical, hours | UTC | alternative to S09C record selection | NO in S09C |
| Multi-day merge | `+navperf/load_multiday_brdm.m` | tests only for formal path | load_gnss_almanac per file | file list/config, "BDS" | almRaw, file_info.sha256 | merged sorted records | N x 1 | UTC | alternative to single-file load | NO in S09C |

### 1.5 BDS-3 PRN / health / orbit filtering

| Filter | File/Function | Caller | Actual S09C behavior | Output |
|---|---|---|---|---|
| BDS-3 PRN | `+navperf/filter_bds3_prn.m` | S09C `local_filter_bds3` | keeps PRN 19-46 and 59-62 | 29 PRNs on all 14 BRDM files |
| Health | `+navperf/filter_healthy_almanac.m` | root s09/s03 scripts | NOT called by S09C | not applicable in S09C |
| Orbit type | `+navperf/classify_bds_orbits.m` | `load_gnss_almanac` | annotates GEO/IGSO/MEO/UNKNOWN | used by `bds_broadcast_position` GEO branch |

S09C comment says "expect 44-46 for BDS-3"; static parse gives 29 kept PRNs. This is a documentation/code mismatch. Health filtering is also missing in S09C even though `BDS_FILTER_CONTRACT.md` lists it.

### 1.6 GNSS satellite ECEF state

| Item | Value |
|---|---|
| Function | `+navperf/gnss_visibility.m` -> `local_gnss_visibility_single` -> `+navperf/bds_broadcast_position.m` |
| Caller | S09C line 290 |
| Input | alm (29 records), grid, t_vec, visOpts |
| visOpts | `min_elevation_deg`, `store_sat_ecef=true`; `ephemeris_mode` NOT set, so default `"single"` |
| Output | `visBDS.visible` Ngrid x 29 x Nt logical; `.elevation` same in rad, NaN when invisible; `.meta.sat_ecef` 3 x 29 x Nt in m ECEF |
| Coordinate | WGS-84 ECEF; ENU only at projection |
| Time | UTC; one record per PRN is reused for the whole cycle |
| Risk | No max TOE age; `bds_broadcast_position` wraps tk to +/- one week |
| Alternative | `gnss_visibility` already supports `ephemeris_mode="multiday"` but S09C does not pass it |

### 1.7 LEO constellation state

| Family | File/Function | Caller | Input | Output |
|---|---|---|---|---|
| RNFC | `+rnfc/enumerate_all.m` + `+rnfc/params_to_constellation.m` | S09C `local_reconstruct_rnfc` | Ns, [Np,Nd], orbit_common.a/e/i/argp | `constellation.sats(1:Ns).coe` with a(m), e, i/RAAN/argp/M rad; epoch_utc UTC |
| Walker | `+validate/build_walker_delta.m` | S09C `local_reconstruct_walker` | Ns,P,S,F,a,e,i_rad,argp,epoch_utc | same constellation struct |
| Phase offsets | `+constellation/apply_global_offsets.m` | S09C after both | c, RAAN_global_offset_deg, M_global_offset_deg | constellation rotated |

RNFC `enumerate_all` returns a struct array of RNFC parameter sets (not cell) for current code; S09C handles both cell and struct defensively.

### 1.8 LEO access / visibility / elevation

| Item | Value |
|---|---|
| Function | `+coverage/compute_access.m` |
| Caller | S09C line 363 |
| Callees | `+orbit/propagate_J2_mean.m`, `+orbit/kep2cart.m`, `+orbit/eci2ecef_matrix.m` |
| Input | constellation, grid, t_vec, accOpts |
| accOpts | min_elevation_deg, sensor_half_angle_deg 60, use_RGT_periodicity true, Np, Nd, store_sat_ecef true |
| Output | `accessTab.visible` Ngrid x Nsat x Nt logical; `.elevation` rad NaN when below mask; `.meta.sat_ecef` 3 x Nsat x Nt m ECEF |
| Coordinates | COE rad, position m ECEF, elevation rad local ENU |
| Time | UTC, J2000 ECI -> ECEF via `eci2ecef_matrix` |
| Alternative | legacy scripts use same function; no second access implementation in S09C |

### 1.9 Geometry matrix and DOP

| Item | Value |
|---|---|
| Function | `+navperf/geometry_matrix.m` |
| Caller | `+navperf/dop_timeseries.m` |
| Input | sat_pos_ecef 3 x Nsat, user_pos_ecef 3 x 1, opts.system_id, clock_per_system, frame |
| Output | H Nsat x (3 + Nclk) |
| Units | ECEF m, unit vectors dimensionless, clock columns 0/1 |
| DOP | `+navperf/compute_DOP.m`: GDOP/PDOP/HDOP/VDOP/TDOP; Inf when rank deficient or GDOP > 1000 |
| S09C options | clock_per_system true, frame ENU, system_id_LEO "LEO", system_id_GNSS "BDS" |

`dop_timeseries` outputs `dopTab.PDOP` as Ngrid x Nt double, Inf/NaN for no fix. S09C converts to double and stores single in `.mat`.

### 1.10 Commute-window metrics

| Item | Value |
|---|---|
| Function | `+navperf/compute_peak_window_metrics.m` |
| Caller | S09C line 398 for hybrid, line 427 for BDS baseline |
| Input | pdop_mat, t_vec, peak_cfg, bds_pdop_mat, leo_acc |
| peak_cfg | timezone Asia/Shanghai, intervals [7,9] and [17,19], all_day false |
| Output | PDOP_median/p95/p99, availability_PDOP3/6, outage rates, dPDOP gains, LEO visibility means, morning/evening splits |
| Interface hazard | `commute.peak_events` returns a table; `compute_peak_window_metrics` expects logical/numeric, warns and falls back to hour mask. S09C suppresses those warnings (lines 232-236). |

### 1.11 Result serialization

| Artifact | Writer | Inputs | Format |
|---|---|---|---|
| `pdop_full_matrix.mat` | S09C `save` | pdop store, bds_pdop_mat, t_arr_utc, grid_deg_info | MAT v7.3 |
| `dop_ranking_all.csv` | local_write_dop_rankings | results cell, bds metrics | CSV |
| `dop_ranking_top_rnfc.csv` / `top_walker.csv` | same | ranked table | CSV |
| `dop_ranking_summary.json` | same | ranking metadata | JSON |
| `campaign_summary.json` | S09C manual jsonencode | summary struct | JSON |
| `result_manifest.json` | S09C manual jsonencode | mf struct | JSON |
| `last_run.txt` | S09C | run_id | text |

S09C does not use `scripts_paper/paper_utils/write_result_manifest.m`, so its manifest lacks `data_asset_id`, `evaluator_version`, `clock_model`, `bds_filter_version`, BRDM SHA256 and config snapshot.

### 1.12 Figure / derived analysis

| Script | Reads | Writes |
|---|---|---|
| `S09C_peak_window.m` | `dop_ranking_all.csv`, `last_run.txt` | peak window summary |
| `S09C_phase_robustness.m` | Phase B runs, `last_run.txt`, `pr_state.mat` | phase robustness tables |
| `S09C_urban_blockage.m` | `dop_ranking_all.csv`, `last_run.txt`, `ub_state.mat` | urban blockage tables |
| `S09C_spatial_analysis.m` | `pdop_full_matrix.mat`, `campaign_summary.json` | spatial tables/figures |
| `S09C_rnfc_param_analysis.m` | newest `campaign_summary.json` | param analysis |
| `S09D_p2_leo_vis.m`, `S09D_spatial_d3.m`, `S09D_temporal_stability_d1.m` | `last_run.txt`, run CSVs | D-series tables/figures |

S09C itself writes no figures. All derived analysis is downstream of implicit run pointers.

## 2. Initial baseline chain (s01-s05)

| Step | File | Function | GNSS input | Output |
|---|---|---|---|---|
| s01 | root `s01_enumerate_rnfc.m` | `rnfc.enumerate_all` | none | `data/results/s01_rnfc_config_pool.mat` |
| s02 | `scripts_legacy/s02_evaluate_coverage.m` | `coverage.compute_access`, `coverage.fom_revisit` | none | `data/results/s02_coverage_candidates.mat` |
| s03 | `scripts_legacy/s03_evaluate_navperf.m` | `navperf.dop_timeseries` | 2 fixed synthetic GPS anchors | `data/results/s03_navperf_candidates.mat` |
| s04 | root `s04_optimize.m` | `opt.nsga2_rnfc`, `opt.objective_navperf` | none (empty GNSS access) | `data/results/s04_pareto_front.mat` |
| s05 | `scripts_legacy/s05_compare_with_walker.m` | `navperf.dop_timeseries` | 3 fixed synthetic GPS anchors | `data/results/s05_comparison_table.mat` |

The synthetic anchors are fixed ECEF at range 25e6 m, always visible, with clock_per_system=false. s03 uses 2 anchors; s05 uses 3 anchors. s04 optimization uses LEO-only with zero GNSS satellites. Therefore the initial chain is NOT a real BDS chain and is not internally consistent between optimization and comparison. This chain is already isolated in `scripts_legacy/` by policy.

## 3. Safe short demo chain (contract only)

See `SAFE_SHORT_DEMO_CHAIN.md`. Static definition is YES; execution is NOT authorised.

## 4. Four authoritative V29 runs

| Run | Manifest BRDM | n_bds_sats | Notes |
|---|---|---|---|
| 060759Z | `<LEGACY_PROJECT_ROOT>` | 29 | pilot_7x7, cycle_7d, el10, 240 candidates |
| 093412Z | same DOY 131 path | 29 | pilot_7x7, cycle_7d, el30, Walker F1 |
| 121715Z | same DOY 131 path | 29 | ccec_poly, cycle_7d, el30 |
| 123817Z | same DOY 131 path | 29 | pilot_7x7, cycle_7d, el30, top-3 |

All four manifests carry a stale absolute path to an older repo location. Simulation start is 2025-05-05; DOY 131 is 2025-05-11. If those runs used the same current DOY 131 file and the same `select_unique_almanac_records` behavior, the BDS ephemeris was selected from a file six days after simulation start. This is manifest evidence, not a numerical re-run; the V32 paper package remains sealed and untouched.

## 5. Conclusion

The real chains exist and are static. The formal candidate is blocked by input provenance and TOE contract, not by missing core evaluator functions.
