# REPOSITORY_MAP

This handoff intentionally keeps MATLAB packages at the repository root, exactly as in the source repository, so `setup_paths.m` and `scripts_paper` path assumptions remain valid. The suggested `matlab/core`, `matlab/scripts_paper`, `matlab/tests`, `matlab/utils` template is therefore mapped to root-level equivalents.

## Top-level layout

| Path | Content | Classification |
|---|---|---|
| `+commute`, `+constellation`, `+cost`, `+coverage`, `+focus`, `+io`, `+navperf`, `+opt`, `+orbit`, `+rnfc`, `+tempwin`, `+validate`, `+viz` | Core MATLAB packages (97 package files in source; all preserved here) | CURRENT SUPPORTED CORE |
| `scripts_paper/` | Paper-candidate MATLAB entries + `paper_utils/` | See classification below |
| `tests/` | 105 test `.m` files + fixtures | CURRENT VALUABLE TESTS |
| `configs/` | Scenario/cost YAML | CURRENT SUPPORTED |
| `data/` | Minimal BRDM DOY125/126, region shapes, test fixture, READMEs | DATA SUBSET (see `data/README.md`) |
| `examples/current_reproduction/` | Report-only short demo and dual-peak demo | REPORT_ONLY |
| `docs/` | Current chain, preflight, audits, project status, schemas, policies | REFERENCE |
| `figures/selected_reference_figures/` | Selected reference figures | REFERENCE |
| `setup_paths.m`, `run_all_tests.m` | Path and test entry | CURRENT SUPPORTED |

## scripts_paper classification

### Current supported infrastructure

- `S00_validate_paper_contracts.m` - non-numerical contract gate.
- `S01_paper_dry_run.m` - NO-OP template generator.
- `S08a_prepare_multiday_data.m` - multiday data readiness.
- `S09A_rgt_lattice_feasibility.m`, `S09A2_geometry_prescreen.m`, `S09B_design_matrix_builder.m`, `S09C0_candidate_materialization.m`, `S09C1_geometry_focus_smoke_scan.m` - design/geometry-only chain.
- `S09D_dop_campaign_planner.m` - plan-only campaign planner.
- `paper_utils/` - manifest/gate helpers.

### Historical / pilot

- `S02_paper_science_smoke.m`, `S02b_paper_pilot_diagnostic.m`, `S03_paper_rnfc_walker_smoke.m`, `S03b_paper_leo_multi_candidate.m`, `S04_paper_leo_signal.m`, `S05a_paper_temporal_analysis.m`, `S05b_paper_expanded_candidates.m`, `S06_paper_pilot_campaign.m`, `S07a_paper_scale_verification.m`.
- `S09_multiday_stability_check.m`.
- Derived analysis that reads historical runs / `last_run.txt`: `S09C_peak_window.m`, `S09C_phase_robustness.m`, `S09C_rnfc_param_analysis.m`, `S09C_spatial_analysis.m`, `S09C_urban_blockage.m`, `S09D_p2_leo_vis.m`, `S09D_spatial_d3.m`, `S09D_temporal_stability_d1.m`, `S09D_peak_asymmetry_d0.m`, `S09D_tcf_d3.m`, `S09D_cost_proxy_d2.m`.
- These are kept for traceability but are not fresh formal evidence.

### Formal-but-not-ready

- `S09C_ccec_dop_executor.m` = `FORMAL_NOT_READY`.
  - Single-file BRDM only; `max(datenum)` implicit selection; no per-epoch TOE; no health filter in chain; writes `last_run.txt`; manifest not through the gate.
- `S08b_engineering_scale_sweep.m`, `S08c_multiday_statistics.m` - framework stubs.

## Key references

- Verified chain and blockers: `docs/current_chain/CANONICAL_MATLAB_CHAIN.md`, `docs/current_chain/CHAIN_BLOCKERS.md`, `docs/current_chain/FORMAL_S09C_CHAIN_AUDIT.md`.
- Safe path allowlist: `docs/current_chain/SAFE_PATH_ALLOWLIST.md`.
- Runtime preflight: `docs/preflight_20260817/MATLAB_PREFLIGHT_REPORT.md`, `FUNCTION_RESOLUTION_TABLE.csv`.
- Current-repo truth audit: `docs/audit/20260817_current_repo_truth/`.
- Result-level policy: `docs/project_status/RESULT_LEVELS.md`.
- Walker fairness contract: `docs/project_status/WALKER_BASELINE_FAIRNESS_CONTRACT.md`.

## Path collision status

- No review mirror or legacy tree is included, so the main duplicate shadowing risk is removed.
- Core function basenames are unique across the handoff tree.
- Known intentional duplicate: `run_paper_tests.m` exists in both `scripts_paper/` (delegating entry) and `tests/` (test runner). This is not a core collision.
- Always use `restoredefaultpath` plus the allowlist; never `addpath(genpath(<repo>))`.
