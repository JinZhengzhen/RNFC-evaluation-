# EVALUATOR_CONTRACT

**Purpose**: Document the **shared-evaluator discipline** required before any `paper_candidate` or `official_publication_grade` comparative claim (RNFC vs Walker vs BDS-only).  
**Round 02 status**: **Documentation only**—no MATLAB code in `+navperf`, `+coverage`, `+orbit`, `+rnfc`, or `+validate` was modified.  
**Round 07B precheck**: Walker fairness frozen in **`docs/WALKER_BASELINE_FAIRNESS_CONTRACT.md`** (linked below).

---

## 1. Purpose (normative)

Future RNFC, Walker, and BDS-only evaluations that feed the same comparative table **must** share:

- The same **evaluator entry points** (function names + version string),
- The same **grid**, **time vector**, **mask/window**, **almanac asset**, **BDS filter version**, **clock model**, and **access/DOP options** (including `store_sat_ecef` policy),

or the comparison is **out of contract** for publication-grade use (`RESULT_LEVELS.md`, `BACKGROUND_SYNC §3.4`).

---

## 2. Current evaluator entry points (from codebase audit)

| Entry | Role |
|-------|------|
| `navperf.dop_timeseries` | Primary hybrid / BDS-only DOP time series (`+navperf/dop_timeseries.m`). |
| `navperf.gnss_visibility` | GNSS/BDS visibility + optional `sat_ecef` for DOP (`+navperf/gnss_visibility.m`). |
| `navperf.geometry_matrix` | Line-of-sight / clock-column assembly (`+navperf/geometry_matrix.m`). |
| `navperf.compute_DOP` | DOP scalars from `H` (`+navperf/compute_DOP.m`). |
| `coverage.compute_access` | LEO access tensor; must supply `store_sat_ecef` when feeding `dop_timeseries` (`+coverage/compute_access.m`). |
| `opt.objective_navperf` | Optimizer inner loop calling `navperf.dop_timeseries` (`+opt/objective_navperf.m`). |

**Legacy / isolated** (not part of future paper pipeline unless re-migrated):

- `scripts_legacy/s03_evaluate_navperf.m`, `scripts_legacy/s05_compare_with_walker.m` — synthetic GNSS anchors + bare `data/results` paths (Round 01).

---

## 3. Required shared-evaluator discipline (`paper_candidate` / `official_publication_grade`)

All bullets apply **pairwise** to any designs appearing in the same summary table:

1. **Same grid** (`coverage.load_region` + `coverage.make_grid` parameters).  
2. **Same `t_arr`** (start, `dt`, length, `TimeZone='UTC'`).  
3. **Same GNSS almanac asset** (`data_asset_id` → same file bytes).  
4. **Same BDS filter chain version** (`bds_filter_version`; see `BDS_FILTER_CONTRACT.md`).  
5. **Same `min_elevation_deg`** (and sensor cone / half-angle if used).  
6. **Same clock model** (`clock_model_id`, `clock_per_system`; see `CLOCK_MODEL_DECISION.md`).  
7. **Same DOP evaluator** (`evaluator_version` + `navperf.dop_timeseries` options).  
8. **Same mask / demand window** (`tempwin.define_window` equivalent spec + same lon reference policy).  
9. **Same RNFC/Walker phase-search policy** when claiming “best of scan”—documented per run (not ad-hoc per arm).  
10. **Same `store_sat_ecef` / precision** path for LEO and GNSS access feeding DOP.  
11. **Same duration qualification** (`duration_days` + `duration_start_utc` / `duration_end_utc` in manifest).

### Walker baseline fairness (normative)

See **`docs/WALKER_BASELINE_FAIRNESS_CONTRACT.md`** for **Walker-Free**, **Walker-LowCost**, and **Walker-Matched** definitions. Comparative tables must satisfy:

- same data (identical bytes)
- same data_asset_id (registered almanac / asset row)
- same evaluator (identical entry points and options)
- same evaluator_version (frozen manifest token)
- same clock_model (identical `clock_model` object on all arms)
- **comparable search space** (no RNFC-only optimization)

---

## 4. Current known gaps (honest inventory)

| Gap | Evidence / risk |
|-----|-------------------|
| `latest.txt` machine fallback | Multiple root `s*.m` still `fileread` experiment id from `data/results/latest.txt` (Round 00 §4; Round 01 report §6). |
| `evaluator_version` missing | No symbol in codebase; manifests cannot yet assert frozen evaluator revision. |
| `bds_filter_version` missing | Filter logic exists in `+navperf` but no version tag emitted to results. |
| `local_load_bds3` duplication | Same almanac chain reimplemented per script → drift risk (Round 00 §8). |
| **S12** not using `navperf.dop_timeseries` | `s12_commute_stability_optimize.m` uses visibility-only commute score; `store_sat_ecef` false in local access. |
| **S12** RNFC vs Walker asymmetry | RAAN/M scan vs single Walker reference (Round 00 §6 / §10). |
| Synthetic legacy chain | Isolated under `scripts_legacy/`; must not leak into BDS-only official claims. |

---

## 5. Non-action statement (Round 02)

**No** changes were made in Round 02 to:

- `navperf.dop_timeseries`, `geometry_matrix`, `gnss_visibility`, `compute_DOP`, or `coverage.compute_access` implementations.

This file **freezes documentation expectations** only; code migration is deferred to later authorised rounds.
