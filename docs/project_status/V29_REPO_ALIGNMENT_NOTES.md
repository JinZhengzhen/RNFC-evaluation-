# V29 Repository Alignment Notes

- **Branch**: `audit/v29-alignment-pass`
- **Last updated**: 2026-05-20 (engineering readiness pass — DOP blocked)
- **official publication-grade result count**: **0**

## MATLAB path baseline (2026-05-19)

```text
+navperf/compute_DOP.m
+coverage/compute_access.m
+rnfc/enumerate_all.m
```

Full log: `docs/v29_pilot_run_matlab.log`  
Orchestrator: `tools/run_v29_pilot_campaign.m` (outside `scripts_paper/` so S00 does not flag namespace literals)

## Engineering readiness pass (2026-05-20)

- **Docs**: `docs/V29_ENGINEERING_READINESS_PASS.md`, `docs/V29_ENGINEERING_DOP_BLOCKERS.md`
- **Runner**: `tools/run_v29_engineering_readiness_pass.m`
- **DOP executed**: **NO** (`longest_contiguous_days=2 < 7`, no fixture, no engineering auth)
- Latest S08a: `v29_s08a_readiness_20260520T131852Z` (`engineering_prep`, 2-day BRDM)

## Contracts & tests

| Step | Result |
|------|--------|
| `S00_validate_paper_contracts` | PASS=175, WARNING=1, FAIL=0 |
| `run_paper_tests` | Passed=148, Failed=0, Incomplete=3 |

**Incomplete (expected)**:
- `paper_bds_broadcast_truth_validation_test` — no SP3/golden fixture
- `paper_s07a_scale_test` (×2) — full-archive design-skip

## Engineering-prep pilot runs (new run_ids — no overwrite of canonical dirs)

Registry: `docs/v29_pilot_run_ids.json`

| Step | run_id | result_level | Status |
|------|--------|--------------|--------|
| S08a BRDM readiness | `v29_s08a_readiness_20260520T131852Z` | `engineering_prep` | OK — **2-day** asset, contiguous span=2 (not 7–14d) |
| S09D DOP campaign plan | `v29_s09d_dop_campaign_plan_20260520T093440Z` | `pilot_diagnostic` | OK — 240 planned jobs, `plan_only=1`, `dop_computed=false` |
| S09A2 smoke | `v29_s09a2_smoke_20260520T043449Z` | `geometry_only` | OK — 8 jobs, 3×3 grid, 8/8 pass_geometry |
| S09A2 strict smoke | `v29_s09a2_strict_smoke_20260520T043437Z` | `geometry_only` | OK — `S09A2_STRICT_SCREEN=1`, 8/8 pass_geometry |
| S07a Ns=48 post-7.8 | `verify_s07a_after_7p8_20260519T154909Z` | `pilot_diagnostic` | OK — ~31s; compare `docs/v29_s07a_compare_phase7a_vs_after78.json` |
| S09A lattice | `v29_s09a_rgt_lattice_20260519T154909Z` | `design_only` | OK — orbital feasibility only (no BRDM/DOP) |
| S09B design matrix | `v29_s09b_design_matrix_20260519T154909Z` | `design_only` | OK |
| S09C0 materialization | `v29_s09c0_materialization_20260519T154909Z` | `pilot_diagnostic` | OK — 3264 smoke jobs |
| S09C1 geometry smoke | `v29_s09c1_geometry_smoke_20260519T155828Z` | `geometry_only` | OK — 240/240 valid; **RNFC=120, Walker=120**, imbalance=1.0 |
| S09a urban | — | framework | OK — hypothesis text only (no numeric ratios yet) |
| BDS truth test | — | — | Incomplete=1 (no fixture) |

### S07a vs Phase 7a (`20260517T_phase7a_s07a_full`)

- All five `research_questions` booleans remain **true** on new run (Q1–Q4 Walker/RNFC; Q3 RNFC best > Walker at Ns=24/48).
- Numeric deltas are small (post–Phase 7.8 evaluator/geometry path); e.g. R48_3 `improvement_pct` 5.16% (new) vs 5.13% (old).
- **Do not** cite old Phase 7a alone as post–7.8 evidence; prefer `verify_s07a_after_7p8_*` + `verify_s06_20260518T104415`.

### S09C1 family balance

- Reference imbalanced run preserved: `20260519T104943Z_phase9c1_geometry_focus_smoke`
- Balanced pilot: `v29_s09c1_geometry_smoke_20260519T155828Z` — `family_comparison_enabled=true`

### Phase 9A2 geometry pre-screen (implemented 2026-05-20)

- **Script**: `scripts_paper/S09A2_geometry_prescreen.m`
- **Canonical run**: `v29_s09a2_geometry_prescreen_20260520T042513Z`
- **240 jobs** (RNFC=120, Walker=120), `geometry_only`, ~37s wall time
- **pass_geometry=240** (pilot thresholds; not PDOP evidence)
- See `docs/V29_PHASE9A2_GEOMETRY_PRESCREEN_SUMMARY.md`
- Optional stricter thresholds: `S09A2_STRICT_SCREEN=1` (reject if `pct_ge2<10%`, `pct_ge3<5%`, etc.); smoke still 8/8 pass — full 240-job strict rerun not required for audit

### S09D DOP campaign planner (2026-05-20)

- **Script**: `scripts_paper/S09D_dop_campaign_planner.m`
- **Input**: S09A2 `pass_geometry` rows from `v29_s09a2_geometry_prescreen_20260520T042513Z`
- **Outputs** (`data/paper_results/v29_s09d_dop_campaign_plan_20260520T043800Z/`):
  - `dop_campaign_jobs.csv` / `.json` — 240 jobs, RNFC=120 / Walker=120
  - `dop_campaign_plan_summary.json`, `dop_campaign_plan_report.md`
  - `result_manifest.json`, `s09d_terminal.log`
- **Policy**: `official=false`, `publication_grade=false`, `result_level=pilot_diagnostic`, `plan_only=true` by default
- **DOP execution**: only if `PAPER_ALLOW_ENGINEERING=1` **and** `S09D_EXECUTE_DOP=1` (not set in audit pass; `n_dop_executed=0`)
- **Test**: `tests/paper_s09d_dop_campaign_planner_test.m` (5/5 pass)

`S09A` remains orbital/lattice `design_only` only (unchanged).

### Code fixes during pilot

- `S08a`: readiness `.md` no longer `writetable`-append to markdown
- `S09C1`: accept `raan_offset_deg` / `mean_anomaly_offset_deg` from Phase 9C0 job table
- `S09D`: plan table omits `pdop_mean` / `improvement_mean` until authorized DOP slice runs
- Orchestrator: `tools/run_v29_next_steps.m` (S09D → S08a → BDS test → S09A2 strict/smoke → S00 → tests)

## Policy reminders

- No `official=true` / `publication_grade=true` manifests created
- BRDM: 2-day readiness only — not 7/14-day engineering
- Do not upgrade `engineering_prep` → `engineering` without `PAPER_ALLOW_ENGINEERING=1` and ≥7 contiguous days

## See also

`docs/V29_REPO_ALIGNMENT_SUMMARY.md`
