# PIPELINE_INTERFACE_AUDIT

**Audit Round**: Round 00 (only-read)  
**Audit Date**: 2026-05-10  
**Auditor**: Cursor  
**Status**: Read-only audit. No code changed. official result count = 0.

---

## 0. Audit Scope and Methodology

- **Scope**: Entire Tier-2 repository root (`s*.m`), all `+package/` MATLAB packages, `configs/`, `data/` (directory names and aggregate sizes only—no `.mat` payload reads), `tests/`, `docs/`, `README.md`, `ARCHITECTURE.md`, `Design Concept.md`.
- **Not run**: MATLAB, Octave, Python project scripts, `make`/`cmake`, or any command that mutates git state (`BACKGROUND_SYNC §8.3`).
- **Line numbers**: Obtained via workspace `rg` / `grep` with `-n` (equivalent to `rg -n` / `git grep -n`), or `read_file` line metadata—no script execution for line discovery.
- **Helper comparison**: Structural comparison from overlapping `read_file` / `rg` excerpts; no repository redirection (`>`, `>>`, `tee`) was used for intermediate dumps.
- **Pre-existing workspace note**: `git status` at audit time reported an untracked `repo_tree.txt` at repo root (not created by this Round 00 write). Per `BACKGROUND_SYNC §8.3`, it was not deleted or modified during this audit.

---

## 1. Repository Structure Overview

### 1.1 Top-level inventory

**Root `s*.m` scripts (alphabetical, PowerShell `Measure-Object -Line` line counts)**

| File | Lines (approx.) |
|------|-----------------|
| s00_prepare_GBA_region.m | 32 |
| s01_enumerate_rnfc.m | 314 |
| s02_evaluate_coverage.m | 209 |
| s03_evaluate_navperf.m | 270 |
| s03a_standalone_scan.m | 355 |
| s03b0_bds3_baseline_validation.m | 224 |
| s03b_bds3_augmentation.m | 263 |
| s03b_bds3_augmentation_eval.m | 424 |
| s03c_bds3_phase_lock_scan.m | 396 |
| s03c_bds3_walker_phase_lock_scan.m | 277 |
| s03c_peak_phase_lock_scan.m | 225 |
| s03d_global_metric_maps.m | 295 |
| s04_optimize.m | 172 |
| s05_compare_with_walker.m | 304 |
| s07_paper_figures.m | 87 |
| s08_cost_performance_curve.m | 230 |
| s09_environmental_performance_eval.m | 264 |
| s10_periodic_peak_timeseries.m | 209 |
| s11_service_focus_diagnostics.m | 211 |
| s12_commute_stability_optimize.m | 202 |

**Non-`s*` pipeline entry**: `setup_paths.m` (~9 lines)—path bootstrap only; not expanded in §2 fifteen-field tables per Round 00 prompt scope (`s*.m`).

**`+package/` directories present**

| Package | Role (audit) |
|---------|----------------|
| +orbit/ | Orbital primitives (RGT, J2, frames) |
| +rnfc/ | RNFC enumeration / params→constellation |
| +coverage/ | Region, grid, access, revisit FOM |
| +navperf/ | Almanac, GNSS visibility, geometry, DOP time series |
| +tempwin/ | Demand windows, windowed FOMs |
| +opt/ | Design space, objectives, NSGA-II, genome decode |
| +viz/ | Plotting, paper style, export |
| +io/ | YAML, results archive, experiment root helpers |
| +validate/ | Walker Δ build, benchmarks, STK hooks |
| +constellation/ | `apply_global_offsets` (RAAN/M) |
| +commute/ | Peak events, window stability |
| +focus/ | Service centroid, focus metrics, density, subsat tracks |
| +cost/ | LCC estimate, YAML-backed model load |

**`configs/`** (`.yaml` only in tree): `ccec_dualpeak.yaml`, `cost_model.yaml`, `gba_dualpeak.yaml`, `gba_morningpeak.yaml`. No `scenarios.yaml` filename present.

**`data/` subdirectories (name + approximate total file bytes, PowerShell sum)**

| Subdir | Approx. size |
|--------|----------------|
| gnss_almanac | ~8.1 MB |
| region_shapes | ~2 KB |
| results | ~7.5 MB |

**`tests/`**: Present; 69 `*_test.m` files (package coverage including `navperf`, `coverage`, `orbit`, `tempwin`, `io`, `focus`, `commute`, `cost`, `constellation`, `validate`, `opt`, `viz`).

**`scripts_new/`**: Not present in this workspace (task noted as absent).

**`docs/`**: `docs/COMMUTE_STABILITY_OPTIMIZATION_GUIDE.md` present before this audit; `docs/audits/` created here solely for this report per Round 00 rules.

### 1.2 Key documentation summary

| Document | Binding content (audit summary) |
|----------|-----------------------------------|
| `README.md` | Describes CCEC dual-peak workflow, recommended `setenv` + script order, outputs under experiment roots (`s01`, `s03c`, `s03b`, `s08`–`s10`), S11/S12 as pre-optimization tools; explicitly warns synthetic GNSS is not paper-grade for BDS conclusions. |
| `ARCHITECTURE.md` | Declares unidirectional dependency graph, frozen public signatures in §2, SI units internally, UTC internal time, default ECI frame, visibility tensor `(Ngrid, Nsat, Nt)`, formula provenance expectation, configuration via `configs/*.yaml`, horizontal utilities `+viz/+io/+validate`. **Note**: Document tree still lists `TW-RNFC-LEO/` and `results/` at repo root—differs from current Tier-2 layout (`data/results/...`). |
| `Design Concept.md` | Exists (not re-quoted here); treat as narrative/design intent, subordinate to `ARCHITECTURE.md` for interface law. |
| `CHANGELOG.md` / `VERSION.md` | Not found. |

### 1.3 Data directory inventory

See §1.1; no `.mat` or almanac binary contents were read. `data/results/` exists and is referenced extensively by scripts and `+io/create_experiment.m` (`+io/create_experiment.m:101` default `root_dir`).

---

## 2. Root-level Script Audit

**Field abbreviations in wide table**: `RL`=reads_legacy_path; `WL`=writes_legacy_path; `LT`=uses_latest_txt; `ONR`=official_naming_risk; `CLK`=clock_model_setting; `RW`=is_walker_or_rnfc_aware; `EV`=shared_evaluator; `RLv`=result_level_candidate; `LC`=legacy_classification; `LH`=local_helper_signature (names only).

### 2.1 s00_prepare_GBA_region.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | RL | WL | LT | ONR | CLK | RW | EV | RLv | LC | LH |
|-------------|------------------|------------|-------------|------------------------|----|----|----|-----|-----|----|----|-----|----|----|
| s00_prepare_GBA_region.m | Prepare/validate GBA boundary; export figure (`s00_prepare_GBA_region.m:1-4`) | `data/region_shapes/gba.geojson` | `data/region_shapes/gba_hires.geojson`; `figures/s00_gba_region.pdf` | coverage.*; viz.* | false (no `data/results/` reads in body) | false | false | false | not used (no DOP) | neither | none | diagnostic | diagnostic | none listed |

