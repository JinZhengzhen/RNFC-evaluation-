# V29 Engineering Readiness Pass

**Date (UTC)**: 2026-05-20T13:18:00Z (baseline) / 2026-05-20T13:18:55Z (S08a)  
**Branch**: `audit/v29-alignment-pass`  
**Round goal**: Strict readiness before any true Engineering DOP campaign — **blocker pass only; DOP not executed**.

**official publication-grade result count remains 0.**

---

## Audit snapshot

### Recent commits (`git log --oneline -8`)

```
9910356 Merge pull request #1 from JinZhengzhen/codex/prelude-largest-update
cfc8d5f 史上最大更新的前奏！！ add commute-stability optimization foundation
5ca61ed docs: add Design Concept (课题、设计思路与架构)
5fa9074 Initial commit: TW-RNFC-LEO MATLAB codebase, tests, and Walker comparison
```

### `git status` summary

- Branch: `audit/v29-alignment-pass`
- Many modified/renamed core paths and extensive untracked `scripts_paper/`, `docs/`, `data/paper_results/`, `tests/`
- No commit performed in this pass

### Round prohibitions (enforced)

1. No `official` / `publication_grade` / `paper_candidate` manifests
2. No upgrading 2-day BRDM to `engineering`
3. No overwrite of canonical `data/paper_results` runs
4. No edits to core DOP/visibility/orbit math (`compute_DOP`, `geometry_matrix`, `dop_timeseries`, `compute_access`, `+orbit/*`)
5. No DOP-driven changes to design matrix / catalogs / phase rules
6. No RNFC-only optimization bias vs Walker
7. No superiority / publication-grade wording in reports

---

## MATLAB path baseline

| Function | Resolved path |
|----------|----------------|
| `navperf.compute_DOP` | `+navperf/compute_DOP.m` |
| `navperf.dop_timeseries` | `+navperf/dop_timeseries.m` |
| `coverage.compute_access` | `+coverage/compute_access.m` |
| `rnfc.enumerate_all` | `+rnfc/enumerate_all.m` |
| `validate.build_walker_delta` | `+validate/build_walker_delta.m` |

Runner: `tools/run_v29_engineering_readiness_pass.m`  
Machine log: `docs/v29_engineering_readiness_pass_output.txt`

---

## S00 / tests (this pass)

| Check | Result | Notes |
|-------|--------|-------|
| `S00_validate_paper_contracts` | **PASS=175, WARN=1, FAIL=0** | WARN: RESULT_LEVELS precheck-forbidden doc |
| `paper_s09d_dop_campaign_planner_test` | **5/5 pass** | plan_only discipline |
| `paper_bds_broadcast_truth_validation_test` | **Incomplete=1** | missing fixture |
| `run_paper_tests` | **148 / 0 / 3** | same 3 expected Incomplete (see blockers doc) |

---

## A. BRDM readiness (S08a)

| Field | Value |
|-------|--------|
| **run_id (this pass)** | `v29_s08a_readiness_20260520T131852Z` |
| Prior autorun | `v29_s08a_readiness_20260520T093440Z` |
| `n_brdm_files` | 2 |
| `longest_contiguous_days` | **2** |
| DOY | 125, 126 (year 2025) |
| `data_asset_id` | `gnss_brdm_readiness_2d` |
| `result_level` | `engineering_prep` |
| `official` / `publication_grade` | false / false |
| Manifest artifact | `data_asset_manifest_candidate.json` (S08a naming) |
| Report | `data_asset_readiness_report.md`, `brdm_inventory.csv` |

**Decision**: `longest_contiguous_days < 7` → **insufficient BRDM continuity for engineering DOP campaign**. Do not set `PAPER_ALLOW_ENGINEERING=1`.

---

## B. BDS independent truth validation

| Field | Value |
|-------|--------|
| Expected fixture | `tests/fixtures/bds_broadcast_truth_sp3.csv` |
| Present | **No** |
| Test status | **Incomplete** |
| Parser self-golden | **Forbidden** |

---

## C. S09D DOP campaign plan review

**Plan run_id**: `v29_s09d_dop_campaign_plan_20260520T093440Z`  
(Canonical earlier: `v29_s09d_dop_campaign_plan_20260520T043800Z` — not overwritten.)

| Check | Result |
|-------|--------|
| jobs_total | 240 |
| RNFC | 120 |
| Walker | 120 |
| imbalance_ratio | 1.0 |
| family_comparison_enabled | true |
| plan_only | true |
| dop_computed / pdop_computed | false / false |
| n_dop_executed | 0 |
| pdop_mean / improvement_mean columns | absent |
| execute_dop true count | 0 |
| source_s09a2_run_id | `v29_s09a2_geometry_prescreen_20260520T042513Z` |

Per-job table includes: `dop_job_id`, `design_id`, `candidate_id`, `family`, `phase_offset_id`, offsets, `grid_id`, `time_grid_id`, `mask_id`, `expected_output_dir`, `manifest_path`. Run-level `result_level=pilot_diagnostic` in `result_manifest.json`.

---

## D. Engineering DOP gate (section 6)

| Condition | Met? |
|-----------|------|
| A — S00 no FAIL | Yes |
| B — tests no FAIL | Yes |
| C — S09D 5/5 | Yes |
| D — BRDM ≥7 days | **No (2 days)** |
| E — family balance | Yes |
| F — manifest guards | Yes |
| G — user DOP authorization | **No (this round)** |
| H — env engineering flags | **No** |

**DOP executed this round**: **NO**

---

## E. Canonical references (unchanged)

| Step | run_id |
|------|--------|
| S07a post-7.8 | `verify_s07a_after_7p8_20260519T154909Z` |
| S09A2 geometry | `v29_s09a2_geometry_prescreen_20260520T042513Z` |
| S09A2 strict smoke | `v29_s09a2_strict_smoke_20260520T093440Z` |

---

## F. New / updated files (this pass)

| File | Action |
|------|--------|
| `docs/V29_ENGINEERING_READINESS_PASS.md` | created/updated |
| `docs/V29_ENGINEERING_DOP_BLOCKERS.md` | created |
| `docs/v29_engineering_readiness_pass_output.txt` | created |
| `tools/run_v29_engineering_readiness_pass.m` | created |
| `data/paper_results/v29_s08a_readiness_20260520T131852Z/` | new S08a run (no canonical overwrite) |
| `docs/V29_REPO_ALIGNMENT_NOTES.md` | updated |
| `docs/V29_REPO_ALIGNMENT_SUMMARY.md` | updated |
| `docs/v29_pilot_run_ids.json` | updated |

---

## G. Optional S09A2 strict full 240-job rerun

**Not executed** this round (strict smoke 8/8 already documented). Available when tightening geometry screen without enabling DOP.

---

## H. Remaining blockers

See `docs/V29_ENGINEERING_DOP_BLOCKERS.md`.

1. BRDM ≥7 contiguous days  
2. BDS SP3/golden ECEF fixture  
3. Explicit user authorization + env flags for limited DOP smoke  

---

## I. Git status

Uncommitted working tree on `audit/v29-alignment-pass`; see `git status --short` at pass start. **No auto-commit.**
