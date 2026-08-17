# Round 04 — Data asset manifest schema + safe empty-run directory mode

**Date**: 2026-05-10  
**Scope**: Documentation, JSON schema drafts, `scripts_paper` contract / template behaviour only. **No** numerical pipeline, **no** core algorithm package edits.

---

## 1. Files added or modified (this round)

| Action | Path |
|--------|------|
| **Added** | `docs/schemas/data_asset_manifest.schema.json` |
| **Added** | `docs/audits/ROUND04_DATA_ASSET_SCHEMA_REPORT.md` |
| **Modified** | `docs/schemas/result_manifest.schema.json` |
| **Modified** | `DATA_ASSET_MANIFEST.md` |
| **Modified** | `scripts_paper/S00_validate_paper_contracts.m` |
| **Modified** | `scripts_paper/S01_paper_run_template.m` |
| **Modified** | `data/paper_results/RUN_TEMPLATE/README.md` |
| **Modified** | `README.md` |

---

## 2. `data_asset_manifest.schema.json` summary

- **schema_name** / **schema_version**: `data_asset_manifest` / `0.1-draft`.
- **required_for_levels**: `paper_candidate`, `official_publication_grade`.
- **asset_classes**: region_shape, gnss_almanac, config_yaml, legacy_result, paper_result_candidate, generated_figure, source_data.
- **sha256_policy**: SHA-256 required per asset for promoted `paper_candidate` and `official_publication_grade`.
- **gnss_date_policy**: `date_start_utc` / `date_end_utc` required for `gnss_almanac`; single-day almanac cannot support 7d/14d official claims without additional dated assets.
- **legacy_asset_policy**: `legacy_result` cannot be official evidence without re-registration and recomputation.
- **fields**: documents `manifest_id`, `created_utc`, `run_id`, `assets[]` row shape, and `qualification` (including `official_data_qualification`, default false in repo fact block).
- **current_repository_fact**: `official_data_qualification: false`, `official_publication_grade_result_count: 0`.

---

## 3. `result_manifest.schema.json` updates (this round)

- Added **`data_asset_manifest_schema_path`**: `docs/schemas/data_asset_manifest.schema.json`.
- Added **`publication_binding_rules`**: `data_asset_manifest_path` required for paper_candidate / official_publication_grade; `result_level` official requires linked asset manifest `qualification.official_data_qualification=true`; `uses_latest_txt` and `uses_legacy_data_results` must be false for those levels; `source_data_dir` must be under `data/paper_results/<run_id>/source_data`.
- Extended **`references`** to include the data asset schema path.
- Tightened field descriptions for **`result_level`**, **`data_asset_manifest_path`**, **`source_data_dir`**.

---

## 4. `S00_validate_paper_contracts.m` summary

- New **required file** check: `docs/schemas/data_asset_manifest.schema.json` must exist.
- No new numerical calls, no `.mat` scanning, no `data/results` content scan, no evaluator calls (unchanged discipline).

---

## 5. `S01_paper_run_template.m` — empty directory mode

- New environment variable: **`PAPER_CREATE_EMPTY_RUN_DIRS`** (`true` / `1` / `yes` / `on`).
- When set: creates only `data/paper_results/<run_id>/` and subdirs **`config_snapshot/`**, **`source_data/`**, **`logs/`**, **`paper_figures/`**, **`reports/`** (empty); writes **`README_NOT_A_RESULT.md`** once if absent (states template origin, not a numerical result, official count remains 0).
- Does **not** populate `source_data` or `paper_figures`, does **not** write `figure_manifest.json` or real manifests unless **`PAPER_WRITE_TEMPLATE_MANIFEST=true`** (existing DRAFT `result_manifest.json` with `result_level: template_only` unchanged).
- **`PAPER_RUN_ID`** still required; default path print + return behaviour preserved when flags off.

---

## 6. Was `S00_validate_paper_contracts.m` executed?

- **No** (MATLAB batch not run in this audit pass). Logic reviewed: file existence + text scan only.

---

## 7. Was `S01_paper_run_template.m` executed?

- **No** (avoids creating `data/paper_results/<test_run_id>/` in workspace; behaviour verified by code review).

---

## 8. If S01 had been run with empty-dir mode

- Expected: only empty directories + `README_NOT_A_RESULT.md` (no `.mat`, no legacy copy, no evaluator).

---

## 9. Core algorithm packages touched?

- **No.** Confirmed no edits under `+navperf`, `+coverage`, `+orbit`, `+rnfc`, `+validate`.

---

## 10. Numerical pipeline executed?

- **No.** No `s03c` / `s03b` / `s08` / `s09` / `s10` / `s11` / `s12`, no navperf/coverage evaluators from this round’s changes.

---

## 11. Generated `.mat` / numeric CSV / figures?

- **No** (no MATLAB runs for this round’s verification).

---

## 12. `scripts_paper` — `latest.txt` as machine input?

- **No.** `S00` contains the string `latest.txt` only inside the **forbidden-pattern** scanner (by design). **`S01`** does not reference `latest.txt` for resolution.

---

## 13. Current official publication-grade result count

- **0** (unchanged).

---

## 14. Round 05 suggestions

1. Implement **`evaluator_version`** as a code constant and echo it into future `result_manifest.json` drafts.
2. Add optional **`data_asset_manifest.json` DRAFT** writer (same discipline as `PAPER_WRITE_TEMPLATE_MANIFEST`: never `paper_candidate` / `official_publication_grade` without gates).
3. Extend **S00** to validate JSON parseability of both schema files via `jsondecode` (still no payload reads).
4. Document **SHA-256 registration** workflow (tooling or manual step) for first real `paper_candidate` promotion path.
5. Keep **S12 / Walker–RNFC parity** out of paper claims until a dedicated fairness / shared-evaluator round is completed.
