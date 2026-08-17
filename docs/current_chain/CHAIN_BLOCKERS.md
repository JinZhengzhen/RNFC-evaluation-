# CHAIN_BLOCKERS

Static blockers identified by the 2026-08-17 read-only canonical chain audit.

## Gate values

| Gate | Value |
|---|---|
| CHAIN_RESOLVED | YES |
| SAFE_SHORT_DEMO_STATICALLY_DEFINED | YES |
| MATLAB_PREFLIGHT_RECOMMENDED | YES |
| FORMAL_S09C_READY | NO |

## Blockers

| ID | Severity | Blocker | Evidence |
|---|---|---|---|
| BLK-01 | BLOCKING | S09C BRDM selection defaults to `max(datenum)`; current default DOY 138 = 2025-05-18 while t0 is 2025-05-05 | S09C lines 715-727; BRDM file inventory |
| BLK-02 | BLOCKING | S09C uses one record per PRN for entire cycle with no TOE age limit | S09C lines 243-290; select_unique_almanac_records |
| BLK-03 | BLOCKING | Four authoritative V29 manifests record DOY 131 = 2025-05-11, six days after t0, plus stale absolute path | run manifests 060759Z/093412Z/121715Z/123817Z |
| BLK-04 | BLOCKING | `load_multiday_brdm` exists but is not wired into S09C | rg evidence; RISK-R0-EPH-003 OPEN |
| BLK-05 | BLOCKING | `select_ephemeris_by_toe` exists but is not wired into S09C | rg evidence; RISK-R0-EPH-004 OPEN |
| BLK-06 | HIGH | S09C omits `filter_healthy_almanac` | S09C lines 932-975; BDS_FILTER_CONTRACT |
| BLK-07 | HIGH | `filter_bds3_prn` keeps 29 PRNs while S09C comment expects 44-46 | static PRN parse; S09C line 274 |
| BLK-08 | HIGH | S09C writes `last_run.txt`; at least 8 derived scripts read it | S09C lines 530-541; rg across scripts_paper |
| BLK-09 | HIGH | S09C writes `result_manifest.json` manually without required manifest fields | S09C lines 485-518; write_result_manifest required fields |
| BLK-10 | HIGH | Candidate/run inputs default to latest S09A2 / phase9c0 / first balanced rows | S09C lines 589-640, 157-189 |
| BLK-11 | MEDIUM | `compute_peak_window_metrics` suppresses peak_events format warnings; interface mismatch hidden | S09C lines 232-236; commute.peak_events returns table |
| BLK-12 | MEDIUM | Review mirror has 87 identical package basenames; accidental path shadowing possible | mirror inventory |

## What is not blocked

- Core evaluator functions exist and are coherent.
- RNFC and Walker arms share the same BDS state in S09C.
- Explicit env overrides allow fixed BRDM, fixed candidate IDs, fixed S09A2 and phase9c0 directories without editing S09C.
- A report-only demo chain can be statically defined using `load_multiday_brdm`, `select_ephemeris_by_toe` through `gnss_visibility` multiday mode, and direct core calls.

## Required human confirmation before MATLAB preflight

1. TOE selection contract: direction, max age, future-TOE treatment, boundary, missing record behavior.
2. Exact BRDM file set and SHA256.
3. Exact candidate list and phase9c0 pool.
4. Grid/time/mask.
5. Output location in REPORT_WORKSPACE.
6. MATLAB execution authorisation and result_level ceiling.

## Stop conditions

- Do not modify any repo file.
- Do not run S09C or formal CCEC simulation without authorisation.
- Do not run `run_all_tests`, smoke campaign, or MATLAB `which -all`.
- Do not modify MATLAB path in this session.
- Do not touch V32 sealed assets, paper package, or authoritative run outputs.
- Do not treat this static contract as CAN_RUN_MINIMAL_DEMO.
