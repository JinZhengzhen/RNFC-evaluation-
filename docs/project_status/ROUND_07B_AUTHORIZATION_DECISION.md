# Round 07B Authorization Decision

**Document role**: Authorization **decision record only** — does **not** grant Round 07B.  
**Last updated**: 2026-05-19 (V29 alignment — limited 07B scope active)  
**Prerequisite**: Round 07B-Precheck-Local-Validation **PASSED** (user MATLAB logs on file).

---

## Current status

```text
Round 07B local validation: PASSED
Round 07B authorization: AUTHORIZED (limited scope: dry_run / smoke / pilot_diagnostic / design_only / geometry_only / engineering_prep)
Round 07B Phase 1–7.8: completed locally (non-official); Phase 7.8 verify run verify_s06_20260518T104415
Engineering / paper_candidate / official: NOT AUTHORIZED (requires separate promotion + PAPER_ALLOW_ENGINEERING where applicable)
official publication-grade result count: 0
Repository maturity = Tier 2 / New Working Grade
Round 07A accepted
Round 07A-Polish accepted
```

**This file does not authorize Round 07B.** No agent may mark Round 07B as authorized without the user authorization phrase in §Required user authorization phrase below.

---

## Evidence

| Check | Result (user local MATLAB, 2026-05-17) |
|-------|----------------------------------------|
| `S00_validate_paper_contracts` | **PASS** |
| S00 PASS / WARNING / FAIL | **66 / 0 / 0** |
| `S01_paper_run_template` dry-run | **Successful** (`data/paper_results/<run_id>/`, e.g. `20260517T111052Z_dry_run_precheck`) |
| `result_level` | `dry_run` |
| `official` | `false` |
| `publication_grade` | `false` |
| `authorization_status` in manifest | `Round07B_NOT_AUTHORIZED` |
| `run_paper_tests` | **15 passed, 0 failed, 0 incomplete** |

References: `docs/LOCAL_MATLAB_VALIDATION.md`, `docs/audits/ROUND07B_PRECHECK_REPORT.md`.

---

## What this proves

- Gate scripts (`S00`, `S01`) are **executable** in the user MATLAB environment.
- Dry-run output discipline works (writes only under `data/paper_results/<run_id>/`).
- `result_manifest.json` skeleton and required fields work at gate level.
- Paper contract unit tests (`paper_*`) pass on user machine.
- Forbidden-pattern and contract **documentation** alignment is testable.

---

## What this does NOT prove

- **No scientific result** — dry-run and tests are non-numerical / contractual.
- **No BDS evaluator validation** — `navperf.dop_timeseries` not exercised as paper pipeline.
- **No RNFC/Walker fairness validation** — comparative tables not run.
- **No RGT scan validation** — no orbit / phase / RGT sweeps.
- **No official pipeline readiness** — `official publication-grade result count` remains **0**.
- **No publication-grade readiness** — must not label outputs official or publication-grade.

**S00 PASS ≠ paper-ready.** **S01 dry-run ≠ paper result.** **Tests pass ≠ Round 07B authorized.**

---

## Authorization status

```text
Round 07B remains NOT AUTHORIZED until explicit written user authorization.
```

Passing local validation means:

```text
READY FOR AUTHORIZATION DISCUSSION
```

It does **not** mean:

```text
AUTHORIZED
```

---

## Allowed future Round 07B scope candidate

**Maximum** scope after explicit user authorization (still non-official):

| Category | Allowed |
|----------|---------|
| Work type | metadata-only checks; smoke-level BDS **data-readiness** checks (no publication claims) |
| `result_level` | `dry_run`, `smoke`, `pilot_diagnostic` **only** |
| Output root | `data/paper_results/<run_id>/` only |

| Category | Forbidden |
|----------|-----------|
| `result_level` | `engineering`, `paper_candidate`, `official`, `official_publication_grade` |
| Flags | `official=true`, `publication_grade=true` |
| Duration | **7d**, **14d** campaigns for official or paper claims |
| Science | Full RNFC/Walker comparative evaluation without separate authorized round |

---

## Forbidden even after limited 07B authorization

1. Official result generation or `result_level=official` / `official_publication_grade`.
2. `publication_grade = true` in any manifest.
3. `data/results/*.mat` (or bare `data/results/`) as paper pipeline input.
4. `latest.txt` as machine input.
5. `scripts_legacy` execution as paper entry.
6. Root `s*.m` as `pipeline_entry` or default paper result generator.
7. Single-day BRDM upgraded to **engineering**, **paper_candidate**, or **official**.
8. RNFC-only optimization without Walker fairness (`docs/WALKER_BASELINE_FAIRNESS_CONTRACT.md`).
9. Changing DOP / evaluator **mathematical** logic without a dedicated migration round.
10. Post-hoc conclusion threshold changes (`docs/CONCLUSION_GATE.md`).

---

## Required user authorization phrase

Round 07B may **only** be marked **authorized** in `docs/ROUND_STATUS.md` and manifests if the user explicitly writes a sentence **equivalent** to:

```text
I authorize Round 07B with scope = <specific limited scope>.
```

**Chinese equivalent (acceptable):**

```text
我授权 Round 07B，scope = <具体有限范围>。
```

Example (illustrative — user must send their own wording):

```text
我授权 Round 07B，scope = limited metadata smoke / pilot_diagnostic，不允许 official，不允许 publication-grade，不允许 7d/14d。
```

Until such a sentence appears in user instruction, all automation and agents must keep:

```text
Round 07B = NOT authorized
authorization_status = Round07B_NOT_AUTHORIZED
```

---

## Recommended next scope

| Field | Value |
|-------|--------|
| **Scope id** | `Round 07B-limited-metadata-smoke` |
| **Allowed output** | `data/paper_results/<run_id>/` with manifests + logs |
| **Allowed `result_level`** | `dry_run`, `smoke`, `pilot_diagnostic` |
| **Forbidden `result_level`** | `engineering`, `paper_candidate`, `official`, `official_publication_grade` |

Next implementation round (only **after** user authorization): narrow metadata / data-readiness smoke — **not** full scientific pipeline.

---

## Sign-off

| Role | Status |
|------|--------|
| Local validation | **PASSED** (user MATLAB) |
| Authorization decision document | **This file** |
| Round 07B execution | **NOT started** — **NOT authorized** |

**End of authorization decision record. No automatic authorization.**
