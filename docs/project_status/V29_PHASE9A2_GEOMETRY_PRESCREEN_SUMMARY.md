# V29 Phase 9A2 Geometry-Only Pre-Screen

**Script**: `scripts_paper/S09A2_geometry_prescreen.m`  
**Distinction**: `S09A` = RGT orbital/lattice feasibility (`design_only`, no access). **S09A2** = LEO access/visibility geometry pre-screen (`geometry_only`, no DOP).

## Canonical pilot run (2026-05-20)

| Field | Value |
|-------|--------|
| **run_id** | `v29_s09a2_geometry_prescreen_20260520T042513Z` |
| **result_level** | `geometry_only` |
| **official / publication_grade** | false / false |
| **dop_computed / pdop_computed** | false / false |
| **data_asset_id** | `geometry_only_no_brdm` |
| **grid** | `pilot_7x7` (49 points, fallback band) |
| **time** | 2025-05-05 UTC, 5 min × 289 epochs (~24h) |
| **mask** | `open_sky_10deg` (min elevation 10°) |
| **Jobs** | 240 / 3264 selected (family-balanced) |
| **RNFC / Walker** | 120 / 120 |
| **imbalance_ratio** | 1.0 |
| **family_comparison_enabled** | true |
| **pass / diagnostic / reject** | 240 / 0 / 0 |

**Outputs**: `data/paper_results/<run_id>/`

- `geometry_prescreen_results.csv` / `.json`
- `geometry_prescreen_summary.json`
- `geometry_prescreen_report.md`
- `selected_jobs.csv` / `.json`
- `result_manifest.json`
- `s09a2_terminal.log`

## Screening semantics

- `pass_geometry` → eligible for **later** DOP evaluation only; **not** PDOP superiority.
- No BRDM load; no `compute_DOP` / `dop_timeseries`.
- Top geometry labels (pct_ge3 / commute / balance) are **descriptive ranks**, not official conclusions.

## Environment variables

| Variable | Purpose |
|----------|---------|
| `PAPER_RUN_ID` | Explicit run directory |
| `PHASE9C0_RUN_ID` | Source materialization run |
| `S09A2_PHASE_SCAN_JOBS_PATH` | Override job CSV |
| `S09A2_MAX_JOBS` | Cap (default 240) |
| `S09A2_SMOKE` | Smoke mode: 8 jobs, 3×3 grid, 60 min steps |
| `S09A2_STRICT_SCREEN` | Stricter reject/diagnostic thresholds (see below) |
| `S09A2_GRID_MODE` | `pilot_7x7`, `pilot_3x3`, or CCEC |

## Threshold modes

| Mode | Env | Reject if (among valid epochs) |
|------|-----|--------------------------------|
| **Pilot (default)** | — | `coverage_ratio<0.05` OR `pct_ge2<1%` OR `pct_ge3<0%` |
| **Strict** | `S09A2_STRICT_SCREEN=1` | `coverage_ratio<0.15` OR `pct_ge2<10%` OR `pct_ge3<5%` |

Pilot thresholds are intentionally permissive for the first 240-job pass (all `pass_geometry`). Strict mode is available for future campaigns without enabling DOP.

## Smoke / strict smoke runs (2026-05-20)

| run_id | Jobs | Grid | pass / diag / reject |
|--------|------|------|----------------------|
| `v29_s09a2_smoke_20260520T043449Z` | 8 (4 RNFC + 4 Walker) | `pilot_3x3` | 8 / 0 / 0 |
| `v29_s09a2_strict_smoke_20260520T043437Z` | 8 + `S09A2_STRICT_SCREEN=1` | `pilot_3x3` | 8 / 0 / 0 |

Invoke: `setenv('S09A2_SMOKE','1')` then `S09A2_geometry_prescreen.m` with optional `PAPER_RUN_ID`.

## Downstream: S09D DOP campaign plan

- **Planner**: `scripts_paper/S09D_dop_campaign_planner.m`
- **Plan run**: `v29_s09d_dop_campaign_plan_20260520T043800Z`
- **Input**: all 240 `pass_geometry` jobs from canonical S09A2 run
- **result_level**: `pilot_diagnostic`; `plan_only=true`; no DOP unless `PAPER_ALLOW_ENGINEERING=1` and `S09D_EXECUTE_DOP=1`

## Tests

- `tests/paper_s09a2_geometry_prescreen_test.m` — smoke execution + policy checks
- `tests/paper_s09d_dop_campaign_planner_test.m` — plan-only discipline (5/5)