**Migration (≤200 words, neutral)**: Per `BACKGROUND_SYNC §5.1`, suggested action is to keep as a **region prep utility** outside paper pipeline until regions are frozen under `data/paper_results/<run_id>/` in later rounds; no `latest.txt` coupling observed. Per `BACKGROUND_SYNC §3.5`, do not delete GeoJSON artifacts in Round 01—only archive/move when explicitly authorized.

### 2.2 s01_enumerate_rnfc.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | RL | WL | LT | ONR | CLK | RW | EV | RLv | LC | LH |
|-------------|------------------|------------|-------------|------------------------|----|----|----|-----|-----|----|----|-----|----|----|
| s01_enumerate_rnfc.m | Enumerate RNFC pools per Ns/RGT (`s01_enumerate_rnfc.m:1-7`) | `configs/*.yaml` via env `S01_CONFIG`; optional env sweeps | `data/results/experiments/<id>/s01/*.mat`; `s01_ns_sweep_summary.csv`; **legacy** `data/results/s01_rnfc_config_pool.mat` when Ns=20 (`s01_enumerate_rnfc.m:133`) | io.*; rnfc.*; orbit.* | true (comments `s01_enumerate_rnfc.m:5-7`; write path `s01_enumerate_rnfc.m:133`) | true (`s01_enumerate_rnfc.m:133` writes `data/results/s01_rnfc_config_pool.mat`) | false | false | not in DOP path | rnfc-only | none | engineering / pilot (archive) | paper-wrapper-candidate | (many `local_*` in file—see §8; not all listed here) |

**Migration**: Per `BACKGROUND_SYNC §5.1`, suggested action is Round 01+ **path migration** away from `data/results/` bare mirror while preserving experiment archive; per `BACKGROUND_SYNC §3.9`, add `result_manifest.json` when a paper pipeline is introduced—not inferred from `io.create_experiment` `manifest.json` alone.

### 2.3 s02_evaluate_coverage.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | reads_legacy_path | writes_legacy_path | uses_latest_txt | official_naming_risk | clock_model_setting | is_walker_or_rnfc_aware | shared_evaluator | result_level_candidate | legacy_classification | local_helper_signature |
|-------------|------------------|------------|-------------|------------------------|-------------------|--------------------|-----------------|----------------------|----------------------|-------------------------|------------------|-------------------------|-----------------------|-------------------------|
| s02_evaluate_coverage.m | Legacy coverage over RNFC pool (`s02_evaluate_coverage.m:1-3`) | `data/results/s01_rnfc_config_pool.mat` (`s02_evaluate_coverage.m:13`) | `data/results/s02_coverage_candidates.mat`; `figures/s02_mrt_art_scatter.pdf` (`s02_evaluate_coverage.m:163-164`, `195`) | coverage.*; rnfc.*; orbit.*; viz.* | true (`s02_evaluate_coverage.m:13`, `73`) | true (`s02_evaluate_coverage.m:159-164`) | false | false | not used | rnfc-only | none | diagnostic | legacy-residual | none |

**Migration**: Per `BACKGROUND_SYNC §5.1`, suggested action is Round 01 legacy isolation of bare `data/results/*.mat` IO; align with experiment-root layout.

### 2.4 s03_evaluate_navperf.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | reads_legacy_path | writes_legacy_path | uses_latest_txt | official_naming_risk | clock_model_setting | is_walker_or_rnfc_aware | shared_evaluator | result_level_candidate | legacy_classification | local_helper_signature |
|-------------|------------------|------------|-------------|------------------------|-------------------|--------------------|-----------------|----------------------|----------------------|-------------------------|------------------|-------------------------|-----------------------|-------------------------|
| s03_evaluate_navperf.m | Legacy PDOP over synthetic GNSS + LEO (`s03_evaluate_navperf.m:1-3`) | `data/results/s02_coverage_candidates.mat` (`s03_evaluate_navperf.m:16`) | `data/results/s03_navperf_candidates.mat`; figures (`s03_evaluate_navperf.m:177`, comments `2-3`) | coverage.*; rnfc.*; orbit.*; navperf.*; viz.* | true (`s03_evaluate_navperf.m:16`) | true (`s03_evaluate_navperf.m:177`) | false | false | single_receiver style via `dopOpts` (`s03_evaluate_navperf.m:69-76`) | rnfc + synthetic GNSS | `navperf.dop_timeseries` (`234`) | diagnostic | legacy-residual | `local_flat_stats` (`300`) |

**Migration**: Per `BACKGROUND_SYNC §1.3`, keep synthetic chain isolated from BDS paper pipeline; Round 01 move candidate.

### 2.5 s03a_standalone_scan.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | reads_legacy_path | writes_legacy_path | uses_latest_txt | official_naming_risk | clock_model_setting | is_walker_or_rnfc_aware | shared_evaluator | result_level_candidate | legacy_classification | local_helper_signature |
|-------------|------------------|------------|-------------|------------------------|-------------------|--------------------|-----------------|----------------------|----------------------|-------------------------|------------------|-------------------------|-----------------------|-------------------------|
| s03a_standalone_scan.m | Standalone RNFC metrics for sampling (`s03a_standalone_scan.m:1-6` comments) | `expRoot/s01/*.mat`; YAML config | `expRoot/s03a/*.csv`/summary; figures under exp | io.*; rnfc.*; coverage.*; orbit.*; tempwin.*; navperf.* | true (comments `5`; runtime uses exp paths) | true (under `data/results/experiments/...` via `expRoot`) | true (`fileread` `s03a_standalone_scan.m:154-157`) | false | via `dopOpts` in script | rnfc-only | `navperf.dop_timeseries`; `min_visible_check`; `availability` | pilot | diagnostic | `local_resolve_experiment_root`, `local_eval_standalone`, … (`151+`) |

**Migration**: Per `BACKGROUND_SYNC §5.1`, remove `latest.txt` fallback in favor of explicit `S03A_EXPERIMENT_ID` (Round 02+).

### 2.6 s03b0_bds3_baseline_validation.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | reads_legacy_path | writes_legacy_path | uses_latest_txt | official_naming_risk | clock_model_setting | is_walker_or_rnfc_aware | shared_evaluator | result_level_candidate | legacy_classification | local_helper_signature |
|-------------|------------------|------------|-------------|------------------------|-------------------|--------------------|-----------------|----------------------|----------------------|-------------------------|------------------|-------------------------|-----------------------|-------------------------|
| s03b0_bds3_baseline_validation.m | BDS-only baseline validation (`s03b0_bds3_baseline_validation.m:1-3`) | `configs/ccec_dualpeak.yaml`; `data/gnss_almanac/*` | `io.create_experiment` tree + plots/reports under exp | io.*; navperf.*; coverage.* | false (no bare `data/results/*.mat` read) | true (experiment archive under `data/results/experiments`) | false | true (`mode`,`"official"` `27`) | per_system true (`60`) | neither | `navperf.dop_timeseries` | pilot | paper-wrapper-candidate | `local_find_bds_file`, `local_epoch_utc`, … (`113+`) |

