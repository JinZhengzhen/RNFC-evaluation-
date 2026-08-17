# scripts_paper

## 1. Role

`scripts_paper/` is the **only candidate entry** for a future publication-oriented MATLAB workflow in this repository. Root-level `s*.m` scripts remain Tier-2 engineering / diagnostic drivers unless explicitly promoted.

## 2. Current maturity

- **Precheck modes only**: `dry_run` | `smoke` | `pilot_diagnostic` via `S01` — **not** `official_publication_grade` or certified paper results.
- **Current official publication-grade result count = 0** (`CODE_STATUS.md`, `docs/RESULT_LEVELS.md`).
 
- **S00 gate**: `S00_validate_paper_contracts.m` is a non-numerical contract gate that checks required governance files, JSON parseability of required schemas, and forbidden-pattern risks inside `scripts_paper/*.m`.
- **S00 interpretation**: A passing `S00` only indicates the repository files satisfy this limited non-numerical gate. `S00` does NOT validate evaluator correctness, BDS filter correctness, nor does it produce any paper result. `S00` pass != `paper_candidate` and `S00` pass != `official_publication_grade`.

See policy documents for details: [docs/policies/SCRIPTS_PAPER_GATE_POLICY.md](../docs/policies/SCRIPTS_PAPER_GATE_POLICY.md), [docs/policies/S00_FORBIDDEN_PATTERNS.md](../docs/policies/S00_FORBIDDEN_PATTERNS.md), [docs/policies/GATE_EXCEPTION_POLICY.md](../docs/policies/GATE_EXCEPTION_POLICY.md).
## 3. Mandatory discipline for `paper_candidate` / `official_publication_grade`

Every future run **must**:

| Rule | Detail |
|------|--------|
| Explicit `run_id` | No implicit experiment resolution. |
| Output root | `data/paper_results/<run_id>/` only. |
| Manifests | `result_manifest.json` **and** `data_asset_manifest.json` (per-run). |
| Config | `config_snapshot/` (frozen copy of YAML/JSON used). |
| Provenance | `source_data/` for tabular inputs backing tables/figures. |
| Figures | `paper_figures/` (or agreed subdir) **and** `figure_manifest.json`. |
| Logs | `logs/` (text traces). |
| No `latest.txt` | **Never** use `latest.txt` as machine input for locating runs (`BACKGROUND_SYNC §5.1`). |
| No bare legacy mats | **Do not** read `data/results/*.mat` as pipeline inputs for publication claims. |
| No `scripts_legacy` default | Do **not** import or `run()` legacy scripts as the default paper entry; migration requires a new wrapper + audit. |
| No synthetic GNSS for BDS claims | Synthetic GNSS chains (isolated under `scripts_legacy/`) must not support BDS-only paper conclusions. |

## 4. Contract documents

Before elevating a run, read: `docs/DATA_ASSET_MANIFEST.md`, `docs/EVALUATOR_CONTRACT.md`, `docs/CLOCK_MODEL_DECISION.md`, `BDS_FILTER_CONTRACT.md`, `docs/schemas/result_manifest.schema.json`.

## 5. S12

`s12_commute_stability_optimize.m` is a **smoke scaffold only**—not part of the formal paper optimizer path (`CODE_STATUS.md`).

## 6. First steps

1. From repo root in MATLAB: `setup_paths` then `cd scripts_paper` (or `addpath` as your policy allows).  
2. Run **`S00_validate_paper_contracts.m`** (contract checks only; **no** numerical pipeline).  
3. Run **`S01_paper_dry_run.m`** with `PAPER_RESULT_LEVEL=dry_run` (writes manifest under `data/paper_results/<run_id>/`; **no** numerical pipeline).
