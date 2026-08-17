# CURRENT_RISK_REGISTER

**Last updated**: 2026-05-19 (V29 repo-alignment pass)  
**Scope**: Inventory only; **no** core logic changes this round.

---

## Repository facts

```text
Round 07A accepted
Round 07A-Polish accepted
Round 07B AUTHORIZED (limited scope); Phase 1–7.8 completed locally (non-official)
official publication-grade result count = 0
scripts_paper: design/geometry/pilot paths active; engineering requires PAPER_ALLOW_ENGINEERING=1
```

---

## Forbidden-pattern scan (Postcheck)

Scan method: ripgrep across repo; `scripts_paper/*.m` treated as paper-entry; root `s*.m` / `+io` as legacy engineering path.  
Grades: **PASS** = no actionable violation in scope; **WARNING** = known debt, isolated from paper path or documented; **FAIL** = paper path or official artifact violation.

| Pattern | Grade | Evidence / notes |
|---------|-------|------------------|
| **`latest.txt` as machine input** | **WARNING** | **Paper path PASS**: `scripts_paper/` only contains `latest.txt` in `S00` scanner literals + README discipline. **Legacy WARNING**: executable `fileread` fallback in ≥7 root scripts (`s08`, `s09`, `s10`, `s11`, `s12`, `s03c_bds3_walker_phase_lock_scan`, `s03b_bds3_augmentation_eval`, …) and path use in `s03a`, `s03b`, `s03c_*`, `s03d`; `+io/create_experiment.m` writes `latest.txt`. See `docs/audits/PIPELINE_INTERFACE_AUDIT.md` §4. |
| **`data/results` read by scripts_paper / paper scripts** | **PASS** | No `load`/`readtable`/`dir` on `data/results` in `scripts_paper/*.m` except `S00` forbidden-pattern literals. |
| **`scripts_legacy` invoked** | **PASS** | No `run('scripts_legacy` / `addpath(genpath('scripts_legacy` in executable `.m` outside `S00` detection strings. Legacy scripts isolated under `scripts_legacy/`. |
| **`mode="official"` mistaken for result_level** | **WARNING** | Literals in `s03b0_bds3_baseline_validation.m`, `s03d_global_metric_maps.m` (`'mode', "official"`). Docs warn; **no** `result_manifest` uses this as `result_level`. |
| **`result_level=official` / `official_publication_grade` in real runs** | **PASS** | **Zero** `result_manifest.json` files in workspace. `S01` draft uses `template_only` + `official_publication_grade=false` only when env flag set. |
| **`publication_grade=true` in non-official outputs** | **PASS** | No `publication_grade=true` in `.m` or committed manifests; schema/docs only. |
| **Summary/report without manifest** | **WARNING** | Expected for Tier-2 root drivers: `data/results/experiments/` trees may contain CSV/PDF without `result_manifest.json`. Not paper-grade. No `data/paper_results/<run_id>/` official tree exists. |
| **RNFC / Walker evaluator mismatch** | **WARNING** | BDS comparative scripts use `navperf.dop_timeseries` (e.g. `s03c_bds3_walker_phase_lock_scan.m`). **Gaps**: `s12` visibility-only, asymmetric Walker handling; `scripts_legacy` synthetic GNSS chain must not support BDS official claims (`docs/EVALUATOR_CONTRACT.md` §4). Paper pipeline does not run comparisons yet. |
| **`clock_model` not recorded** | **WARNING** | Policy frozen in `CLOCK_MODEL_DECISION.md`; no production `result_manifest.json` to verify. Legacy `io.create_experiment` manifests may omit `clock_model_id`. |

**Postcheck conclusion**: **No FAIL** on `scripts_paper/` executable paper-entry path. Legacy **WARNING** items remain outside authorized paper workflow until future migration rounds.

---

## Top risks (prioritized, honest)

| ID | Severity | Risk | Mitigation / owner |
|----|----------|------|---------------------|
| R-01 | High (legacy) | Root scripts still **`fileread(latest.txt)`** when env vars unset — breaks reproducibility if mistaken for paper input. | Keep paper work in `scripts_paper/` + explicit `PAPER_RUN_ID`; future round to remove fallbacks per `PIPELINE_INTERFACE_AUDIT.md`. |
| R-02 | Medium | **`mode="official"`** in experiment metadata (`s03b0`, `s03d`) — naming confusion with `result_level`. | Treat as legacy label only (`README.md`, `CODE_STATUS.md`). |
| R-03 | Medium | **`evaluator_version` / `bds_filter_version` not in code** — manifests cannot yet assert frozen revisions. | Round 02+ backlog; do not claim official until implemented. |
| R-04 | Medium | **Single-day almanac** — cannot support 7d/14d official claims without more assets (`DATA_ASSET_MANIFEST.md`). | Do not run 7d/14d for official; register assets first. |
| R-05 | Medium | **S12 smoke scaffold** — not fair RNFC vs Walker optimizer; must not drive paper conclusions. | `CODE_STATUS.md`; exclude from paper path. |
| R-06 | Low | **`ARCHITECTURE.md` tree drift** vs `data/results/experiments` layout. | Doc-only fix when authorized. |
| R-07 | Low | **False sense of readiness** — `S00` pass could be misread as “paper-ready”. | `scripts_paper/README.md`, `docs/ROUND_STATUS.md`. |

---

## What was not changed this round

- `+navperf/`, DOP, clock model implementation
- `data/results/` contents
- `scripts_legacy/` code
- `scripts_paper` scientific execution logic (S01 remains NO-OP default)

---

## Review cadence

Re-run forbidden-pattern scan:

- Before Round **07B** authorization.
- After any edit to `scripts_paper/*.m`.
- Before any attempt to write `result_level=paper_candidate` or `official_publication_grade`.