**Migration**: Per `BACKGROUND_SYNC §1.2`, rename manifest `mode` string in a dedicated doc/round; do not treat as official result_level.

### 2.7 s03b_bds3_augmentation.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | reads_legacy_path | writes_legacy_path | uses_latest_txt | official_naming_risk | clock_model_setting | is_walker_or_rnfc_aware | shared_evaluator | result_level_candidate | legacy_classification | local_helper_signature |
|-------------|------------------|------------|-------------|------------------------|-------------------|--------------------|-----------------|----------------------|----------------------|-------------------------|------------------|-------------------------|-----------------------|-------------------------|
| s03b_bds3_augmentation.m | BDS augmentation PDOP stack RNFC+Walker (`s03b_bds3_augmentation.m` header) | phase-lock MAT under `expRoot/s03c`; YAML | `expRoot/s03b/*`; figures | io.*; navperf.*; coverage.*; rnfc.*; validate.*; viz.* | false | true (exp tree) | true (`latestPath` `231`) | false | per_system true (`56-68`) | both | `navperf.dop_timeseries` | pilot | paper-wrapper-candidate | many `local_*` (`96+`) |

**Migration**: Per `BACKGROUND_SYNC §5.1`, eliminate `latest.txt` coupling; unify experiment id env naming.

### 2.8 s03b_bds3_augmentation_eval.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | reads_legacy_path | writes_legacy_path | uses_latest_txt | official_naming_risk | clock_model_setting | is_walker_or_rnfc_aware | shared_evaluator | result_level_candidate | legacy_classification | local_helper_signature |
|-------------|------------------|------------|-------------|------------------------|-------------------|--------------------|-----------------|----------------------|----------------------|-------------------------|------------------|-------------------------|-----------------------|-------------------------|
| s03b_bds3_augmentation_eval.m | Peak-window BDS augmentation evaluation (`s03b_bds3_augmentation_eval.m` header) | locks MAT/CSV; YAML | CSV/MAT/figures under exp | io.*; navperf.*; coverage.*; rnfc.*; validate.*; tempwin.*; viz.* | false | true (exp tree) | true (`432`) | false | per_system true (`73-81`, `208`) | both | `navperf.dop_timeseries` | engineering | paper-wrapper-candidate | `local_load_bds3`, `local_metric_row`, … (`123+`) |

**Migration**: Per `BACKGROUND_SYNC §3.9`, add `result_manifest.json` when promoting to paper_results.

### 2.9 s03c_bds3_phase_lock_scan.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | reads_legacy_path | writes_legacy_path | uses_latest_txt | official_naming_risk | clock_model_setting | is_walker_or_rnfc_aware | shared_evaluator | result_level_candidate | legacy_classification | local_helper_signature |
|-------------|------------------|------------|-------------|------------------------|-------------------|--------------------|-----------------|----------------------|----------------------|-------------------------|------------------|-------------------------|-----------------------|-------------------------|
| s03c_bds3_phase_lock_scan.m | BDS-aware RNFC phase locking (`s03c_bds3_phase_lock_scan.m:1-3`) | `expRoot/s01` MAT; BRDM/YUMA | `expRoot/s03c/*.csv|*.mat` | io.*; coverage.*; tempwin.*; navperf.*; rnfc.*; orbit.* | false | true (exp tree) | true (`386-389`) | false | per_system true (`196-197`) | rnfc-only | `navperf.dop_timeseries` | engineering | paper-wrapper-candidate | `local_load_bds3`, `local_eval_rnfc_shift`, … (`132+`) |

**Migration**: Per `BACKGROUND_SYNC §5.1`, remove `latest.txt` resolution; document lon reference for `define_window`.

### 2.10 s03c_bds3_walker_phase_lock_scan.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | reads_legacy_path | writes_legacy_path | uses_latest_txt | official_naming_risk | clock_model_setting | is_walker_or_rnfc_aware | shared_evaluator | result_level_candidate | legacy_classification | local_helper_signature |
|-------------|------------------|------------|-------------|------------------------|-------------------|--------------------|-----------------|----------------------|----------------------|-------------------------|------------------|-------------------------|-----------------------|-------------------------|
| s03c_bds3_walker_phase_lock_scan.m | BDS-aware Walker phase locking (`s03c_bds3_walker_phase_lock_scan.m:1-3`) | `expRoot/s01`; BRDM | `expRoot/s03c/walker_*` | io.*; coverage.*; tempwin.*; navperf.*; validate.*; orbit.* | false | true | true (`275`) | false | per_system true (`108-110`, `160`) | walker-only | `navperf.dop_timeseries` | engineering | paper-wrapper-candidate | `local_load_bds3`, `local_eval_walker_shift`, … (`83+`) |

**Migration**: Per `BACKGROUND_SYNC §3.4`, document asymmetry vs RNFC search (P/S/F lattice vs necklace configs) before comparative claims.

### 2.11 s03c_peak_phase_lock_scan.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | reads_legacy_path | writes_legacy_path | uses_latest_txt | official_naming_risk | clock_model_setting | is_walker_or_rnfc_aware | shared_evaluator | result_level_candidate | legacy_classification | local_helper_signature |
|-------------|------------------|------------|-------------|------------------------|-------------------|--------------------|-----------------|----------------------|----------------------|-------------------------|------------------|-------------------------|-----------------------|-------------------------|
| s03c_peak_phase_lock_scan.m | Peak-hour phase lock scan (GBA) (`s03c_peak_phase_lock_scan.m` header) | YAML; `expRoot` picks | visibility CSV/figures | io.*; coverage.*; tempwin.*; rnfc.*; viz.* | false | true (exp paths) | true (`188`) | false | not used (no DOP) | rnfc-only | none | diagnostic | diagnostic | `local_eval_shift`, `local_visible_table`, … (`85+`) |

**Migration**: Per `BACKGROUND_SYNC §5.1`, same latest.txt policy as other s03c scripts.

