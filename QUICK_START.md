# QUICK_START

Goal: open MATLAB and check the handoff repo within minutes. This is a code/path check, not a claim that a formal paper pipeline is ready.

## Requirements

- MATLAB R2022b or newer (verified on R2022b Update 4).
- Repository root: replace `<PROJECT_ROOT>` below with the absolute path of this handoff repo.
- The minimal BRDM data DOY125 + DOY126 is already included under `data/gnss_almanac/`.

## Recommended path setup

Do **not** use `genpath` blindly. The safe setup is:

```matlab
restoredefaultpath;
repoRoot = '<PROJECT_ROOT>';
addpath(repoRoot);
addpath(fullfile(repoRoot, 'scripts_paper'));
addpath(fullfile(repoRoot, 'scripts_paper', 'paper_utils')); % only if manifest helpers are needed
```

Forbidden on the path: `_AI_REVIEW_EXPORT`, `REVIEW_REPO`, `scripts_legacy`, `data/results`, `data/paper_results`, `runs`, `ops`.

## A. Path sanity check

Each core function must resolve to exactly one file under `<PROJECT_ROOT>`:

```matlab
which coverage.compute_access -all
which navperf.dop_timeseries -all
which navperf.gnss_visibility -all
which navperf.load_multiday_brdm -all
which navperf.select_ephemeris_by_toe -all
which validate.build_walker_delta -all
which rnfc.enumerate_all -all
which rnfc.params_to_constellation -all
```

Expected: one path per function, all under `<PROJECT_ROOT>`. A historical `which -all` table for the verified chain is in `docs/preflight_20260817/FUNCTION_RESOLUTION_TABLE.csv`.

## B. Tests

Contract and unit tests can be run without producing scientific campaign results:

```matlab
cd('<PROJECT_ROOT>');
run_all_tests;              % all tests under tests/
```

Or the paper-focused subset:

```matlab
cd('<PROJECT_ROOT>/tests');
run_paper_tests;
```

The full suite was not rerun during handoff packaging. The most recent recorded paper-test result (V29) was 148 passed / 0 failed / 3 incomplete; the 2026-08-17 runtime preflight verified path resolution, assets, candidates, multiday loader, and TOE path, but not the full suite.

## C. Current report-only reproduction

Both demos are REPORT_ONLY, not formal paper results. They write outputs outside the repo.

### Short demo (2 h)

```matlab
setenv('DEMO_REPO_ROOT', '<PROJECT_ROOT>');
setenv('DEMO_OUT_DIR', '<YOUR_OUTPUT_DIR>/20260817_ReportShortDemo');
setenv('DEMO_REPO_HEAD', '459913b3e591cf64c11fd6fe01399f7a6f94df98');
cd('<PROJECT_ROOT>/examples/current_reproduction/report_short_demo');
run_report_demo;
```

### Dual-peak demo (fixed date 2025-05-06)

```matlab
setenv('DEMO_REPO_ROOT', '<PROJECT_ROOT>');
setenv('DEMO_OUT_DIR', '<YOUR_OUTPUT_DIR>/20260817_DualPeakDemo');
setenv('DEMO_REPO_HEAD', '459913b3e591cf64c11fd6fe01399f7a6f94df98');
setenv('DEMO_AUX_CSV', fullfile('<PROJECT_ROOT>', 'examples', 'current_reproduction', 'dual_peak_demo', 'dual_peak_metrics.csv'));
cd('<PROJECT_ROOT>/examples/current_reproduction/dual_peak_demo');
run_dual_peak_demo;
```

## D. Expected outputs

- `examples/current_reproduction/report_short_demo/SHORT_DEMO_RESULT_REPORT.md` and `demo_metrics.csv`: BDS-only / RNFC+BDS / Walker+BDS PDOP diagnostics for the 2 h window.
- `examples/current_reproduction/dual_peak_demo/DUAL_PEAK_DEMO_REPORT.md` and `dual_peak_metrics.csv`: morning/evening PDOP diagnostics for the fixed candidates.
- These outputs already exist as the verified report-only results from 2026-08-17.
- Any fresh run should reproduce the same input contract; values are expected to match closely but are not formally frozen.

## If data is missing

- Expected files: `data/gnss_almanac/BRDM00DLR_S_20251250000_01D_MN.rnx` and `..._20251260000_...`.
- SHA256: DOY125 `dbc01dc9716ab1a63e62b33a9290c2e153d091aac36ff27537b1568f049acfd7`; DOY126 `522a30d2bcb788635fe643efce253afd276ac2e48eda02566938b170fe0b9647`.
- If absent, the demo raises `TWRNFC:DEMO:MissingBrdm`. Place the files at the paths above and rerun.

## Explicit warnings

- `S00_validate_paper_contracts` is a contract gate only; PASS does not mean paper-ready.
- `S01_paper_dry_run` is a NO-OP template generator; it produces no science result.
- `S09C_ccec_dop_executor.m` is `FORMAL_NOT_READY`; do not use it as a "one-click formal paper run".
- `TOE max_age_hours=2.0` is provisional and needs a human-approved contract before any formal use.
