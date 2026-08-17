# ROUND03_PAPER_SKELETON_REPORT

**Round**: Round 03 — `scripts_paper/` skeleton + manifest gate + `paper_results` run template  
**Date**: 2026-05-10  
**Prerequisites**: `CODE_STATUS.md`, `RESULT_LEVELS.md`, `DATA_ASSET_MANIFEST.md`, `docs/EVALUATOR_CONTRACT.md`, `CLOCK_MODEL_DECISION.md`, `BDS_FILTER_CONTRACT.md`, `docs/schemas/result_manifest.schema.json`, Round 00–02 audit reports, `data/paper_results/README.md`, `data/results/README_LEGACY_RESULTS.md`, `scripts_legacy/README.md`.

---

## 1. 本轮新增 / 修改文件清单

| path | action |
|------|--------|
| `scripts_paper/README.md` | created |
| `scripts_paper/S00_validate_paper_contracts.m` | created |
| `scripts_paper/S01_paper_run_template.m` | created |
| `data/paper_results/RUN_TEMPLATE/README.md` | created |
| `data/paper_results/README.md` | modified (入口、RUN_TEMPLATE、schema 路径、`latest.txt` 机器输入禁令) |
| `RESULT_LEVELS.md` | modified (+1 行 Round 03 入口路径) |
| `CODE_STATUS.md` | modified (+1 行指向 `scripts_paper`) |
| `docs/audits/ROUND03_PAPER_SKELETON_REPORT.md` | created (this file) |

---

## 2. `scripts_paper/` 文件清单

| file | role |
|------|------|
| `README.md` | 纪律与入口说明 |
| `S00_validate_paper_contracts.m` | 契约检查（无数值） |
| `S01_paper_run_template.m` | Run 目录模板（默认 NO-OP；可选 DRAFT manifest） |

---

## 3. `S00_validate_paper_contracts.m` 检查范围

- 必要文档 / schema / README 是否存在（`exist`/`isfile`）。  
- 扫描 `scripts_paper/*.m`（**排除自身**以避免自引用误报）中是否出现禁用子串：`latest.txt`、`data/results/latest` 路径变体。  
- 扫描是否出现明显的 `scripts_legacy` **执行/导入**模式（`run('scripts_legacy` / `addpath(genpath('scripts_legacy` 等启发式）。  
- **不**调用 `navperf` / `coverage` / `s03*` / `s08`–`s12`。  
- **不**读取 `.mat` 正文。

---

## 4. `S01_paper_run_template.m` 为什么不产生结果

- 默认仅校验 `PAPER_RUN_ID` 并 `fprintf` 未来路径，**立即 return**。  
- 未调用任何 `s03c` / `s03b` / `s08` / `s09` / `s10` / `s11` / `s12` 或 `navperf` / `coverage`。  
- 仅当 `PAPER_WRITE_TEMPLATE_MANIFEST=true` 时，才在 `data/paper_results/<run_id>/` 写入 **明确标注非结果** 的 `result_manifest.json`（`result_level=template_only`，`official_publication_grade=false`，`notes` 说明 not a result）。

---

## 5. `data/paper_results/RUN_TEMPLATE` 为什么不是结果

- 仅含 **README** 描述目标目录树，无 `result_manifest.json`、无数值、`source_data` 或图。  
- 文档声明 **RUN_TEMPLATE is not a result**；**official count 仍为 0**。

---

## 6. 未触碰核心算法包确认

未修改：`+navperf/`、`+coverage/`、`+orbit/`、`+rnfc/`、`+validate/`（无算法 diff）。

---

## 7. 未运行项目脚本确认

本轮 **未**执行 MATLAB（含 `S00_validate_paper_contracts` / `S01_paper_run_template`）；仅文件系统与文档更新。

---

## 8. 未生成数值结果或图确认

未生成 `.mat`、数值型 `.csv`、`paper_figures` 或真实 `figure_manifest`；未从 `data/results` 复制产物。

---

## 9. `latest.txt` 仍存在于非 `scripts_paper` 旧脚本中

**是**（与 Round 02 一致）：根目录 `s03*`、`s08`–`s12`、`s03b*`、`+io/create_experiment.m`、`tests/io_experiment_archive_test.m` 等仍含 `latest.txt` 引用。本轮 **未**修改这些脚本。

---

## 10. `scripts_paper` 是否包含 `latest.txt`

- **`*.m`（除 `S00_validate_paper_contracts.m` 自检逻辑字面量外）**：`S01` 等脚本 **不应** 含 `latest.txt` 子串；`S00` 自扫描时跳过自身。  
- **`README.md`**：纪律表中出现 `latest.txt` 字样属**文档禁令说明**，非机器读取路径。  
- **结论**：无 paper 代码路径依赖 `latest.txt` 作为输入。

---

## 11. 当前 official result count

**0**

---

## 12. Round 04 建议

1. 在 CI 或本地 hook 中 **可选**调用 `S00_validate_paper_contracts`（需 MATLAB 环境），作为 paper PR 的门禁。  
2. 为 `S01` 增加 **只创建空目录树** 的安全模式（单独 prompt 授权），仍不写数值。  
3. 将根目录 README「推荐运行顺序」旁注指向：`paper` 工作流请自 `scripts_paper` 开始（纯文档一句）。  
4. 规划 `data_asset_manifest.json` 的 JSON 草案（与 `DATA_ASSET_MANIFEST.md` 对齐）。  
5. 分批移除根脚本对 `latest.txt` 的机器回退（Round 02 已建议）。

---

**End of Round 03 paper skeleton. No evaluator changes. official_publication_grade count = 0.**
