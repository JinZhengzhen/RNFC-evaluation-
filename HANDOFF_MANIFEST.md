# HANDOFF_MANIFEST

## Source identity

| Field | Value |
|---|---|
| SOURCE_REPO_PATH | `<SOURCE_WORKSPACE_ROOT>\LEO-RNFC-新版代码cursor` (exact local path intentionally sanitized) |
| SOURCE_HEAD | `459913b3e591cf64c11fd6fe01399f7a6f94df98` |
| SOURCE_BRANCH | `audit/v29-alignment-pass` |
| SOURCE_DIRTY_STATE | DIRTY (371 tracked files; ~7144 untracked; 4 modified tracked; 1 deleted; no staged changes) |
| SOURCE_INHERITS_459913B | YES, confirmed by live git merge-base check on 2026-08-17 |

## Handoff identity

| Field | Value |
|---|---|
| HANDOFF_CREATED_AT | 2026-08-17T14:33:00Z |
| COPY_POLICY | Explicit allowlist copy from working tree into a new staging directory. No git clone cleanup, no source modification, no result rerun, no large result tree, no review mirror, no run-state pointer. |
| GIT_HISTORY | Independent new git history; not a clone of source history |

## Included top level

- `+commute ... +viz` core MATLAB packages
- `scripts_paper/`
- `tests/`
- `configs/`
- `data/` (minimal subset)
- `examples/current_reproduction/`
- `docs/`
- `figures/selected_reference_figures/`
- `setup_paths.m`, `run_all_tests.m`
- Root status/contract docs: `CODE_STATUS.md`, `BDS_FILTER_CONTRACT.md`, `DEMO_CANDIDATE_SELECTION.md`, `HISTORICAL_RESULT_SAFETY_MATRIX.md`

## Excluded top level

- `_AI_REVIEW_EXPORT/` and `REVIEW_REPO` mirror
- `Users/`, `ops/`, `project_control/`, `runs/`, `results/`
- `scripts_legacy/` code (only its README is kept for the S00 contract gate)
- `tools/` (including the permanently forbidden `build_paper_package.m`)
- Root `s*.m` Tier-2 diagnostic drivers
- `data/raw/` (BRDM `.gz`, SP3 `.gz`)
- `data/paper_results/` run trees and `data/results/` legacy mats (only READMEs kept)
- `paper/` (selected planning docs moved under `docs/project_status/paper_planning/`)
- `.git/`, `.agents/`, `.cursor/`, `.codex/`, `__pycache__/`

## Current entrypoints

1. `README.md`
2. `CURRENT_STATUS.md`
3. `QUICK_START.md`
4. `REPOSITORY_MAP.md`
5. `examples/current_reproduction/README.md`
6. `docs/current_chain/CANONICAL_MATLAB_CHAIN.md`

## Current known result level

- Official publication-grade result count: 0.
- SAFE: geometry/design-space assets, candidate IDs, infrastructure.
- PILOT: historical BDS/PDOP results (sealed V32 package and four authoritative V29 runs; DOY/time alignment unresolved).
- REPORT_ONLY: current short reproduction and dual-peak demo (2026-08-17).
- NOT_AVAILABLE: formal WLS/HPE/VPE, publication-grade final campaign, strong/fair Walker baseline.
- `FORMAL_S09C_READY = NO`.

## Data included / excluded

### Included

- `data/gnss_almanac/BRDM00DLR_S_20251250000_01D_MN.rnx` (DOY125, ~7.99 MB)
- `data/gnss_almanac/BRDM00DLR_S_20251260000_01D_MN.rnx` (DOY126, ~8.07 MB)
- `data/region_shapes/*.geojson`
- `test_data/compute_access_geo_beijing.mat`
- `tests/fixtures/` incl. `bds_broadcast_truth_sp3.csv` (~12.67 MB)
- Config YAML and README-only stubs for `data/paper_results`, `data/results`, `scripts_legacy`

### Excluded

- Full 14-day BRDM `.rnx` (DOY125-138, ~102 MB) and `.gz` archive (~17 MB)
- SP3 `.gz` archive (14 files, ~12.7 MB)
- `data/paper_results/` (6412 files, ~313.6 MB) including the sealed paper package and V32 evidence layer
- `data/results/` legacy `.mat` files

See `data/README.md` for the full data policy.

## Integrity declarations

- NO_SCIENTIFIC_LOGIC_CHANGED = YES
- NO_SIMULATION_RERUN = YES
- SOURCE_REPO_UNCHANGED = YES (only a sibling staging copy was created)
- Absolute local paths in copied report/provenance files were replaced with `<PROJECT_ROOT>` / `<REPORT_WORKSPACE>` / `<LEGACY_PROJECT_ROOT>` / `<LOCAL_USER_PATH>` placeholders.

## Verification status (to be completed before this repo is marked ready)

- Security/privacy scan: COMPLETED 2026-08-17, 0 hits for API keys / tokens / passwords / private keys / credentials / `C:\Users\lyx` paths / emails.
- Absolute-path sanitization: COMPLETED (15 copied report/preflight/provenance files rewritten with placeholders).
- MATLAB path collision scan: COMPLETED. 248 MATLAB files; only intentional duplicate basename is `run_paper_tests.m` (`scripts_paper` delegate + `tests` runner). All 13 key core functions resolve to exactly one file.
- MATLAB smoke: COMPLETED 2026-08-17 on R2022b. `WHICH_ALL_OK=1`; `S00_validate_paper_contracts` PASS 236 / WARNING 0 / FAIL 0.
- Git status: CLEAN after the root commit (see `git rev-parse HEAD`).
