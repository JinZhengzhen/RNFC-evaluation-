# NEXT_ROUND_AUTHORIZATION_GATE

**Last updated**: 2026-05-19 (V29 alignment)

---

## Current authorization

```text
Round 07A accepted
Round 07A-Polish accepted
Round07B_AUTHORIZED
scope: limited-smoke-and-pilot-diagnostic
authorized_at: 2026-05-17
official publication-grade result count = 0
scripts_paper supports dry_run / smoke / pilot_diagnostic / design_only / geometry_only / engineering_prep (engineering only with PAPER_ALLOW_ENGINEERING=1)
```

**Round 07B is authorized only for the limited scope above.** Promotion to engineering / paper_candidate / official requires a **separate** user authorization round.

### Local validation vs authorization

```text
Round 07B local validation = PASSED (user MATLAB; see docs/ROUND_07B_AUTHORIZATION_DECISION.md)
Round 07B cannot start automatically after tests pass.
Explicit written user authorization is required before any Round 07B implementation.
```

Passing S00 / S01 / `run_paper_tests` means **READY FOR AUTHORIZATION DISCUSSION** — not **AUTHORIZED**.

### Precheck gates (before authorization)

| Gate | Requirement |
|------|-------------|
| **S00** | Must **PASS** (zero FAIL) before Round 07B authorization |
| **S01 dry-run** | At least one valid `data/paper_results/<run_id>/result_manifest.json` from S01 |
| **Official count** | Must remain **0** |
| **publication_grade** | No manifest with `publication_grade=true` |
| **User sign-off** | User must **explicitly** authorize Round 07B in writing |

---

## Forbidden until Round 07B is explicitly authorized

The following are **prohibited** until the user clearly authorizes **Round 07B** (and any sub-scope they name):

1. **Starting Round 07B** (any implementation, experiment, or “paper run” beyond documented skeleton).
2. **Large-scale scans** — new RGT / RAAN / M offset sweeps intended for publication narratives.
3. **Long windows** — running **7d** or **14d** evaluation campaigns for official claims.
4. **Marking any result as official** — `result_level=official_publication_grade`, `publication_grade=true`, or treating outputs as publication-grade.
5. **Using `data/results/*.mat` as paper pipeline input** — including bare paths and experiment-tree copies without audited promotion.
6. **Using `latest.txt` as machine input** — implicit experiment resolution in paper workflow.
7. **Executing `scripts_legacy/`** as paper entry — `run()`, `addpath(genpath('scripts_legacy'...))`, or default import from `scripts_paper/`.
8. **Treating root `s*.m` outputs as paper results** — without `scripts_paper/` + `data/paper_results/<run_id>/` + manifests + gates.
9. **Modifying core evaluator / DOP / clock_model** — unless a future round explicitly authorizes migration with contract updates.
10. **Unfair optimization** — tuning RNFC only without equivalent Walker discipline (`docs/EVALUATOR_CONTRACT.md`).

See also: `docs/policies/S00_FORBIDDEN_PATTERNS.md`, `RESULT_LEVELS.md`.

---

## Conditions required before Round 07B may start

**All** must be true:

| # | Condition |
|---|-----------|
| 1 | **User explicitly authorizes Round 07B** (scope written in prompt or issue). |
| 2 | **Round 07A-Postcheck** complete with **no serious** forbidden-pattern in **`scripts_paper/`** executable paths (see `docs/CURRENT_RISK_REGISTER.md`). |
| 3 | **`official publication-grade result count` remains 0** at authorization time. |
| 4 | **`data/results/` and `latest.txt` are not wired** into `scripts_paper/` as machine inputs. |
| 5 | **`scripts_paper/` has not forged results** — no fake official manifests or mislabeled `result_level`. |
| 6 | **Walker fairness rules** documented in `docs/EVALUATOR_CONTRACT.md` are not weakened for convenience. |
| 7 | **`clock_model` policy** in `CLOCK_MODEL_DECISION.md` not temporarily bypassed for one arm only. |
| 8 | **Any new outputs** during 07B remain **non–publication-grade** unless a separate, explicit promotion round is authorized. |

---

## Expected Round 07B character (when authorized)

When the user authorizes 07B, scope is expected to remain **narrow** (per Round 07A audit “read-only metadata exposure only” unless the user widens it). Postcheck **does not** pre-approve wider scientific work.

---

## Round 07A-Postcheck itself — forbidden

This consolidation round must **not**:

- Run large experiments, 7d/14d, or new optimization.
- Modify `+navperf`, DOP, clock model, or legacy numerical scripts for behavior change.
- Delete or bulk-move code.
- Generate official results or promote legacy outputs.

---

## Sign-off pointers

| Document | Role |
|----------|------|
| `docs/ROUND_STATUS.md` | Live maturity snapshot |
| `docs/ROUND_07B_AUTHORIZATION_DECISION.md` | Authorization decision (does not grant 07B) |
| `docs/ROUND_07A_ACCEPTANCE_RECORD.md` | 07A / 07A-Polish acceptance |
| `docs/CURRENT_RISK_REGISTER.md` | Open risks + scan grades |
| `docs/LOCAL_MATLAB_VALIDATION.md` | S00 / S01 / test runbook |
| `docs/audits/ROUND07A_GATE_POLICY_REPORT.md` | 07A audit trail |