### 2.12 s03d_global_metric_maps.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | reads_legacy_path | writes_legacy_path | uses_latest_txt | official_naming_risk | clock_model_setting | is_walker_or_rnfc_aware | shared_evaluator | result_level_candidate | legacy_classification | local_helper_signature |
|-------------|------------------|------------|-------------|------------------------|-------------------|--------------------|-----------------|----------------------|----------------------|-------------------------|------------------|-------------------------|-----------------------|-------------------------|
| s03d_global_metric_maps.m | Global maps bds3/rnfc/hybrid (`s03d_global_metric_maps.m:1-8`) | YAML; almanac; optional phase MAT | `io.create_experiment` + figures | io.*; coverage.*; navperf.*; rnfc.*; orbit.*; viz.* | false | true | true (`236`) | true (`37` `mode`,`"official"`) | per_system in dop opts (`56`) | case-dependent | `navperf.dop_timeseries` | diagnostic | diagnostic | `local_build_leo_access`, … (`107+`) |

**Migration**: Per `BACKGROUND_SYNC §1.2`, treat `mode` as naming risk only.

### 2.13 s04_optimize.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | reads_legacy_path | writes_legacy_path | uses_latest_txt | official_naming_risk | clock_model_setting | is_walker_or_rnfc_aware | shared_evaluator | result_level_candidate | legacy_classification | local_helper_signature |
|-------------|------------------|------------|-------------|------------------------|-------------------|--------------------|-----------------|----------------------|----------------------|-------------------------|------------------|-------------------------|-----------------------|-------------------------|
| s04_optimize.m | NSGA-II RNFC multi-objective (`s04_optimize.m` header comments) | `data/results/s01_rnfc_config_pool.mat` (`29`); optional s02 mat (`138`) | `data/results` pareto outputs (`124+`) | opt.*; viz.*; (+objective pulls navperf) | true (`29`, `138`) | true (`124`) | false | false | via `opt.objective_navperf` default struct | rnfc-only | `opt.objective_navperf`→`navperf.dop_timeseries` | engineering | engineering | none in rg primary list |

**Migration**: Per `BACKGROUND_SYNC §5.1`, migrate IO off bare `data/results`.

### 2.14 s05_compare_with_walker.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | reads_legacy_path | writes_legacy_path | uses_latest_txt | official_naming_risk | clock_model_setting | is_walker_or_rnfc_aware | shared_evaluator | result_level_candidate | legacy_classification | local_helper_signature |
|-------------|------------------|------------|-------------|------------------------|-------------------|--------------------|-----------------|----------------------|----------------------|-------------------------|------------------|-------------------------|-----------------------|-------------------------|
| s05_compare_with_walker.m | Walker vs RNFC legacy comparison (`s05_compare_with_walker.m:1-3`) | `data/results/s04_pareto_front.mat` etc. | `data/results/s05_comparison_table.mat`; figures | coverage.*; rnfc.*; validate.*; navperf.*; viz.* | true (comments `2`; runtime paths) | true | false | false | `clock_per_system` false note in struct path (`232` area) | both (synthetic GNSS) | `navperf.dop_timeseries` | diagnostic | legacy-residual | `local_get` (`320`) |

**Migration**: Per `BACKGROUND_SYNC §1.3`, isolate synthetic Walker comparison from BDS pipeline.

### 2.15 s07_paper_figures.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | reads_legacy_path | writes_legacy_path | uses_latest_txt | official_naming_risk | clock_model_setting | is_walker_or_rnfc_aware | shared_evaluator | result_level_candidate | legacy_classification | local_helper_signature |
|-------------|------------------|------------|-------------|------------------------|-------------------|--------------------|-----------------|----------------------|----------------------|-------------------------|------------------|-------------------------|-----------------------|-------------------------|
| s07_paper_figures.m | Demo paper figures (`s07_paper_figures.m:1-8`) | bundled demo MAT/CSV paths | `debug_figures/*` | viz.* | false | true (under exp/debug paths) | false | false (debug mode string, not `official`) | not used | neither | none | diagnostic | diagnostic | `local_mark_windows`, `local_runs` (`80+`) |

**Migration**: Per `BACKGROUND_SYNC §3.8`, keep language non-conclusive in captions (`72` already notes debug).

### 2.16 s08_cost_performance_curve.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | reads_legacy_path | writes_legacy_path | uses_latest_txt | official_naming_risk | clock_model_setting | is_walker_or_rnfc_aware | shared_evaluator | result_level_candidate | legacy_classification | local_helper_signature |
|-------------|------------------|------------|-------------|------------------------|-------------------|--------------------|-----------------|----------------------|----------------------|-------------------------|------------------|-------------------------|-----------------------|-------------------------|
| s08_cost_performance_curve.m | Cost-performance post-process (`s08_cost_performance_curve.m:1-4`) | `expRoot/s03c/*.csv`; `configs/cost_model.yaml` | `expRoot/s08/*`; source_data; paper_figures | cost.*; orbit.*; viz.* | false | true | true (`244`) | false | not used | both | none | pilot | paper-wrapper-candidate | `local_collect_rnfc`, `local_collect_walker`, … (`42+`) |

**Migration**: Per `BACKGROUND_SYNC §5.1`, remove latest coupling; manifest when promoted.

### 2.17 s09_environmental_performance_eval.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | reads_legacy_path | writes_legacy_path | uses_latest_txt | official_naming_risk | clock_model_setting | is_walker_or_rnfc_aware | shared_evaluator | result_level_candidate | legacy_classification | local_helper_signature |
|-------------|------------------|------------|-------------|------------------------|-------------------|--------------------|-----------------|----------------------|----------------------|-------------------------|------------------|-------------------------|-----------------------|-------------------------|
| s09_environmental_performance_eval.m | Environmental masks eval (`s09_environmental_performance_eval.m:1-3`) | locks; YAML; BRDM | `expRoot/s09/*` CSV/MAT | io.*; coverage.*; tempwin.*; navperf.*; rnfc.*; validate.*; viz.* | false | true | true (`252`) | false | per_system via `local_dop_opts` | both | `navperf.dop_timeseries` | engineering | paper-wrapper-candidate | `local_load_bds3`, `local_metric_row`, … (`69+`) |

**Migration**: Per `BACKGROUND_SYNC §5.1`, latest.txt removal.

### 2.18 s10_periodic_peak_timeseries.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | reads_legacy_path | writes_legacy_path | uses_latest_txt | official_naming_risk | clock_model_setting | is_walker_or_rnfc_aware | shared_evaluator | result_level_candidate | legacy_classification | local_helper_signature |
|-------------|------------------|------------|-------------|------------------------|-------------------|--------------------|-----------------|----------------------|----------------------|-------------------------|------------------|-------------------------|-----------------------|-------------------------|
| s10_periodic_peak_timeseries.m | 7/14d peak timeseries (`s10_periodic_peak_timeseries.m:1-3`) | locks; YAML; BRDM | `expRoot/s10/*` | io.*; coverage.*; tempwin.*; navperf.*; rnfc.*; validate.*; viz.* | false | true | true (`200`) | false | per_system `local_dop_opts` | both | `navperf.dop_timeseries` | engineering | paper-wrapper-candidate | compact `local_load_bds3` (`186+`) etc. |

