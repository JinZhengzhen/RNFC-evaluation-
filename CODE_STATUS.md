# CODE_STATUS

**Last updated**: 2026-05-16 (Round 07B authorization candidate precheck; see `docs/ROUND_STATUS.md`)

## Summary

- **Current official publication-grade result count**: **0**
- **Repository maturity**: **Tier 2 / New Working Grade** (see `BACKGROUND_SYNC §1.3`; not publication-certified).
- **Legacy scripts and results**: Present and intentionally **not deleted**; some root scripts were moved to `scripts_legacy/` with documentation.
- **`data/results/`**: Legacy / working / smoke archive area. It is **not** the paper-grade output root. Do not treat contents as publication evidence without a promoted `data/paper_results/<run_id>/` layout and gates in `docs/RESULT_LEVELS.md`.
- **`scripts_legacy/`**: Holds scripts that are **not** allowed in a future paper pipeline unless explicitly re-migrated, reviewed, and wired to `result_manifest.json` and fair RNFC/Walker evaluation.
- **`s12_commute_stability_optimize.m`**: **Smoke scaffold only**—not a formal 7d/14d optimizer; placeholder fields and asymmetric Walker handling remain (Round 00 audit §5–§6).
- **`mode="official"`** (e.g. in `io.create_experiment` opts): **Naming / manifest risk only**—does **not** imply `result_level=official` or publication-grade results (`BACKGROUND_SYNC §1.2`, `RESULT_LEVELS.md`).
- **Future paper-grade outputs** must use **`data/paper_results/<run_id>/`** with an explicit **`result_manifest.json`** and the criteria listed in `RESULT_LEVELS.md`.
- **Paper pipeline entry (precheck)**: **`scripts_paper/`** supports **`dry_run` / `smoke` / `pilot_diagnostic`** only via **`S01_paper_dry_run.m`**; gate **`S00_validate_paper_contracts.m`** (PASS ≠ paper-ready; Round 07B **not** authorized).
- **`latest.txt`**: Must **not** be used as **machine input** for a future publication pipeline (human pointer / audit artifact only). Scripts that still read it are listed in `docs/audits/PIPELINE_INTERFACE_AUDIT.md` §4 and `docs/audits/ROUND01_ISOLATION_REPORT.md`.
- **Narrative documents** (for example `Design Concept.md`) are planning/context artifacts and do **not** by themselves promote any output to `paper_candidate` or `official_publication_grade`.

## 中文摘要

- 当前 **official 论文级结果数量 = 0**；仓库为 **Tier 2 工作级**。
- `data/results/` 为历史/工作/smoke 归档区，**不是** `paper_results`。
- `scripts_legacy/` 内脚本默认**不进入**未来论文流水线，除非经迁移与闸门审查。
- `S12` 仅为 **smoke 骨架**；`mode="official"` 仅为**命名风险**，不等于 official 结果等级。
