# V29 Engineering DOP Blockers

**Date (UTC)**: 2026-05-20  
**Branch**: `audit/v29-alignment-pass`  
**Pass**: Engineering readiness (readiness/blocker only — **no DOP executed**)

**official publication-grade result count remains 0.**

---

## 1. Current readiness status

| Area | Status |
|------|--------|
| Repo alignment / manifest guards | OK (S00 PASS=175, WARN=1, FAIL=0) |
| Paper tests | OK (148 pass, 0 fail, 3 incomplete — expected) |
| S09D campaign plan | OK (240 jobs, family-balanced, plan_only) |
| BRDM multi-day asset | **BLOCKED** (2 contiguous days only) |
| BDS independent truth | **BLOCKED** (fixture missing) |
| Engineering DOP execution | **NOT RUN** |

---

## 2. BRDM continuity status

| Field | Value |
|-------|--------|
| Latest S08a run_id | `v29_s08a_readiness_20260520T131852Z` |
| `n_brdm_files` | 2 |
| `longest_contiguous_days` | **2** |
| DOY list | 125, 126 (2025) |
| `data_asset_id` | `gnss_brdm_readiness_2d` |
| `result_level` | `engineering_prep` (required; not `engineering`) |
| Files | `BRDM00DLR_S_20251250000_01D_MN.rnx`, `BRDM00DLR_S_20251260000_01D_MN.rnx` |

**Blocker**: `longest_contiguous_days < 7` → **insufficient BRDM continuity for engineering DOP campaign**.  
`PAPER_ALLOW_ENGINEERING=1` must **not** be set for DOP until ≥7 contiguous days are registered.

---

## 3. BDS truth validation status

| Field | Value |
|-------|--------|
| Fixture path | `tests/fixtures/bds_broadcast_truth_sp3.csv` — **missing** |
| Test | `paper_bds_broadcast_truth_validation_test` |
| Result | **Incomplete** (design: no parser self-golden) |
| RMS / p95 / max ECEF | N/A |

**Blocker**: BDS independent truth validation remains incomplete due to missing SP3/golden ECEF fixture.

---

## 4. S09D plan status

| Field | Value |
|-------|--------|
| Canonical plan run_id | `v29_s09d_dop_campaign_plan_20260520T093440Z` |
| `jobs_total` | 240 |
| RNFC / Walker | 120 / 120 |
| `imbalance_ratio` | 1.0 |
| `family_comparison_enabled` | true |
| `plan_only` | true |
| `dop_computed` / `pdop_computed` | false / false |
| `n_dop_executed` | 0 |
| `pdop_mean` / `improvement_mean` in jobs CSV | **absent** (correct) |
| `paper_s09d_dop_campaign_planner_test` | 5/5 pass |

Source geometry: `v29_s09a2_geometry_prescreen_20260520T042513Z` (240 `pass_geometry`).

---

## 5. Tests status (engineering readiness pass)

| Check | Result |
|-------|--------|
| `S00_validate_paper_contracts` | PASS=175, WARN=1, FAIL=0 |
| `run_paper_tests` | Passed=148, Failed=0, Incomplete=3 |
| `paper_s09d_dop_campaign_planner_test` | 5/5 |
| `paper_bds_broadcast_truth_validation_test` | Incomplete=1 |

**Incomplete (expected)**:
- BDS truth fixture pending
- `paper_s07a_scale_test` ×2 (full-archive design-skip)

---

## 6. Why DOP was not executed

Hard gate **condition D** failed: `longest_contiguous_days = 2 < 7`.

Additional gates not satisfied for execution:
- **Condition G**: no explicit user authorization for engineering DOP this round
- **Condition H**: `PAPER_ALLOW_ENGINEERING=1` and `S09D_EXECUTE_DOP=1` were **not** set (by design)

Conditions A–C and E–F were satisfied; DOP was still blocked on data + authorization policy.

---

## 7. Exact requirements to proceed

1. Add **≥7 contiguous days** of BRDM under `data/gnss_almanac/` (target 7–14 for limited prep; ≥14 for full engineering campaign candidate).
2. Rerun `S08a_prepare_multiday_data.m` → new `v29_s08a_readiness_*` with updated manifest and inventory.
3. Add independent fixture: `tests/fixtures/bds_broadcast_truth_sp3.csv` (SP3 or golden ECEF; not parser output).
4. Rerun `paper_bds_broadcast_truth_validation_test` until pass or documented threshold fail.
5. Rerun `S00_validate_paper_contracts` and `run_paper_tests` (zero FAIL).
6. Confirm S09D plan still 240/120/120 with `plan_only` manifest.
7. Only after explicit authorization:
   - `setenv('PAPER_ALLOW_ENGINEERING','1')`
   - `setenv('S09D_EXECUTE_DOP','1')`
8. Start **limited** DOP (smoke 4+4 jobs) before any 240-job campaign.

---

## 8. Explicit statement

- No `official=true` or `publication_grade=true` manifests were created in this pass.
- No engineering DOP time series or full PDOP matrices were computed.
- Do not interpret geometry pre-screen or plan tables as RNFC vs Walker superiority or publication-grade evidence.