**Migration**: Per `BACKGROUND_SYNC §3.3`, disclose RGT tiling vs multi-day J2 in methods text.

### 2.19 s11_service_focus_diagnostics.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | reads_legacy_path | writes_legacy_path | uses_latest_txt | official_naming_risk | clock_model_setting | is_walker_or_rnfc_aware | shared_evaluator | result_level_candidate | legacy_classification | local_helper_signature |
|-------------|------------------|------------|-------------|------------------------|-------------------|--------------------|-----------------|----------------------|----------------------|-------------------------|------------------|-------------------------|-----------------------|-------------------------|
| s11_service_focus_diagnostics.m | Service centroid / heat diagnostics (`s11_service_focus_diagnostics.m:1-3`) | phase-lock MAT; YAML | CSV/MAT/figures under exp | io.*; coverage.*; commute.*; focus.*; rnfc.*; orbit.*; viz.* | false | true | true (`195`) | false | not used | both (tracks); heat from RNFC access | none | diagnostic | diagnostic | `local_plot_tracks`, `local_access`, … (`88+`) |

**Migration**: Per `BACKGROUND_SYNC §3.4`, if paired with PDOP scripts, add explicit non-comparability note until DOP path added.

### 2.20 s12_commute_stability_optimize.m

| script_name | declared_purpose | key_inputs | key_outputs | package_dependencies | reads_legacy_path | writes_legacy_path | uses_latest_txt | official_naming_risk | clock_model_setting | is_walker_or_rnfc_aware | shared_evaluator | result_level_candidate | legacy_classification | local_helper_signature |
|-------------|------------------|------------|-------------|------------------------|-------------------|--------------------|-----------------|----------------------|----------------------|-------------------------|------------------|-------------------------|-----------------------|-------------------------|
| s12_commute_stability_optimize.m | Smoke commute scaffold (`s12_commute_stability_optimize.m:1-4`) | source exp `s01` MAT; YAML | `expRoot/s12/*` smoke CSV/MAT | io.*; orbit.*; coverage.*; commute.*; rnfc.*; constellation.*; focus.* | false | true | true (`163`) | false | not used | RNFC+Walker (asymmetric scan) | none | smoke | smoke-scaffold | `local_commute_score`, `local_access`, … (`95+`) |

**Migration**: Per `BACKGROUND_SYNC §3.6`, keep placeholder fields out of ranking (already true); extend Walker symmetry before comparative use.

---

## 3. +package Module Audit

### 3.1 +orbit

**角色**: 基础轨道 / 力学原语。  
**关键函数清单**（抽样；完整列表见 `git ls-files '+orbit/*.m'`）:

| function | inputs（简） | outputs（简） | 风险标注 |
|----------|----------------|-----------------|----------|
| orbit.kep2cart / cart2kep | coe, mu | r,v / coe | 低—大量测试覆盖 |
| orbit.propagate_J2_mean | coe0, t_sec | coe_t | 与 `coverage.compute_access` RGT 缩短强耦合 |
| orbit.rgt_lattice | opts | 表 | 被 s12 用于审计 CSV |

**接口契约**: 与 `ARCHITECTURE.md §2.1` 签名表一致（抽样对照 `kep2cart.m` / `propagate_J2_mean.m` 头）。  
**风险与迁移建议**: Per `BACKGROUND_SYNC §2`，保持包内无 `navperf.`/`coverage.` 调用；当前 `rg` 未发现 `+orbit` 对下游包带点调用（`§9.1`）。

### 3.2 +rnfc

**角色**: RNFC 构型生成 / 组合数学。  
**关键函数**: `enumerate_all`, `params_to_constellation`, `necklace_generate`, `stratified_sample_indices`, 等。  
**风险**: `enumerate_all` 大搜索空间性能；`stratified_sample_indices` 影响 s03c 候选子集公平性。  
**迁移**: Round 03+ 若统一采样策略，应在 prompt 授权下改 `ARCHITECTURE.md` 再动签名（`BACKGROUND_SYNC §2`）。

### 3.3 +coverage

**角色**: 几何覆盖 / access 张量。  
**关键函数**: `load_region`, `make_grid`, `compute_access`, `fom_revisit`, `visible_stats`。  
**接口点**: `compute_access` 支持 `store_sat_ecef`（`+coverage/compute_access.m:19-20`），与 `navperf.dop_timeseries` 前置条件一致（`+navperf/dop_timeseries.m:17-20`）。  
**风险**: RGT 周期 tile 逻辑在长窗下与真实多日 J2 漂移的近似关系需在论文层披露（`ARCHITECTURE.md §2.3` 亦描述 RGT 复制）。

### 3.4 +navperf ⭐

**角色**: 导航几何 / DOP / 历书过滤。  
**关键函数**:

| function | inputs（简） | outputs（简） | 风险标注 |
|----------|----------------|-----------------|----------|
| dop_timeseries | accessLEO, accessGNSS, grid, t_arr, opts | `dopTab` `(Ngrid×Nt)` | 要求 `meta.sat_ecef`；UTC 强制 (`dop_timeseries.m:184-197`) |
| gnss_visibility | alm, grid, t_arr, opts | access-like + 可选 sat_ecef | `store_sat_ecef` 默认 true (`gnss_visibility.m` opts 归一化) |
| geometry_matrix / compute_DOP | sat/user positions, H | DOP 标量 | `clock_per_system` 行为在 `geometry_matrix.m:5-70` 实现；`dop_timeseries` 默认 `clock_per_system=true` (`dop_timeseries.m:203-207`) |
| filter_bds3_prn / filter_healthy_almanac | alm structs | 过滤后 alm + keep 逻辑向量 | PRN 范围硬编码于 `filter_bds3_prn.m:4-22` |

**clock_model 结论**: `per_system` 在 `normalize_dop_geom_opts` 为默认 true，并可由 `opts.clock_per_system` 覆盖；非 placeholder（`dop_timeseries.m:203-207`）。

### 3.5 +commute

**角色**: 高峰事件 / 稳定性。  
**函数**: `peak_events`, `window_stability`。  
**风险**: 与 `+focus` 组合用于 S11/S12；S12 不进入 DOP。

### 3.6 +focus

**角色**: 服务重心 / 热力 / 星下点轨迹。  
**函数**: `service_centroid`, `focus_metrics`, `focus_density`, `subsatellite_tracks`。  
**风险**: `focus_metrics` 等文件头未检出与 `ARCHITECTURE.md` 相同的 `% Eq.` 引用密度（见 `§9.2`）。

### 3.7 +cost

**角色**: LCC 粗算。  
**关键函数**: `estimate_lcc`, `load_model`。  
**YAML 读取**: `cost.load_model` 默认 `configs/cost_model.yaml`，`fileread`+正则解析，失败则保守默认 (`+cost/load_model.m:9-20`)。

### 3.8 +validate

