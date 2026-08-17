# S00 Forbidden Patterns

Purpose
-------
Document the literal forbidden patterns scanned by `scripts_paper/S00_validate_paper_contracts.m` and explain why they are disallowed in paper-entry scripts.

Forbidden patterns and rationale
--------------------------------
1. `latest.txt` — legacy convenience file. Using it as machine input breaks reproducibility and is forbidden for paper runs.
2. `data/results/latest` / `data\\results\\latest` — legacy run resolution; paper runs must use explicit `run_id` under `data/paper_results/`.
3. Bare `data/results/*.mat` — legacy binary artifacts are audit-only and must not be read as publication evidence.
4. `scripts_legacy` run/addpath/genpath patterns — importing or running legacy drivers bypasses paper gating and is forbidden.
5. `load(...)` reading legacy `.mat` or `data/results` — direct payload reads are forbidden.
6. `readtable(...)` on `data/results` — legacy tabular reads are forbidden as publication inputs.
7. `dir(...)` scanning `data/results/*.mat` — wildcard ingestion of legacy mats is forbidden.
8. Direct references to core algorithm namespaces: `navperf.`, `coverage.`, `orbit.`, `rnfc.`, `validate.` — paper gate must not implicitly execute algorithm internals.
9. Direct references to pipeline entry scripts: `s03`, `s08`, `s09`, `s10`, `s11`, `s12` — paper entry must not directly invoke pipeline stage scripts.

Special rules
-------------
- `S00` itself may contain forbidden-pattern literals (for detection), but `S00` must skip scanning itself to avoid self-triggered false positives.
- Matches in documentation, tests, or scanner literal strings are considered potential false positives and handled via the exception policy.

Scope
-----
This document explains only the textual forbidden-pattern gate; it does not define numerical gates or evaluator correctness checks.

Scope disclaimer
----------------
- `S00` is a non-numerical contract gate.
- `S00` does not validate evaluator correctness.
- `S00` does not validate BDS filter correctness.
- `S00` does not generate paper results.
- `S00` pass is not `paper_candidate`.
- `S00` pass is not `official_publication_grade`.
- `S00` pass does not change official publication-grade result count.
