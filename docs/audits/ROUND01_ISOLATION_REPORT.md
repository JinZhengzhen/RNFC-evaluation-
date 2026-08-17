# ROUND01_ISOLATION_REPORT

**Round**: Round 01 — repository freeze + legacy / result-level isolation  
**Date**: 2026-05-10  
**Prerequisite**: `docs/audits/PIPELINE_INTERFACE_AUDIT.md` (Round 00), sections §4–§8, §10–§12 reviewed for rationale.

---

## 1. 本轮修改文件清单

| path | action |
|------|--------|
| `CODE_STATUS.md` | created |
| `RESULT_LEVELS.md` | created |
| `README.md` | modified (top Status / Safety Notice only) |
| `scripts_legacy/README.md` | created |
| `scripts_legacy/s02_evaluate_coverage.m` | moved from root (content unchanged) |
| `scripts_legacy/s03_evaluate_navperf.m` | moved from root (content unchanged) |
| `scripts_legacy/s05_compare_with_walker.m` | moved from root (content unchanged) |
| `data/results/README_LEGACY_RESULTS.md` | created |
| `data/paper_results/README.md` | created |
| `docs/audits/ROUND01_ISOLATION_REPORT.md` | created (this file) |

**未修改**：`+navperf/`、`+coverage/`、`+orbit/`、`+rnfc/`、`+validate/` 下任何 `.m` 文件（见 §4 自检）。

---

## 2. 移动文件清单

| 原路径 | 新路径 |
|--------|--------|
| `s02_evaluate_coverage.m` | `scripts_legacy/s02_evaluate_coverage.m` |
| `s03_evaluate_navperf.m` | `scripts_legacy/s03_evaluate_navperf.m` |
| `s05_compare_with_walker.m` | `scripts_legacy/s05_compare_with_walker.m` |

移动方式：`git mv`（保留历史，无内容编辑，无删除）。

---

## 3. 新增文档清单

- `CODE_STATUS.md` — Tier 2、official=0、路径纪律、`latest.txt` 与 `mode="official"` 说明。
- `RESULT_LEVELS.md` — 结果等级表与 `official_publication_grade` 最低要求 14 条。
- `scripts_legacy/README.md` — legacy 目录用途与三张表的迁移说明。
- `data/results/README_LEGACY_RESULTS.md` — `data/results` 非论文证据根、`latest.txt` 纪律。
- `data/paper_results/README.md` — 预留 paper run 目录约定（当前为空输出）。
- `docs/audits/ROUND01_ISOLATION_REPORT.md` — 本报告。

---

## 4. 未修改的核心算法包清单

以下包内 **无** 本轮 diff（仅列举 Round 00 划定的核心评价/轨道包）：

- `+navperf/`
- `+coverage/`
- `+orbit/`
- `+rnfc/`
- `+validate/`

---

## 5. 为什么 s02 / s03 / s05 被隔离

依据 `PIPELINE_INTERFACE_AUDIT.md` **§4 Dangerous Paths**、**§11 Migration Recommendations**：

- **s02**：默认读写裸 `data/results/s01_rnfc_config_pool.mat` 与 `s02_coverage_candidates.mat`（如 `s02_evaluate_coverage.m:13`、`159-164` 行号见 Round 00 审计），属于 legacy residual 路径污染风险。
- **s03**：synthetic GNSS + 裸 `data/results` 链，与 BDS-only 论文主线隔离要求冲突（审计 §4、§5）。
- **s05**：synthetic GNSS Walker 对照 + 裸 `data/results` 输入输出（审计 §4、§11），不应进入未来 paper pipeline 默认入口。

本轮 **仅移动 + 文档**，未改脚本正文。

---

## 6. 哪些 `latest.txt` 依赖仍然存在但未修

Round 00 §4 列出的根脚本行为 **未** 在本轮批量修改。已知仍包含 `latest.txt` 机器读取（`fileread` / 路径拼接）的示例包括但不限于：

- `s03c_bds3_walker_phase_lock_scan.m`
- `s03c_bds3_phase_lock_scan.m`
- `s08_cost_performance_curve.m`
- `s09_environmental_performance_eval.m`
- `s10_periodic_peak_timeseries.m`
- `s11_service_focus_diagnostics.m`
- `s12_commute_stability_optimize.m`
- `s03b_bds3_augmentation_eval.m`
- `s03b_bds3_augmentation.m`
- `s03d_global_metric_maps.m`
- `s03a_standalone_scan.m`

**Round 01 纪律**：`latest.txt` **不得**继续被正当化为 paper pipeline 的机器输入；后续 Round 02+ 逐项改为显式 `run_id` / 环境变量。

---

## 7. 哪些 `data/results/experiments` 依赖仍然存在但未修

- `+io/create_experiment.m` 仍将默认根设为 `data/results/experiments`（Round 00 已记）。
- `s01_enumerate_rnfc.m`、`s03*`、`s08`–`s12` 等仍围绕 `data/results/experiments/<id>/` 布局写入——**本轮未迁移历史 `.mat`**，仅增加 `data/results/README_LEGACY_RESULTS.md` 警告与 `data/paper_results/README.md` 预留说明。

---

## 8. S12 为什么仍不能用于正式比较

依据 Round 00 **§5 Placeholder**、**§6 Evaluator Consistency**、**§10 Cross-cutting Risks**：

- `mean_gain` / `tail_gain` 等仍为 **NaN 占位**，且 RNFC 侧有 RAAN/M 扫描而 Walker 侧无对称设计。
- `local_access` 关闭 `store_sat_ecef`，**未**走 `navperf.dop_timeseries` 主评价链。
- 公平性修复被明确推迟到 **Round 05+**（本轮禁止修改评分与公平性实现）。

---

## 9. 当前 official result count

**0**（`official_publication_grade` 与 `publication_grade=true` 均未成立）。

---

## 10. 下一轮 Round 02 建议

1. **数据资产清单**：建立 `DATA_ASSET_MANIFEST` 草案与 BRDM 文件 ID 规则（与 `RESULT_LEVELS.md` 第 7 条对齐）。  
2. **clock_model 冻结文档**：在配置层记录 RNFC/Walker 共用的 `clock_per_system` 策略，不写回 evaluator 代码除非有迁移计划。  
3. **`latest.txt` 退役计划**：按脚本优先级（s03c / s08–s12 / s03b）分批改为强制 `*_EXPERIMENT_ID`，并保留人读 README 指针。  
4. **论文目录脚手架**：在 Round 03 授权下创建 `scripts_paper/` 与最小 `result_manifest.json` schema，仍不向 `data/results` 写入新权威结果。

---

**End of Round 01 isolation report. Core evaluator packages unchanged. official_publication_grade count = 0.**
