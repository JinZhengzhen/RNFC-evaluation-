# KNOWN_ISSUES

Status: open at handoff time. Do not silently "fix" these in a handoff edit; they are the starting point for the next engineering task.

## ISSUE-01 Formal S09C ephemeris chain

- Severity: BLOCKING
- `scripts_paper/S09C_ccec_dop_executor.m` is the formal candidate but is not wired to `load_multiday_brdm` or `ephemeris_mode="multiday"`.
- Evidence: `docs/current_chain/FORMAL_S09C_CHAIN_AUDIT.md` (findings B1-B10).

## ISSUE-02 Historical DOY/time alignment

- Severity: BLOCKING for any new claim built on historical numbers
- The four authoritative V29 runs record BRDM DOY131 (2025-05-11) while the simulation epoch is 2025-05-05. The V32 package is sealed and unchanged; the alignment question is documented, not resolved.
- Evidence: `docs/current_chain/CANONICAL_MATLAB_CHAIN.md` section 4; `docs/audit/20260817_current_repo_truth/CURRENT_REPO_TRUTH.md`.

## ISSUE-03 last_run/latest implicit routing

- Severity: HIGH
- `S09C` writes `data/paper_results/last_run.txt`; at least 8 derived `scripts_paper` scripts read it or auto-pick the newest run directory.
- A rerun can silently change the input of downstream analysis. Explicit run IDs / env overrides exist but are not mandatory.

## ISSUE-04 Health filtering

- Severity: HIGH
- The documented `BDS_FILTER_CONTRACT.md` chain includes `filter_healthy_almanac`, but S09C does not call it. The safe report-only chain does.
- Also, `filter_bds3_prn` keeps 29 PRNs while an S09C comment expects 44-46; the count must be reconciled.

## ISSUE-05 SP3 not formally integrated

- Severity: HIGH
- 14 SP3 assets exist in the source data area, and a truth fixture exists in `tests/fixtures/bds_broadcast_truth_sp3.csv`, but SP3 is not wired into the formal evaluation chain.

## ISSUE-06 WLS/HPE/VPE absent

- Severity: MEDIUM/HIGH for publication claims
- Current capability is geometry/DOP evaluation only. There is no weighted least-squares position solver and no HPE/VPE error output.

## ISSUE-07 Walker comparison baseline too weak

- Severity: HIGH
- Current candidate: `WLC_Ns24_P2_S12_F1_RGT13_1` (Ns=24, P=2, S=12, F=1).
- Interpretation: a valid low-cost constrained Walker instance, but **NOT sufficient** as a representative optimized Walker baseline.
- Required next comparison:
  - Same-Ns optimized Walker.
  - Multi-plane P/S/F search.
  - Walker-Free / strong upper-bound if appropriate.
- Never present this single low-cost instance as "the Walker baseline".

## ISSUE-08 Possible duplicate/mirror path hazards

- Severity: MEDIUM
- The source repo contains `_AI_REVIEW_EXPORT/REVIEW_REPO` (excluded from this handoff) with 260 basenames shared with core code. If that mirror is ever added to the MATLAB path, every shared function can shadow the core implementation.
- This handoff keeps only the reviewed core tree. The only intentional duplicate basename is `run_paper_tests.m` (one delegating entry in `scripts_paper/`, one runner in `tests/`).
- Rule: never `addpath(genpath(<repo>))`; use `restoredefaultpath` plus the allowlist in `docs/current_chain/SAFE_PATH_ALLOWLIST.md`.
