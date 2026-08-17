# DUPLICATE_AND_PATH_RISK_REPORT - 2026-08-17

## A. MATLAB path / duplicate-function risk

- Core duplicate basenames: run_paper_tests.m exists in both scripts_paper/ and tests/ (2 copies).
- Review mirror: _AI_REVIEW_EXPORT/REVIEW_REPO contains 261 .m files and 260 basenames are shared with the core repo. If REVIEW_REPO is added to MATLAB path, every shared function becomes a duplicate implementation.
- No other same-name core MATLAB function pairs were found among 285 core .m files.
- No nested .git repositories were found.

## B. Entry competition

- Root: 21 s*.m scripts look like entries.
- scripts_legacy: 3 s*.m remain runnable.
- scripts_paper: 40 S*.m are the candidate paper entry.
- tools: 10+ run_* / acceptance_step* .m wrappers look like entries.
- Policy resolution: scripts_paper/README.md says scripts_paper is the only candidate paper entry; root s*.m are Tier-2; scripts_legacy is isolated. This policy exists but does not prevent accidental MATLAB calls.

## C. Data implicit selection

| Evidence | Location | Risk |
|---|---|---|
| local_find_bds_file picks max(datenum) from data/gnss_almanac/BRDM*.rnx | s09_environmental_performance_eval.m (~line 244); scripts_paper/S09C_ccec_dop_executor.m local_find_bds_file (~line 715) | Latest file changes silently; V29 used DOY 131, current max is DOY 138 |
| local_find_s09a2_dir picks max(datenum) among *s09a2* / *geometry_prescreen* | scripts_paper/S09C_ccec_dop_executor.m (~line 599) | Multiple S09A2 dirs exist; ambiguous input |
| S09C writes data/paper_results/last_run.txt | scripts_paper/S09C_ccec_dop_executor.m (~line 532) | Moving pointer as machine input |
| S09C_peak_window, S09C_phase_robustness, S09C_urban_blockage, S09D_p2_leo_vis, S09D_spatial_d3, S09D_temporal_stability_d1 read last_run.txt | scripts_paper/*.m (lines 37-45, 127-179, 28-45) | Result reuse depends on current pointer content |
| S09C_rnfc_param_analysis, S09C_spatial_analysis auto-pick newest v29_s09c_ccec_*/campaign_summary.json | scripts_paper/S09C_rnfc_param_analysis.m, S09C_spatial_analysis.m | Implicit latest run selection |
| tools/acceptance_step06_readiness.m, tools/run_s06_dop_smoke_and_verify.m, tools/acceptance_step02_s08a.m use max(datenum) | tools/*.m | Tooling-level implicit selection |
| root s09 local_resolve_experiment_root falls back to data/results/latest.txt when S09_EXPERIMENT_ID unset | s09_environmental_performance_eval.m (~line 252) | file currently absent, but fallback exists |

## D. Result reuse risk

- Multiple scripts_paper/S09D_* read historical run CSVs (e.g. v29_s09c_ccec_20260523T060759Z) and do not recompute core metrics from raw simulation.
- tools/extract_c3a_f1_stats.m, tools/v20_sec4p1_correction.m, tools/v20_walker_trace.m read historical V29 run CSVs/MATs.
- tools/build_paper_package.m assembles paper package from historical runs and is permanently forbidden to run.
- last_run.txt currently points to 123817Z; derived scripts may silently switch if pointer changes.

## E. Interface mismatch / call-chain gaps

| Finding | Evidence | Status |
|---|---|---|
| load_multiday_brdm not called by S09C or root s09 | rg across core .m; only tests call it | CONTRADICTED vs TASK-V33 objective |
| select_ephemeris_by_toe not used by S09C; S09C uses select_unique_almanac_records | scripts_paper/S09C_ccec_dop_executor.m lines 249-290 | CONTRADICTED vs TASK-V33 objective |
| gnss_visibility supports multiday mode, but S09C passes opts without ephemeris_mode | scripts_paper/S09C_ccec_dop_executor.m ~line 290 | NOT_WIRED |
| local_load_bds3 duplicated across many root s*.m with slight variants | docs/audits/PIPELINE_INTERFACE_AUDIT.md section 8 | INFERRED drift risk |
| evaluator_version and bds_filter_version tokens not emitted | docs/EVALUATOR_CONTRACT.md section 4 | UNKNOWN/absent |
| S09C suppresses compute_peak_window_metrics peak_events format warnings | scripts_paper/S09C_ccec_dop_executor.m ~line 232 | INTERFACE HAZARD, historically mitigated |
| External AI sync points to old repo absolute path | ops/external_sync/EXTERNAL_AI_SYNC_CURRENT.md | STALE |

## F. Recommended minimum actions before any run

1. Fix explicit BRDM/DOY/data_asset selection; do not rely on max(datenum) or last_run.txt.
2. Decide single-file vs multiday chain and TOE selection contract before S09C execution.
3. Remove REVIEW_REPO from any MATLAB path to prevent duplicate-function shadowing.
4. Re-run R0-style tests before claiming any MATLAB capability.
5. Do not run tools/build_paper_package.m or any formal CCEC simulation without authorisation.
