Round 07A — scripts_paper gate documentation and exception policy
Date: 2026-05-10

Round identity
--------------
Round 07A: scripts_paper gate documentation and exception policy

Current status
--------------
Round 00–06 accepted.
Repository maturity = Tier 2 / New Working Grade.
official publication-grade result count = 0.

Added / modified files (Round 07A)
---------------------------------
- Modified: `scripts_paper/README.md` (S00 interpretation + links to policies)
- Modified: `scripts_paper/S00_validate_paper_contracts.m` (failure message formatting only)
- Added: `docs/policies/SCRIPTS_PAPER_GATE_POLICY.md`
- Added: `docs/policies/S00_FORBIDDEN_PATTERNS.md`
- Added: `docs/policies/GATE_EXCEPTION_POLICY.md`
- Added: `docs/audits/ROUND07A_GATE_POLICY_REPORT.md`

Forbidden-pattern policy summary
--------------------------------
`S00` enforces textual forbidden-pattern checks covering `latest.txt`, legacy `data/results` resolution, direct legacy `.mat` reads, scripts_legacy imports, core algorithm namespace references, and pipeline entry references. These patterns are forbidden because they risk using legacy artifacts or bypassing paper gating.

Exception / whitelist policy summary
-----------------------------------
False positives (documentation, examples, or scanner literals) can be considered for explicit, recorded exceptions following `GATE_EXCEPTION_POLICY.md`. Exceptions never allow executable reading of legacy payloads or using `latest.txt` as machine input.

scripts_paper README update summary
----------------------------------
`scripts_paper/README.md` was updated to add S00 gate interpretation, clarify that `S00` is non-numerical, and link the new policy documents.

README path clarification
------------------------
- Round 07A modified `scripts_paper/README.md` (this round's policy and interpretation text). 
- Round 07A did NOT introduce the root `README.md` modification. The root `README.md` remains modified in the working tree due to prior local work or previous rounds and is not attributed to Round 07A.

S00 change summary
------------------
`S00` was modified only to standardize failure message formatting to a structured tag pattern (e.g. `[S00][FORBIDDEN_PATTERN] file=<file> pattern=<pattern_name> reason=<reason>`). No numerical behavior was added. No core package calls were introduced. No `.mat` payloads are read. No results are generated.

Boundary checklist (yes/no)
---------------------------
Modified +navperf/: no
Modified +coverage/: no
Modified +orbit/: no
Modified +rnfc/: no
Modified +validate/: no
Modified evaluator implementation: no
Modified BDS filter implementation: no
Ran MATLAB numerical pipeline: no
Ran s03/s08/s09/s10/s11/s12: no
Read .mat payload: no
Generated .mat/csv/figure/result: no
Generated real result_manifest.json: no
Generated real figure_manifest.json: no
Used latest.txt as machine input: no
Copied data/results into data/paper_results: no
Repaired S12: no
Performed RNFC / Walker fairness modification: no
Added evaluator_version code constant: no
Added bds_filter_version code constant: no
Performed git push / PR / commit / tag / release: no
official publication-grade result count: 0

Next recommendation
-------------------
If Round 07A review finds issues, proceed to Round 07A-Fix: gate policy cleanup only.
If Round 07A is cleanly accepted, Round 07B may be considered only with separate explicit authorization and must remain read-only metadata exposure only.

End of Round 07A report.