**角色**: Walker Δ 构造与基准。  
**关键函数**: `build_walker_delta`（包装 `walker_delta_to_constellation`）、`benchmark_walker`。  
**RAAN/M offset**: `build_walker_delta` 本身不扫描 RAAN/M；Walker 公平性扫描分布在脚本层（s03c Walker：P/S/F+minute shift；s12：Walker 无 RAAN/M 扫描）。

### 3.9 +constellation

**角色**: `apply_global_offsets`—全局 Ω/M 偏置。  
**风险**: 与 s12 RNFC 双循环耦合；Walker 侧未对称调用时产生结构性不对称（见 `§6.3`）。

### 3.10 +tempwin

**角色**: 时间窗 demand mask。  
**风险**: `define_window` civil tz 处理与脚本硬编码 lon 参考（如 `113.5`）需与区域配置对齐。

### 3.11 +opt

**角色**: 优化与 genome 映射。  
**decode_design_genome**: 离散索引 `pick_idx` 使用 `round(1 + u*(n-1))`（`+opt/decode_design_genome.m:105-112`）—端点映射存在标准量化偏置风险，属 **info/warning** 级建模问题，不在 Round 00 修复。

### 3.12 +io

**角色**: YAML、实验目录、`save_results` 等。  
**风险**: `create_experiment` 默认根为 `data/results/experiments`（`+io/create_experiment.m:101`），并写 `latest.txt`（`+io/create_experiment.m:84-85`），与 `BACKGROUND_SYNC §5.1` 的“禁止依赖 latest.txt 作为输入”存在张力：脚本层仍 `fileread` 该文件（见 `§4`）。

### 3.13 +viz

**角色**: 图形与 `save_paper_figure`。  
**风险**: `save_paper_figure.m` 注释含 “official paper figure” 字符串—属文案级 `official_naming_risk`（info），不等价于 `result_level=official`。

---

## 4. Dangerous Paths Inventory

### 4.1 Critical (must isolate in Round 01)

| Pattern | Example locations | Risk basis |
|---------|-------------------|------------|
| `latest.txt` read into control flow | `s03c_bds3_walker_phase_lock_scan.m:275`; `s10_periodic_peak_timeseries.m:200`; `s08_cost_performance_curve.m:244`; `s09_environmental_performance_eval.m:252`; `s12_commute_stability_optimize.m:163`; `s11_service_focus_diagnostics.m:195`; `s03b_bds3_augmentation_eval.m:432`; `s03c_bds3_phase_lock_scan.m:386-389`; `s03b_bds3_augmentation.m:231`; `s03d_global_metric_maps.m:236`; `s03a_standalone_scan.m:154-157` | Violates `BACKGROUND_SYNC §5.1` / Round 00 §5.3 “latest.txt 依赖红线” |
| `data/results/` **bare** read/write strings | `s02_evaluate_coverage.m:73`; `s03_evaluate_navperf.m:71`; `s01_enumerate_rnfc.m:133`; `s05_compare_with_walker.m:2-3`; comments in `s03a`, `s04` | `BACKGROUND_SYNC §5.1` 禁止裸 `data/results/` 作为规范产物根 |
| `mode` + `"official"` string in experiment manifest | `s03b0_bds3_baseline_validation.m:27`; `s03d_global_metric_maps.m:37` | `BACKGROUND_SYNC §1.2` / §3.2：字符串不构成 official，但与 `data/results` 实验根并存时构成 **official_naming_risk** |

**Representative context (5-line window conceptually around match)** — e.g. `s12_commute_stability_optimize.m:161-165`:

```matlab
function expRoot = local_resolve_experiment_root(root, envName)
eid = string(getenv(char(envName)));
if strlength(strtrim(eid)) == 0, eid = string(strtrim(fileread(fullfile(root, 'data', 'results', 'latest.txt')))); end
expRoot = fullfile(root, 'data', 'results', 'experiments', char(eid));
end
```

### 4.2 Warning (review in Round 02–03)

| Pattern | Locations | Notes |
|---------|-----------|-------|
| `synthetic` / `Synthetic GNSS` | `s05_compare_with_walker.m:100`; `s03_evaluate_navperf.m:256+`; `s07_paper_figures.m:6-72` | 与 BDS-only 论文链隔离；属 legacy / debug |
| `repeat_days` / `tile` semantics | `s10_periodic_peak_timeseries.m` + `coverage.compute_access` RGT tiling | 非 `repeat_day` 关键字；仍与多日几何复制相关 |

### 4.3 Info

| Pattern | Locations | Notes |
|---------|-----------|-------|
| `paper_final` / `final_results` / `official_results` | none in `*.m` grep | — |
| `mode\s*=\s*['\"]official['\"]` | No MATLAB assignment pattern; only `"official"` in struct literals (`s03b0`, `s03d`) | 与上表合并理解 |

---

## 5. Placeholder Metric Audit

**Legend**: `real` / `proxy` / `nan_placeholder` / `missing` / `unclear` + five `used_in_*` booleans.

### 5.1 s12_commute_stability_optimize.m

| Field | Status | used_in_ranking | used_in_score | used_in_summary | used_in_report | used_in_downstream |
|-------|--------|-----------------|----------------|-----------------|----------------|--------------------|
| mean_gain | nan_placeholder (`s12_commute_stability_optimize.m:67`) | false | false | false (CSV 含列但恒 NaN) | false | false |
| tail_gain | nan_placeholder | false | false | false | false | false |
| gain_stability | nan_placeholder | false | false | false | false | false |
| morning_evening_gap | nan_placeholder | false | false | false | false | false |
| focus_hit_rate | real (`local_commute_score` `s12_commute_stability_optimize.m:99-101`) | true (ties into `score`) | true | true | unclear | unclear |
| visible_LEO_mean | real | true | true | true | unclear | unclear |
| service_centroid_drift_km | missing from `local_blank_scan_row` schema (`s12_commute_stability_optimize.m:149-153`) | false | false | false | false | false |

**Red线自检 (Round 00 §5.3)**: placeholder 字段 **未** 进入 score/ranking（`bestScore` 仅用 `score_commute` `s12_commute_stability_optimize.m:68-82`），故报告标注 **warning**（列存在且为 NaN）而非 critical。

### 5.2 s11_service_focus_diagnostics.m

| Topic | Status | Notes |
|-------|--------|-------|
| focus_* vs BDS hybrid PDOP gain | **uncouple** | 无 `navperf.dop_timeseries` 调用 (`§2.19`)；`focus_metrics` 仅由可见度权重驱动 (`s11_service_focus_diagnostics.m:55-60`) |

对 schema 级 `used_in_*`: 输出 CSV/MAT 用于诊断图；**未**与 s03b_eval 的 PDOP gain 表自动合并 → `used_in_downstream_pipeline` 视为 **false** 除非人工拼接。

### 5.3 s08_cost_performance_curve.m

