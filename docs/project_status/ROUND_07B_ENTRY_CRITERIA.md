# ROUND_07B_ENTRY_CRITERIA

**Last updated**: 2026-05-16 (authorization candidate precheck)

---

## Current status

```text
Round 07B NOT authorized
Round 07B authorization candidate work in progress / completed (precheck only)
official publication-grade result count = 0
scripts_paper supports dry-run / smoke / pilot diagnostic only
```

This round **does not** authorize Round 07B execution. It only hardens gates and documentation.

---

## Entry requirements (when user authorizes Round 07B)

1. **User explicitly authorizes Round 07B** in writing (prompt, issue, or sign-off).
2. **`S00_validate_paper_contracts.m` PASS** (no FAIL on paper executable path).
3. **`S01` dry-run manifest** exists under `data/paper_results/<run_id>/` with full `required` fields.
4. **No official results** — count remains **0**.
5. **No** `publication_grade=true` manifests.
6. **Forbidden paths** remain blocked:
   - no `data/results/*.mat` as paper input
   - no `latest.txt` machine input in `scripts_paper/`
   - no `scripts_legacy` as paper entry
   - no root `s*.m` as `pipeline_entry`
7. All paper outputs under **`data/paper_results/<run_id>/`** with **`result_manifest.json`** per run.

---

## Still forbidden without separate promotion round

- `official` / `official_publication_grade` results
- `publication_grade=true`
- 7d / 14d official campaigns
- Large RGT / RAAN / M publication scans
- Single-day BRDM for **engineering** or **official** conclusions

---

## References

- `docs/NEXT_ROUND_AUTHORIZATION_GATE.md`
- `docs/ROUND_07B_AUTHORIZATION_CANDIDATE_CHECKLIST.md`
- `docs/audits/ROUND07B_PRECHECK_REPORT.md`
