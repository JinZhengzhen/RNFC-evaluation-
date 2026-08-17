# V29 Repository Alignment Summary

**Date**: 2026-05-20 (engineering readiness pass)  
**Branch**: `audit/v29-alignment-pass`  
**Scope**: Governance, documentation, manifest/result_level guards, Phase 9 semantic fixes, S09C1 family-balanced sampling. **No official / publication_grade outputs. No core DOP math changes.**

---

## 1. Executive summary

V29 alignment pass completed on branch `audit/v29-alignment-pass`. Manifest writer now enforces default-allowed result levels, hard-rejects official/publication_grade/paper_candidate, requires `PAPER_ALLOW_ENGINEERING=1` for `engineering`, and blocks multiday-style `data_asset_id` on design/geometry-only runs. Phase 9A/B/C0/C1 semantics and S09C1 family-balanced job selection were corrected. Documentation was synced to Round 07B Phase 1–7.8 completion, Phase 7.8 repair evidence, 2-day BRDM readiness, and zero official results.

**Validation (2026-05-20)**: S00 **175 PASS / 1 WARN / 0 FAIL**; `run_paper_tests` **148 passed, 0 failed, 3 incomplete** (BDS truth fixture; S07a full-archive design-skip ×2).

**Engineering-prep pilot**: Registry `docs/v29_pilot_run_ids.json` — S08a 2-day readiness (`v29_s08a_readiness_20260520T043430Z`), S07a post-7.8 verify, Phase 9A–9C1 chain, balanced S09C1 (120/120).

**Phase 9A2 (2026-05-20)**: Canonical geometry pre-screen `v29_s09a2_geometry_prescreen_20260520T042513Z` (240 jobs, all `pass_geometry`, no DOP). Smoke runs: `v29_s09a2_smoke_*`, `v29_s09a2_strict_smoke_*` (8 jobs each). Details: `docs/V29_PHASE9A2_GEOMETRY_PRESCREEN_SUMMARY.md`.

**S09D DOP campaign plan (2026-05-20)**: `v29_s09d_dop_campaign_plan_20260520T093440Z` — 240 jobs from S09A2 `pass_geometry`, `plan_only=true`, `dop_computed=false`. No PDOP/improvement columns in plan table.

**Engineering readiness pass (2026-05-20)**: DOP **not executed** — BRDM contiguous days=2, BDS fixture missing. See `docs/V29_ENGINEERING_READINESS_PASS.md` and `docs/V29_ENGINEERING_DOP_BLOCKERS.md`. Latest S08a: `v29_s08a_readiness_20260520T131852Z`.

**official publication-grade result count remains 0.**

---

## 2. Changed files (V29 pass — representative)

| Area | Files |
|------|--------|
| Manifest gates | `scripts_paper/paper_utils/write_result_manifest.m` |
| Phase 9 | `S09A_rgt_lattice_feasibility.m`, `S09B_design_matrix_builder.m`, `S09C0_candidate_materialization.m`, `S09C1_geometry_focus_smoke_scan.m` |
| S08 readiness | `S08a_prepare_multiday_data.m` |
| Pilot orchestrator | `tools/run_v29_pilot_campaign.m` |
| S09C1 job-column fix | `S09C1_geometry_focus_smoke_scan.m` |
| Phase 9A2 geometry pre-screen | `S09A2_geometry_prescreen.m` |
| S09D DOP campaign planner | `S09D_dop_campaign_planner.m` |
| Next-steps orchestrator | `tools/run_v29_next_steps.m` |
| Engineering readiness runner | `tools/run_v29_engineering_readiness_pass.m` |
| Engineering blockers | `docs/V29_ENGINEERING_DOP_BLOCKERS.md` |
| Phase 9A2 tests | `tests/paper_s09a2_geometry_prescreen_test.m` |
| S09D tests | `tests/paper_s09d_dop_campaign_planner_test.m` |
| BDS fixture README | `tests/fixtures/README.md` |
| Urban wording | `S09a_urban_masking_analysis.m` |
| Tests | `paper_manifest_guard_test.m`, `paper_result_level_guard_test.m`, `paper_s09a/b/c0/c1_*_test.m`, `paper_s08_data_readiness_test.m`, `paper_bds_broadcast_truth_validation_test.m`, `paper_write_manifest_test.m`, `paper_s09c1_geometry_focus_smoke_test.m` |
| Docs | `README.md`, `docs/RESULT_LEVELS.md`, `docs/ROUND_STATUS.md`, `docs/DATA_ASSET_MANIFEST.md`, `docs/CURRENT_RISK_REGISTER.md`, `docs/TEST_MATRIX.md`, `data/paper_results/README.md`, `docs/V29_REPO_ALIGNMENT_NOTES.md` |

