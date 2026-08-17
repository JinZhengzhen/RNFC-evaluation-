# DEMO_CANDIDATE_SELECTION

## Task

- Task ID: `TASK-REPORT-HISTORICAL-RUN-CANDIDATE-MINING-20260817`
- Role: Historical Pilot Data Auditor
- Date: 2026-08-17
- Scope: read-only audit; no MATLAB execution; no existing file modified.
- Status of DOY131 time alignment: `HISTORICAL_PILOT_TIME_ALIGNMENT_UNRESOLVED`

## Decision

- `DEMO_RNFC_CANDIDATE`: `RNFC_Ns24_Np13_Nd1_idx0001`
  - Phase: `raan_offset_deg = 90`, `ma_offset_deg = 90`
- `DEMO_WALKER_CANDIDATE`: `WLC_Ns24_P2_S12_F1_RGT13_1`
  - Phase: `raan_offset_deg = 0`, `ma_offset_deg = 0`
- `DEMO_CANDIDATES_READY = YES`
- `NUMERIC_CLAIM_READY = NO` (until the BDS DOY131 / per-epoch ephemeris alignment is resolved)

This pair is recommended because both arms use the same `Ns=24`, the same
reference RGT `Np13/Nd1` altitude, the same inclination, eccentricity and
argument of perigee. Their phase-aware inputs are fully explicit and do not
require reading `latest` or `last_run.txt` for candidate selection.

## RNFC Parameters

| Field | Value |
|---|---|
| candidate_id | `RNFC_Ns24_Np13_Nd1_idx0001` |
| source_design_id | `RNFC_Ns24_RGT_Np13_Nd1` |
| Ns | 24 |
| Np | 13 |
| Nd | 1 |
| rnfc_candidate_index | 1 |
| altitude_km | 1199.95269420265 |
| semi_major_axis_m | 7578089.69420265 |
| inclination_deg | 80 |
| ecc | 0.001 |
| argp_deg | 0 |
| raan_offset_deg | 90 |
| ma_offset_deg | 90 |
| epoch_utc | 2025-05-05T00:00:00Z (must be explicit in demo contract) |

Source:

- `data/paper_results/v29_s09c0_materialization_20260519T154909Z/phase9c0_rnfc_candidate_pool.csv`
- `data/paper_results/v29_s09a2_geometry_prescreen_20260520T042513Z/geometry_prescreen_results.csv`
- Historical ranking row: `data/paper_results/v29_s09c_ccec_20260523T060759Z/dop_ranking_top_rnfc.csv`

Reconstruction path in the current core chain:

1. `const_set = rnfc.enumerate_all(24, [13, 1], 'deduplicate', true)`
2. `params_k = const_set(1)`
3. `orbit_common = struct('a', 7578089.69420265, 'e', 0.001, 'i', deg2rad(80), 'argp', 0)`
4. `c = rnfc.params_to_constellation(params_k, orbit_common)`
5. `c.epoch_utc = epoch_utc`
6. `c = constellation.apply_global_offsets(c, 90, 90)`

## Walker Parameters

| Field | Value |
|---|---|
| candidate_id | `WLC_Ns24_P2_S12_F1_RGT13_1` |
| source_design_id | `WLC_Ns24_P2_RGT_Np13_Nd1` |
| Ns | 24 |
| P | 2 |
| S | 12 |
| F | 1 |
| Np_reference | 13 |
| Nd_reference | 1 |
| altitude_km_reference | 1199.95269420265 |
| semi_major_axis_m_reference | 7578089.69420265 |
| inclination_deg | 80 |
| ecc | 0.001 |
| argp_deg | 0 |
| raan_offset_deg | 0 |
| ma_offset_deg | 0 |
| epoch_utc | 2025-05-05T00:00:00Z (must be explicit in demo contract) |

Source:

- `data/paper_results/v29_s09c0_materialization_20260519T154909Z/phase9c0_walker_candidate_pool.csv`
- `data/paper_results/v29_s09a2_geometry_prescreen_20260520T042513Z/geometry_prescreen_results.csv`
- Historical ranking row: `data/paper_results/v29_s09c_ccec_20260523T060759Z/dop_ranking_top_walker.csv`

Reconstruction path in the current core chain:

1. `c = validate.build_walker_delta(24, 2, 12, 1, a, e, i_rad, w_rad, epoch_utc)`
2. `c = constellation.apply_global_offsets(c, 0, 0)`

where `a`, `e`, `i_rad`, `w_rad` come from the pool row above.

## Uniqueness and Phase Disambiguation

- `candidate_id` is unique inside `phase9c0_rnfc_candidate_pool.csv` and
  `phase9c0_walker_candidate_pool.csv`.
- In historical ranking CSVs the same candidate_id appears once per phase
  variant. The phase-specific identity is therefore:
  `(candidate_id, raan_offset_deg, ma_offset_deg)`.
- For this recommendation the exact phase-aware keys are:
  - `RNFC_Ns24_Np13_Nd1_idx0001 | 90 | 90`
  - `WLC_Ns24_P2_S12_F1_RGT13_1 | 0 | 0`

## Explicit Demo Inputs

The selection does not depend on `latest` or `last_run.txt`. The executor may
still write `last_run.txt` as an output side effect; that must not be used as
an input.

Suggested explicit environment / table inputs:

- `PAPER_S09A2_RUN_ID=v29_s09a2_geometry_prescreen_20260520T042513Z`
- `PAPER_S09C_PHASE9C0_DIR=data/paper_results/v29_s09c0_materialization_20260519T154909Z`
- `PAPER_RUN_ID=<fresh timestamped demo run id>`
- `PAPER_S09C_CYCLE=debug_48h` (or `cycle_7d` only if the 2-6 h wall-clock budget allows measurement)
- `PAPER_S09C_JOB_TABLE=<2-row phase-aware table>` with columns
  `candidate_id, family, raan_offset_deg, ma_offset_deg`
- `PAPER_BDS_FILE=<explicit BRDM file>`; the DOY131 file alone does not resolve
  the time-alignment question.

Recommended 2-row job table:

```csv
candidate_id,family,raan_offset_deg,ma_offset_deg
RNFC_Ns24_Np13_Nd1_idx0001,RNFC,90,90
WLC_Ns24_P2_S12_F1_RGT13_1,WALKER-LOWCOST,0,0
```

## Scale Note

- Historical four runs used `cycle_7d`, `n_epochs=1008`, `dt_min=10`.
- No reliable wall-clock duration is recorded in the manifests.
- The historical phase-robustness script comments estimate about 0.5 min per
  `cycle_7d` job on a single thread, but this is not a verified benchmark.
- For a 2-6 h demo, use 1 RNFC + 1 Walker, not the 240/120 candidate sweep.
- If "2-6 h" means simulation span rather than wall-clock budget, the current
  S09C cycle options are `debug_48h` (48 h) and `cycle_7d` (7 d); a 2-6 h span
  requires a future explicit time-grid contract, not a historical run.

## Alternative Pair

If the demo needs the pair that produced `121715Z` phase ranking, use:

- `RNFC_Ns24_Np13_Nd1_idx0004 | 270 | 180`
- `WLC_Ns24_P2_S12_F1_RGT13_1 | 0 | 0`

This is a valid secondary pair, but the primary recommendation remains
`idx0001 | 90 | 90` because it appears as top RNFC in both `060759Z` and
`123817Z`.

