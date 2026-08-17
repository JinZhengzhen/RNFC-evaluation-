# ROUND_07B_AUTHORIZATION_CANDIDATE_CHECKLIST

**Last updated**: 2026-05-16

Use before requesting user authorization for Round 07B. **Do not** mark “official ready”.

---

## Checklist

| # | Item | Pass criterion |
|---|------|----------------|
| 1 | S00 gate | `S00_validate_paper_contracts` **PASS** (0 FAIL) |
| 2 | result_manifest schema | `docs/schemas/result_manifest.schema.json` required fields complete |
| 3 | data asset policy | `DATA_ASSET_MANIFEST.md` single-day BRDM rules documented |
| 4 | clock model contract | `CLOCK_MODEL_DECISION.md` manifest `clock_model` rule present |
| 5 | evaluator contract | `docs/EVALUATOR_CONTRACT.md` present |
| 6 | Walker fairness contract | `docs/WALKER_BASELINE_FAIRNESS_CONTRACT.md` present |
| 7 | forbidden paths | No FAIL on `scripts_paper/*.m` executable scan |
| 8 | official count | **= 0** |
| 9 | Round 07B authorization | **NOT authorized** in `docs/ROUND_STATUS.md` |
| 10 | no official generated | No manifest with `official=true` or `result_level=official*` |
| 11 | no publication_grade | No manifest with `publication_grade=true` |
| 12 | S01 dry-run | At least one `dry_run` manifest under `data/paper_results/` |

---

## Final status (choose one)

| Status | Meaning |
|--------|---------|
| **NOT READY** | One or more checklist items FAIL |
| **AUTHORIZATION CANDIDATE** | All gate/docs items pass; user may authorize 07B |
| **LIMITED PILOT CANDIDATE** | Candidate + explicit scope for `smoke` / `pilot_diagnostic` only |

**Forbidden labels**: `official ready`, `publication-grade ready`.

---

## Current precheck expectation

After Round 07B precheck implementation: target **AUTHORIZATION CANDIDATE** if S00 PASS and tests pass.
