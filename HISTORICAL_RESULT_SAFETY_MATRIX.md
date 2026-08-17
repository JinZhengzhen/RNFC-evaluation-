# HISTORICAL_RESULT_SAFETY_MATRIX

## Task

- Task ID: `TASK-REPORT-HISTORICAL-RUN-CANDIDATE-MINING-20260817`
- Role: Historical Pilot Data Auditor
- Date: 2026-08-17
- Scope: read-only audit; no MATLAB execution; no existing file modified.

## Classification Definitions

| Class | Meaning |
|---|---|
| `SAFE_AS_HISTORICAL_PROCESS_EVIDENCE` | Can be shown as evidence that the pipeline/process ran, but not as a current numeric conclusion. |
| `SAFE_AS_HISTORICAL_PILOT` | Can be presented as a historical pilot result with the unresolved-time-alignment caveat. |
| `UNSAFE_FOR_NUMERIC_CLAIM` | Must not be quoted as a currently credible new numeric result. |
| `DO_NOT_USE` | Do not use in presentation until provenance is corrected or the artifact is rebuilt. |

## Core Risk

All four historical V29 runs used:

- BDS file: `data/gnss_almanac/BRDM00DLR_S_20251310000_01D_MN.rnx` (DOY 131, first record 2025-05-11)
- Simulation `t0`: 2025-05-05T00:00:00Z
- S09C chain: `load_gnss_almanac` -> `select_unique_almanac_records(almRaw, epoch_utc)` -> BDS-3 filter -> health filter
- `select_ephemeris_by_toe` is not wired into S09C.

Therefore every BDS-baseline and hybrid PDOP number from these runs is default
marked:

`HISTORICAL_PILOT_TIME_ALIGNMENT_UNRESOLVED`

This label applies unless the metric is shown to be independent of BDS
ephemeris time.

## Four Runs

| run_id | grid | cycle | elevation mask | RNFC candidate ids | Walker candidate ids | candidate parameters | historical ranking | source CSV/MAT | historical metric |
|---|---|---|---|---|---|---|---|---|---|
| `v29_s09c_ccec_20260523T060759Z` | `pilot_7x7` (49) | `cycle_7d`, 1008 x 10 min | 10 | top `RNFC_Ns24_Np13_Nd1_idx0001` | top `WLC_Ns24_P2_S12_F1_RGT13_1` | see `phase9c0_*_candidate_pool.csv` | RNFC rank 1/240; Walker rank 14/240 | `dop_ranking_top_rnfc.csv`, `dop_ranking_top_walker.csv`, `dop_ranking_all.csv`, `campaign_summary.json`, `pdop_full_matrix.mat` | BDS PDOP median 1.7472; RNFC gain 4.8777%; Walker gain 2.6668% |
| `v29_s09c_ccec_20260523T093412Z` | `pilot_7x7` (49) | `cycle_7d`, 1008 x 10 min | 30 | none evaluated (`n_rnfc=0`) | top `WLC_Ns24_P2_S12_F1_RGT13_1` | see `phase9c0_walker_candidate_pool.csv` | Walker rank 1/120 | `dop_ranking_top_walker.csv`, `dop_ranking_all.csv`, `campaign_summary.json`, `pdop_full_matrix.mat` | BDS PDOP median 3.8329; Walker gain 0.5579% |
| `v29_s09c_ccec_20260523T121715Z` | `ccec_poly` (32) | `cycle_7d`, 1008 x 10 min | 30 | `RNFC_Ns24_Np13_Nd1_idx0004`, `idx0001` | `WLC_Ns24_P2_S12_F1_RGT13_1` | see `phase9c0_*_candidate_pool.csv` | RNFC top rank 2/3; Walker rank 1/3 | `dop_ranking_top_rnfc.csv`, `dop_ranking_top_walker.csv`, `campaign_summary.json`, `pdop_full_matrix.mat` | BDS PDOP median 3.5565; RNFC idx0004 gain 0.0368%; Walker gain 0.4681% |
| `v29_s09c_ccec_20260523T123817Z` | `pilot_7x7` (49) | `cycle_7d`, 1008 x 10 min | 30 | `RNFC_Ns24_Np13_Nd1_idx0001`, `idx0004` | `WLC_Ns24_P2_S12_F1_RGT13_1` | see `phase9c0_*_candidate_pool.csv` | RNFC rank 1/3; Walker rank 3/3 | `dop_ranking_top_rnfc.csv`, `dop_ranking_top_walker.csv`, `campaign_summary.json`, `pdop_full_matrix.mat` | BDS PDOP median 3.8329; RNFC idx0001 gain 4.1347%; Walker gain 0.2157% |

All DOP/gain/availability numbers above are
`HISTORICAL_PILOT_TIME_ALIGNMENT_UNRESOLVED`.

## Artifact Safety Matrix

| Artifact / metric | Depends on BDS ephemeris time? | Safety class |
|---|---|---|
| `result_manifest.json` DOY131 path and run metadata | No, as record metadata | `SAFE_AS_HISTORICAL_PROCESS_EVIDENCE` |
| `result_manifest.json` `n_bds_sats=29` | Yes | `UNSAFE_FOR_NUMERIC_CLAIM`; safe only as process evidence with unresolved label |
| `bds_PDOP_median` / `PDOP_p95` / availability | Yes | `UNSAFE_FOR_NUMERIC_CLAIM`; `SAFE_AS_HISTORICAL_PROCESS_EVIDENCE` with unresolved label |
| `dPDOP_median_pct` / morning-evening gain | Yes | `UNSAFE_FOR_NUMERIC_CLAIM`; `SAFE_AS_HISTORICAL_PROCESS_EVIDENCE` with unresolved label |
| `pdop_full_matrix.mat` | Yes | `UNSAFE_FOR_NUMERIC_CLAIM`; safe as historical process evidence |
| `dop_ranking_all.csv` / top CSVs | Yes | `UNSAFE_FOR_NUMERIC_CLAIM`; safe as historical ranking evidence with unresolved label |
| `campaign_summary.json` metrics | Yes | `UNSAFE_FOR_NUMERIC_CLAIM`; safe as process evidence |
| RNFC/Walker candidate IDs and orbital parameters | No | `SAFE_AS_HISTORICAL_PILOT`; design pool is reusable |
| `phase9c0_rnfc_candidate_pool.csv` / walker pool | No | `SAFE_AS_HISTORICAL_PILOT` |
| `phase9b_*` design matrix and RGT lattice tables | No | `SAFE_AS_HISTORICAL_PILOT` |
| `v29_s09a2_geometry_prescreen_*` geometry-only results | No | `SAFE_AS_HISTORICAL_PILOT` |
| `phase_d3/fig5a_spatial_gain_el30.*` / `fig5b_spatial_gain_el10.*` | Yes | `UNSAFE_FOR_NUMERIC_CLAIM`; safe only as historical process evidence with unresolved label |

## Presentation Rule

- Do not say the four runs provide "current credible new results".
- Do not substitute `4.13%` and `6.71%` claims without time-alignment resolution.
- Do not treat DOY131 `select_unique_almanac_records` mode as equivalent to
  per-epoch `select_ephemeris_by_toe` mode.
- Historical pilot language must include:
  `HISTORICAL_PILOT_TIME_ALIGNMENT_UNRESOLVED`.

