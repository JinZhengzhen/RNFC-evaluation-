# docs

## Project status

- `project_status/` - result levels, contracts, V29 status, risk register, paper planning.
- `current_chain/` - 2026-08-17 canonical MATLAB chain, safe path allowlist, short-demo chain contract.
- `preflight_20260817/` - MATLAB R2022b runtime preflight reports.

`S00_validate_paper_contracts` expects several contract docs directly under `docs/` (e.g. `RESULT_LEVELS.md`). The same files are mirrored in `project_status/`; keep the two locations in sync when updating them.

## Audit

- `audit/20260817_current_repo_truth/` - current-repository truth audit, capability matrix, duplicate/path risk.
- `audits/` - historical round audits and pipeline interface audit.

## Machine-readable contracts

- `schemas/` - `result_manifest.schema.json`, `data_asset_manifest.schema.json`.
- `policies/` - `scripts_paper` gate and forbidden-pattern policies.