---

## 3. Tests run and results

| Command | Result |
|---------|--------|
| `S00_validate_paper_contracts` | PASS=175, WARNING=1, FAIL=0 |
| `tests/run_paper_tests.m` | Passed=148, Failed=0, Incomplete=3 |
| `paper_s09d_dop_campaign_planner_test` | 5/5 pass |

**Incomplete (by design)**:
- `paper_bds_broadcast_truth_validation_test` — no SP3/golden fixture
- `paper_s07a_scale_test` (2 tests) — full-archive reference checks skipped in quick mode

---

## 4. New/updated tests

- `paper_manifest_guard_test` — official/publication_grade/paper_candidate/engineering env
- `paper_result_level_guard_test` — design_only / geometry_only / engineering_prep
- `paper_s09a_provenance_test`, `paper_s09b_design_matrix_contract_test`
- `paper_s09c0_materialization_contract_test`, `paper_s09c1_family_balance_test`
- `paper_s08_data_readiness_test`, `paper_bds_broadcast_truth_validation_test`

---

## 5. Manifest / result_level guard status

- Default allowed: `dry_run`, `smoke`, `pilot_diagnostic`, `design_only`, `geometry_only`, `engineering_prep`
- `engineering` → requires `PAPER_ALLOW_ENGINEERING=1`
- Hard fail: `official=true`, `publication_grade=true`, forbidden levels
- Design/geometry-only cannot use multiday BRDM-style `data_asset_id`

---

## 6. Phase 9A semantic correction

`S09A` = RGT lattice / altitude **orbital feasibility only**; default `data_asset_id=design_only_no_brdm`, `result_level=design_only`; report states no BRDM, no BDS baseline, no DOP, no access unless computed.

**Not** “full geometry pre-screen” until coverage/temporal metrics exist (see `RESULT_LEVELS.md` / future Phase 9A geometry spec).

---

## 7. Phase 9B design matrix freeze status

Design matrices include governance columns (`frozen`, `eligible_for_dop`, `phase_offset_id`, orbit params, etc.). Walker matrix now carries `Np`/`Nd` from shortlist (fix for governance attach). No `pdop_mean` / `improvement_mean` in design matrix.

---

## 8. Phase 9C0 materialization contract status

Smoke jobs extended with `run_mode=geometry_only`, `manifest_path`, offsets, status fields. Default is not `dop_engineering`.

---

## 9. Phase 9C1 family balance status

Default job selection uses **family-balanced** interleaving; summary reports `selected_jobs_by_family`, `imbalance_ratio`, `family_comparison_enabled` (false if ratio > 2.0). Reference run `20260519T104943Z_phase9c1_*` remains imbalanced historically; new runs should target ~50/50 at `max_jobs=240`.

---

## 10. S08 multi-day readiness status

`S08a` scans `data/gnss_almanac/BRDM*.rnx`, emits `data_asset_manifest.json` + `data_asset_readiness_report.md` at `engineering_prep`. Latest: `v29_s08a_readiness_20260520T043430Z` — **2 files, contiguous span=2 days**; target 7–14 days **not met** (no upgrade to `engineering`). S08B/S08C remain framework unless explicitly authorized.

---

## 11. BDS parser truth validation status

Framework test `paper_bds_broadcast_truth_validation_test` — **Incomplete** (missing `tests/fixtures/bds_broadcast_truth_sp3.csv`; see `tests/fixtures/README.md`). Documented in `DATA_ASSET_MANIFEST.md`. No self-referential golden-from-parser.

---

## 12. Remaining blockers before Engineering

1. ≥7 contiguous BRDM days registered and authorized (`PAPER_ALLOW_ENGINEERING=1`).
2. Post–Phase 7.8 re-run of Ns=48 and any engineering-scale campaigns.
3. Independent BDS broadcast truth fixture (SP3/golden ECEF).
4. Full Phase 9A geometry pre-screen metrics (coverage, temporal, corridor).
5. Urban scripts: solvable-epoch ratios and conditional PDOP reporting (framework-only today).

---

## 13. Explicit statement

**official publication-grade result count = 0.**  
No new manifests with `official=true` or `publication_grade=true` were created in this pass.