| Field | Status | used_in_* summary |
|-------|--------|-------------------|
| gain_per_MUSD (表字段 `gain_per_musd_mid`) | real（由 CSV 派生 `s08_cost_performance_curve.m:23-25`） | ranking: false; score: false; summary: true; report: true (plots); downstream: true |
| gain_ratio_to_Walker_LowCost | **missing**（无该列名 grep） | all false |
| cost_saving_ratio | **missing** | all false |

### 5.4 s09_environmental_performance_eval.m

| Field | Status | used_in_* |
|-------|--------|-----------|
| outage_rate_PDOP3/6 | real (`local_metric_row` `s09_environmental_performance_eval.m:76-77`) | summary/report true |
| PDOP_p95/p99 | real (`local_metric` `s09_environmental_performance_eval.m:93-95`) | summary true |
| visible_LEO_elev45_mean | real (`local_elev_count` `s09_environmental_performance_eval.m:85`) | summary true |

### 5.5 s10_periodic_peak_timeseries.m

| Topic | Status | Notes |
|-------|--------|-------|
| 7d/14d 序列 + J2 | **proxy / method风险** | `coverage.compute_access` 默认 `use_RGT_periodicity` true (`s10_periodic_peak_timeseries.m:158`)；长窗通过 RGT 展开而非逐历元真实长弧传播 |
| `local_repeat_lines` | info | 图上按 `Nd` 画竖线注释 RGT (`s10_periodic_peak_timeseries.m:148-152`)—可视化提示，不等价于数值修复 |

### 5.6 s03c_* 相位扫描对等性

| 维度 | RNFC (`s03c_bds3_phase_lock_scan.m`) | Walker (`s03c_bds3_walker_phase_lock_scan.m`) | 备注 |
|------|----------------------------------------|-----------------------------------------------|------|
| 搜索空间 | 多配置 × minute `shifts` | 除数分解 (P,S,F) × 同一 `shifts` | **非对称**（Walker 无 RNFC 的离散项链层） |
| RAAN/M 全局偏置 | 不在此脚本 | 不在此脚本 | 与 s12 的 RNFC RAAN/M 扫描对比时风险上升 |

---

## 6. Evaluator Consistency Audit

### 6.1 DOP/visibility entry points

1. **`navperf.dop_timeseries`** — 主入口；内部调用 `navperf.geometry_matrix` + `navperf.compute_DOP` (`dop_timeseries.m:147-148`)。  
2. **`navperf.gnss_visibility` + `dop_timeseries`** — BDS 混合链。  
3. **`navperf.min_visible_check` / `navperf.availability`** — s03a 独立指标。  
4. **`opt.objective_navperf`** — 优化内评估 (`+opt/objective_navperf.m:92`)。  
5. **Legacy `s03_evaluate_navperf` / `s05_compare_with_walker`** — synthetic GNSS 构造 access 后进入 `dop_timeseries`。

### 6.2 RNFC vs Walker path comparison（六维）

| 维度 | s03c RNFC vs s03c Walker（代码层观察） | 一致？ |
|------|----------------------------------------|--------|
| BDS 数据源 | 同源 `local_load_bds3` 链（`s03c_bds3_phase_lock_scan.m:228-233` vs `s03c_bds3_walker_phase_lock_scan.m:166-169`） | 是（同脚本模式） |
| grid / region | 同 `coverage.load_region` + `make_grid` 参数源 | 是 |
| mask / elev | `local_bds_baseline` / `local_min_elevation(config)` 同源模式 | 是 |
| time_window | `define_window` 调用等价区间；RNFC 用 `local_window_spec()`+lon (`s03c_bds3_phase_lock_scan.m:63`)，Walker 行内 struct (`s03c_bds3_walker_phase_lock_scan.m:39-40`) | 近似一致（需配置化核对 lon） |
| clock_model | `clock_per_system`, true | 是 |
| evaluator function | 同名 `navperf.dop_timeseries` | 是 |

### 6.3 Inconsistencies and risks

- **s12**: Walker 无 RAAN/M 扫描、且不使用 DOP—若与 s03c 结果并列比较“稳定性”，违反 `BACKGROUND_SYNC §3.4` 精神 → **critical** 当进入比较类叙事。  
- **s11**: 无 DOP—与 s09/s10 的 PDOP tail-risk **不可直接联立** → **warning**。

---

## 7. BDS-3 Data Filter Chain Audit

### 7.1 Filter chain map

`navperf.load_gnss_almanac` → `navperf.select_unique_almanac_records` → `navperf.filter_bds3_prn` → `navperf.filter_healthy_almanac`（例：`s03c_bds3_phase_lock_scan.m:230-233`）。

### 7.2 Cross-script duplication

链式调用在 `s03c_bds3_phase_lock_scan.m:230-233`、`s03c_bds3_walker_phase_lock_scan.m:166-169`、`s03b_bds3_augmentation_eval.m:332-335`、`s09_environmental_performance_eval.m`（`local_load_bds3`）、`s10_periodic_peak_timeseries.m:187`（紧凑一行）等多处重复。

### 7.3 Audit logging status

`bdsAudit` struct 含 `N_raw`, `N_unique`, `N_bds3`, `N_healthy` 与 keep 索引（`s03c_bds3_phase_lock_scan.m:235-237`）；写入 scan MAT。

### 7.4 Versioning gap

仓库内 **无** `evaluator_version` 符号（`rg evaluator_version` 为空）。过滤规则变更无法从结果文件自动反演版本（`BACKGROUND_SYNC §4` 术语缺口）。

### 7.5 G1–G4 简答

- **G1** 复制：是，跨多个 `s*.m` 的 `local_load_bds3` / 一行版。  
- **G2** 丢弃计数：`bdsAudit` 提供分级元素计数；非自动 human log。  
- **G3** 健康规则 / PRN：`filter_bds3_prn.m:20-22`；健康文本规则 `filter_healthy_almanac.m:22-31`；`classify_bds_orbits` 在 s03b0 使用。  
- **G4** 版本化：缺失（见上）。

---

## 8. Local Helper Duplication Map

### 8.1 Per-script grouping（来自 `rg "^\\s*function\\s+.*\\blocal_" *.m` 与兜底 grep）

代表性脚本：`s03c_bds3_phase_lock_scan.m`, `s03c_bds3_walker_phase_lock_scan.m`, `s03b_bds3_augmentation_eval.m`, `s09_environmental_performance_eval.m`, `s10_periodic_peak_timeseries.m`, `s08_cost_performance_curve.m`, `s11_service_focus_diagnostics.m`, `s12_commute_stability_optimize.m`, `s03b_bds3_augmentation.m`, `s03a_standalone_scan.m`, `s03d_global_metric_maps.m`, `s03c_peak_phase_lock_scan.m`, `s03b0_bds3_baseline_validation.m`, `s07_paper_figures.m`, `s05_compare_with_walker.m`, `s03_evaluate_navperf.m`。

