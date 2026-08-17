# RESULT_LEVELS

**Purpose**: Single vocabulary for result maturity in this repository.  
**Last updated**: 2026-05-19 (V29 repo-alignment pass)

## Defined levels (low → high)

| Level | Meaning |
|-------|---------|
| **dry_run** | Gate / layout / manifest only; no numerical pipeline (`S01`). |
| **smoke** | Minimal sanity path; non-representative. |
| **pilot_diagnostic** | Structured diagnostic; **not** publication-certified. |
| **design_only** | Orbital/design lattice or matrix only; **no BRDM**, **no DOP**, **no BDS visibility campaign**. |
| **geometry_only** | Access/focus/visibility geometry metrics only; **no DOP** unless explicitly authorized elsewhere. |
| **engineering_prep** | Multi-day asset inventory, readiness reports, manifests; **not** a completed engineering campaign. |
| **engineering** | Repeatable engineering-scale slices; requires **`PAPER_ALLOW_ENGINEERING=1`**. |
| **paper_candidate** | **Forbidden** in current repository state. |
| **official_publication_grade** | **Forbidden** in current repository state. |

Legacy aliases (`legacy_archive`, `debug`, `pilot`, `template_only`) may appear in audit docs; new `scripts_paper` runs should prefer the vocabulary above.

## Default-allowed levels (manifest writer + S00 policy)

Without extra authorization, manifests may use:

- `dry_run`, `smoke`, `pilot_diagnostic`, `design_only`, `geometry_only`, `engineering_prep`

## Engineering authorization

- `engineering` requires environment variable **`PAPER_ALLOW_ENGINEERING=1`** at manifest write time.
- Fewer than **7** contiguous BRDM days → **not** `engineering` (use `engineering_prep` or `pilot_diagnostic` only).
- Current BRDM under `data/gnss_almanac/` is a **2-day pilot/readiness asset**, not a 7-day or 14-day engineering campaign.

## Hard rejects (manifest writer + S00)

- `result_level` ∈ {`official`, `official_publication_grade`, `paper_candidate`} → **error**
- `official` = **true** → **error**
- `publication_grade` = **true** → **error**
- `official_publication_grade` = **true** → **error**
- `design_only` / `geometry_only` with multiday-style `data_asset_id` (e.g. `*_07d_multiday`) → **error**

## Current repository fact

```text
official publication-grade result count = 0
Round 07B Phase 1–7.8 completed (local, non-official)
Phase 9A/9B/9C0/9C1 design/geometry artifacts exist; none are official
S08 multi-day pipeline = readiness/framework only (not engineering-complete)
```

**S00 PASS ≠ paper-ready.** **S01 dry-run ≠ scientific result.**

**Entry path**: All new paper runs use **`scripts_paper/`** and **`data/paper_results/<run_id>/`** only.

## Evidence discipline (V29)

- **Phase 7.8 structural repair** (fairness pre-check, unified Walker/RNFC orbit params, independent true-geometry test, full PDOP matrix) supersedes pre-7.8 fairness bugs.
- **S06 post-repair verify run**: `verify_s06_20260518T104415` — use for regression, not old Ns=48 Phase 7a alone.
- **Ns=48 Phase 7a** results are **not** valid post–Phase 7.8 engineering evidence until re-run under 7.8 rules.
- **Phase 9C1** with family job imbalance (e.g. RNFC≈236, Walker≈4) → **family_comparison_enabled=false**; no RNFC-vs-Walker conclusions.

## Precheck-forbidden levels

Levels `official` and `publication_grade` are **forbidden** and **must not** appear in precheck, smoke, or engineering-diagnostic outputs.
