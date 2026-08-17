# CURRENT_REPO_TRUTH - 2026-08-17

Auditor: Current Repository Truth Auditor (Codex, static-only)
Repo root: <PROJECT_ROOT>
Date: 2026-08-17 Asia/Shanghai
Method: read-only static audit. MATLAB was NOT executed. No repo file was modified.

## 1. Governance bootstrap status (recited from live files)

- current_stage: PRE-V33 ready for dispatch
- current_gate: PRE-V33-AUTOMATION-GATE GREEN-CLOSED
- current_task: null
- writer / reviewer: N/A (no current task)
- authorisation: engineering_write_authorized=false, preflight_authorized=false, long_run_authorized=false
- next_task_candidate: TASK-V33-EPH-WIRING-001 (QUEUED, NOT_GRANTED; does NOT authorise execution)
- next_permitted_action: read-only V33 ephemeris call-chain / TOE contract audit; production direct-agent gate; otherwise FILE_HANDOFF
- stop conditions: any V32 sealed-asset modification, any unauthorised engineering write, any long CCEC run, any direct production agent dispatch

Memory/sync checks:
- update_project_memory.py status: REPORTING (files exist, inbox_items=0)
- EXTERNAL_AI_SYNC_CURRENT: status CURRENT, generated 2026-07-15 by E2E-TEST, references old absolute path <LEGACY_PROJECT_ROOT> -> HISTORICAL_ONLY / stale pointer
- Ledger byte-prefix verify: VERIFIED (ops/PROJECT_PROGRESS_LEDGER.md, 51079 bytes)
- Chronicle: docs/project_history/PROJECT_CHRONICLE_V33.md exists; contains governance/test-fixture entries, no V33 science events
- Contribution ledger: no USER-CONFIRMED entries; all entries AI-DRAFTED-PENDING-USER-CONFIRMATION or test fixtures
- External AI inbox: 0 items
- ops/RISK_REGISTER.md: exists; 4 OPEN risks (RISK-R0-EPH-001..004)

## 2. Repository safety snapshot

- branch: audit/v29-alignment-pass
- HEAD: 459913b3e591cf64c11fd6fe01399f7a6f94df98 (live `git merge-base --is-ancestor 459913b HEAD` exit 0)
- worktree: DIRTY
- tracked files: 371
- untracked files: 7144
- modified tracked files: 4 (.gitignore, ARCHITECTURE.md, README.md, data/gnss_almanac/BRDM00DLR_S_20251250000_01D_MN.rnx CRLF)
- deleted tracked files: 1 (Design Concept.md)
- staged files: 0
- ignored files: 49
- MATLAB .m files total: 546
- core MATLAB .m (excluding data, mirror, ops/runs, .git): 285
- review mirror .m: 261 (260 basenames shared with core)
- worktree files excluding .git: 7563
- worktree size excluding .git: 502.58 MB
- .git size: 112.09 MB
- nested git repositories: none found (only root .git)
- review/export mirrors: _AI_REVIEW_EXPORT/REVIEW_REPO (387 files, 13.99 MB) and _AI_REVIEW_EXPORT root (442 files, 23.85 MB); Users/lyx/Desktop/... contains a 1-file vestige only, not a full mirror

## 3. What actually exists in the latest repository

- 13 MATLAB packages (+orbit, +rnfc, +coverage, +navperf, +tempwin, +focus, +commute, +cost, +opt, +io, +validate, +viz, +constellation): 97 package .m files
- 21 root-level entry/diagnostic scripts (s00..s12, setup_paths, run_all_tests)
- 40 scripts_paper S-series scripts (S00 contract gate, S01 dry-run, S02..S09D numerical/engineering chain)
- 3 isolated scripts_legacy files
- 105 test .m files
- 20 tools .m files plus 8 governance Python tools
- 5 config YAML files
- data: 14 BRDM .rnx (DOY 125-138), 14 BRDM .gz, 14 SP3 .gz, 2 YUMA files, 2 region GeoJSON, 5 legacy .mat
- data/paper_results: 1206 run directories, 6412 files, 313.65 MB, including paper_package and v20_correction
- sealed paper package: paper_numbers_final.json, tables_latex table3..table7, RUN_REGISTRY, evidence_chain, audit_report, submission_checklist
- four authoritative V29 runs: 060759Z, 093412Z, 121715Z, 123817Z all present with result_manifest.json and campaign_summary.json
- last_run.txt exists at data/paper_results/last_run.txt with content v29_s09c_ccec_20260523T123817Z

## 4. Key live conclusions with tags

- LIVE_CONFIRMED: HEAD inherits 459913b; 17/17 sealed V32 asset SHA256 match the R0 baseline (2026-07-14)
- LIVE_CONFIRMED: four authoritative V29 runs and paper_package are present
- LIVE_CONFIRMED: scripts_paper/S09C_ccec_dop_executor.m is the current formal CCEC evaluator candidate and still uses single-file BRDM loading
- LIVE_CONFIRMED: +navperf/load_multiday_brdm.m exists and is tested, but is NOT called by S09C or root s09
- LIVE_CONFIRMED: +navperf/select_ephemeris_by_toe.m exists and is used inside navperf.gnss_visibility_multiday, but NOT by S09C or root s09
- LIVE_CONFIRMED: S09C writes data/paper_results/last_run.txt; at least 8 scripts_paper scripts read it
- LIVE_CONFIRMED: local_find_bds_file in both s09 and S09C selects BRDM by max(datenum), not explicit DOY
- HISTORICAL_ONLY: all MATLAB pass claims in docs (R0 38/38 etc.) were not re-run this session
- INFERRED: the 30-item capability matrix requested "same as Agent A" is not present in the repository; it was reconstructed from real source files below
- CONTRADICTED: README/CODE_STATUS/RESULT_LEVELS say official publication-grade result count = 0, while paper_numbers_final.json says abstract_ready=true; the sealed package is a frozen V32 evidence layer, not a new official-grade run
- CONTRADICTED: scripts_paper policy forbids latest.txt as machine input, but S09C writes and multiple S09C/S09D scripts read last_run.txt
- CONTRADICTED: RESULT_LEVELS says data/gnss_almanac is a 2-day pilot asset, but 14 contiguous BRDM days exist on disk
- CONTRADICTED: docs/项目导航.md says ops/RISK_REGISTER.md is missing; it exists now

## 5. Biggest uncertainties

1. MATLAB runtime behaviour is UNKNOWN this session; no numerical run was authorised or performed.
2. S09C reproducibility depends on implicit BRDM selection; currently max(datenum) would pick DOY 138, while V29 authoritative runs used DOY 131 (per R0 evidence).
3. Derived S09C/S09D scripts reading last_run.txt can silently change their input run when that pointer changes.
4. The exact 30-item Agent A matrix is NOT_FOUND; matrix below is a reconstructed static capability inventory, not an Agent A exact copy.
5. Whether old MATLAB version differences (R2022b vs original V29 environment) change reproduced numbers is UNKNOWN.