### 8.2 Duplicate groups

| Helper | Defined in (scripts) | Signature / body | Class | Hash note |
|--------|------------------------|------------------|-------|-----------|
| local_load_bds3 | s03c RNFC; s03c Walker; s03b_eval; s09; s10 | 同型四步链；s10 行内压缩 (`s10_periodic_peak_timeseries.m:187`) | near-duplicate | 未做逐字节 sha256（避免额外 shell 文件）；以相同调用序列为准 |
| local_resolve_experiment_root | 多数 s03* / s08–s12 | 环境变量名不同；部分读 `latest.txt` | divergent | — |
| local_dop_opts | s09; s10 | 同一 struct 字面 (`s10_periodic_peak_timeseries.m:166-168`) | identical |

### 8.3 Risk assessment

| Group | Risk | Reason |
|-------|------|--------|
| local_resolve_experiment_root + latest | **critical** | 计算流隐式依赖 `latest.txt`（`BACKGROUND_SYNC §5.1`） |
| local_load_bds3 多版本 | **warning** | 未来一处改 PRN/健康规则易导致脚本间漂移 |
| local_dop_opts | info | 已对齐 BDS+LEO 时钟列配置 |

---

## 9. ARCHITECTURE Consistency Audit

### Contract: 反向依赖禁令

- **Method**: full-text search for `navperf.` / `coverage.` / … in `+orbit`, `+rnfc`, `+constellation`, `+tempwin` — **结果**: 无包间带点调用匹配（见 `§3.1` 思路）。  
- **Status**: ✅ consistent（未发现 `+orbit`→`+navperf` 类违反）。

### Contract: 公式溯源

- **Method**: full-text search `References:` / `Vallado` / `Eq.` in `+navperf`, `+coverage`, `+focus`。  
- **Status**: ⚠️ partial — `compute_DOP.m`, `geometry_matrix.m`, `gnss_visibility.m`, `compute_access.m` 有文献/章节注释；`dop_timeseries.m` 热路径缺少独立 `% Eq.` 块；`+focus` 下若干文件未检出同类注释。

### Contract: SI 单位

- **Method**: sampled `estimate_lcc.m`, `compute_access.m`, `dop_timeseries.m`（ECEF m、角度 rad）。  
- **Status**: ✅ partial consistent — 与 `ARCHITECTURE.md §0.3` 叙述一致，完整证明需全仓审计（未执行）。

### Contract: 张量形状 `(Ngrid, Nsat, Nt)`

- **Method**: sampled `compute_access.m`, `dop_timeseries.m`, `focus_density.m`（未全文展开）。  
- **Status**: ⚠️ partial — access 张量符合；`dopTab.PDOP` 为 `(Ngrid,Nt)`，与 `DOPTable` 文档表述需读者映射（非 raw visibility 张量）。

### Contract: UTC 时间

- **Method**: sampled `dop_timeseries.m` `validate_time_dop`, `s10_periodic_peak_timeseries.m:27-31`（UTC `t_arr` + 另存 `localTime` 用于作图）。  
- **Status**: ⚠️ partial — 边界可视化脚本引入 `Asia/Shanghai` 显示轴，符合“边界在 tempwin/viz”精神，但需在论文方法中披露。

### Contract: 冻结接口清单

- **Method**: 对照 `ARCHITECTURE.md §2` 与 `orbit.kep2cart` 等文件名存在性（抽样）。  
- **Status**: info — 全面签名 diff 未自动化；未发现明显缺失文件。

---

## 10. Cross-cutting Risks

| ID | Level | Statement (neutral) |
|----|-------|---------------------|
| R1 | critical | Multiple `s*.m` read `data/results/latest.txt` to resolve experiment roots—classified as critical per `BACKGROUND_SYNC §5.1` / Round 00 §5.3。 |
| R2 | critical | `s12_commute_stability_optimize.m` compares RNFC (with RAAN/M offsets + focus score) vs Walker (no offsets, no DOP) within same script outputs—fair-comparison risk per `BACKGROUND_SYNC §3.4` when used comparatively。 |
| R3 | warning | Legacy `data/results/*.mat` string paths remain in s02/s03/s05 comments and defaults (`BACKGROUND_SYNC §3.1`)。 |
| R4 | warning | `mode: "official"` literals in `s03b0` / `s03d` experiment records (`official_naming_risk`, not `result_level`)。 |
| R5 | info | `ARCHITECTURE.md` directory tree vs `data/results/experiments` 实际结构不一致—文档漂移。 |

---

## 11. Migration Recommendations

### 11.1 Round 01 isolation list（候选）

Per `BACKGROUND_SYNC §3.5` + §5，仅建议**移动/标记**而非删除：  
- `s02_evaluate_coverage.m`, `s03_evaluate_navperf.m`, `s05_compare_with_walker.m`（强 `data/results` 依赖 + synthetic 路径）→ `scripts_legacy/` **待授权**。

### 11.2 Round 03 paper-pipeline candidates

- `s03c_bds3_phase_lock_scan.m`, `s03c_bds3_walker_phase_lock_scan.m`, `s03b_bds3_augmentation_eval.m`, `s08_cost_performance_curve.m`, `s09_environmental_performance_eval.m`, `s10_periodic_peak_timeseries.m` — 需补 `data/paper_results/<run_id>/` + `result_manifest.json` 契约（`BACKGROUND_SYNC §3.9`）。

### 11.3 Fundamental refactor / gate 文件

- `s12_commute_stability_optimize.m`：在对冲比较启用前，需对称 Walker 扫描与 DOP/clock 口径（Round 05+ 授权）。  
- `s05`/`s03` synthetic GNSS 链：与 BDS-only official 叙事隔离（`BACKGROUND_SYNC §1.3`）。

### 11.4 Safe to keep

- `+orbit`…`+navperf` 包内实现（无删除）  
- `tests/` 与 `configs/cost_model.yaml` 等静态配置

---

## 12. Open Questions for Round 01+

1. 是否将 **所有** 实验根从 `data/results/experiments` 迁移到 `data/paper_results/<run_id>/`，并保留只读 `data/results_legacy/` 镜像？（需 Round 01 prompt 明确。）  
2. `latest.txt` 是否完全退役为 **人读指针** 而非机器输入？（跨 `BACKGROUND_SYNC §5.1` 与 `+io/create_experiment` 当前行为。）  
3. `evaluator_version` 与 `result_manifest.json` 字段 schema 由谁在 Round 02/03 冻结？  
4. s03c Walker 搜索空间是否与导师定义的 “Walker-Matched / Walker-LowCost” 卡片一致？  
5. `ARCHITECTURE.md` 是否更新目录树与 `TW-RNFC` 命名到 `RNFC` 主线（仅文档，需授权轮次）。

---

**End of audit. No code modified. official result count = 0.**
