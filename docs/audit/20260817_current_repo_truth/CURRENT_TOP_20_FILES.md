# CURRENT_TOP_20_FILES - 2026-08-17

Ranking is by current authority and risk, not file size.

| # | File | Why it matters | Status |
|---|---|---|---|
| 1 | AGENTS.md | Repository-wide collaboration and safety policy | LIVE_CONFIRMED, untracked in git |
| 2 | ops/PROJECT_STATE.md | Current stage/gate/task/authorisation authority | LIVE_CONFIRMED; current_task=null |
| 3 | data/paper_results/paper_package/paper_numbers_final.json | Sealed numeric baseline (commit_hash=59c76b6) | LIVE_CONFIRMED; SHA256 unchanged |
| 4 | paper/WRITING_SOURCE_OF_TRUTH.md | Writing whitelist/blacklist and 4.13/6.71 rule | LIVE_CONFIRMED; SHA256 unchanged |
| 5 | paper/DATA_BOUNDARY_REVIEW.md | Data boundary for manuscript | LIVE_CONFIRMED; SHA256 unchanged |
| 6 | data/paper_results/paper_package/RUN_REGISTRY.md | Four authoritative run roles | LIVE_CONFIRMED; SHA256 unchanged |
| 7 | ops/PROJECT_PROGRESS_LEDGER.md | Append-only event ledger | LIVE_CONFIRMED; byte-prefix VERIFIED |
| 8 | ops/RISK_REGISTER.md | Four OPEN V33 EPH risks | LIVE_CONFIRMED |
| 9 | docs/项目导航.md | Chinese navigation index | EXISTS but stale: says RISK_REGISTER missing |
| 10 | scripts_paper/S09C_ccec_dop_executor.m | Formal CCEC evaluator candidate; still single-file BRDM | LIVE_CONFIRMED; high run risk |
| 11 | s09_environmental_performance_eval.m | Root Tier-2 environmental evaluator; latest-file fallback | LIVE_CONFIRMED; high run risk |
| 12 | +navperf/load_multiday_brdm.m | Multi-day BRDM capability; not wired into S09C | LIVE_CONFIRMED; RISK-R0-EPH-003 OPEN |
| 13 | +navperf/select_ephemeris_by_toe.m | Per-epoch TOE capability; not wired into S09C | LIVE_CONFIRMED; RISK-R0-EPH-004 OPEN |
| 14 | +navperf/load_gnss_almanac.m | Single-file RINEX/YUMA loader used everywhere | LIVE_CONFIRMED |
| 15 | +navperf/gnss_visibility.m | Supports single and multiday modes | LIVE_CONFIRMED |
| 16 | +navperf/dop_timeseries.m | Primary hybrid DOP evaluator | LIVE_CONFIRMED |
| 17 | +orbit/propagate_J2_mean.m | Orbit propagation core | LIVE_CONFIRMED |
| 18 | +rnfc/enumerate_all.m | RNFC design enumeration core | LIVE_CONFIRMED |
| 19 | scripts_paper/S00_validate_paper_contracts.m | Paper contract gate | LIVE_CONFIRMED; PASS != paper-ready |
| 20 | docs/RESULT_LEVELS.md + CODE_STATUS.md | Result maturity policy | LIVE_CONFIRMED but partly stale vs current data |
