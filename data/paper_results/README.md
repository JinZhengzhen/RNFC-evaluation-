# Paper Results Archive

## Canonical Runs

| run_id | 脚本 | 时间网格 | 说明 |
|--------|------|---------|------|
| `20260517T_phase65f_s04_full` | S04 | 144 × 10min | 早期 LEO 信号发现 |
| `20260517T_phase65f_s06_full` | S06 | 288 × 5min | **主 canonical**，10候选全面PK |
| `20260517T_phase7a_s07a_full` | S07a | 288 × 5min | 规模验证（Ns=24/48）；**Ns=48 为 Phase 7a，非 Phase 7.8 修复后证据** |
| `verify_s06_20260518T104415` | S06 verify | — | Phase 7.8 修复后独立验证 run |
| `20260518T155127Z_phase9a_rgt_lattice` | S09A | — | design_only：RGT 格点可行性（无 BRDM/DOP） |
| `20260518T160004Z_phase9b_design_matrix` | S09B | — | design_only：设计矩阵（无 DOP 列） |
| `20260518T161412Z_phase9c0_candidate_materialization` | S09C0 | — | 候选物化 |
| `20260519T104943Z_phase9c1_geometry_focus_smoke` | S09C1 | — | geometry_only；旧 run 家族失衡，勿作公平比较 |

## 重要说明

### 时间网格差异
S04 使用 144 步 × 10 分钟采样，S06/S07a 使用 288 步 × 5 分钟采样。
因此 S04 与 S06 的 PDOP 均值存在约 0.02 的系统差异，这不是计算错误。

**跨 Phase 比较 PDOP 绝对值时，以 S06/S07a（288×5min）为准。**

### result_level
归档 `result_level` 多为 `pilot_diagnostic`、`design_only` 或 `geometry_only`。
**official publication-grade result count = 0**。不得引用为 official 或 publication_grade 结论。
Phase 9C1 若 `imbalance_ratio > 2`，不得用于 RNFC vs Walker 家族比较。

### 非 canonical 目录
以 `unittest_` 或 `debug_` 开头的目录为调试产物，不用于科学结论。

---

## 目录约定

每个 **`run_id`** 独占子目录：`data/paper_results/<run_id>/`。

**入口**：论文向 MATLAB 工作流自 **`scripts_paper/`** 进入（见 `scripts_paper/README.md`）。

**结构模板**：`RUN_TEMPLATE/README.md` 描述目标目录树，**不是**真实 run 产物。

## 当前状态

- **official publication-grade result count = 0**（见 `CODE_STATUS.md`、`docs/RESULT_LEVELS.md`）。

## 纪律

- 不得将 `data/results/` 或 **`latest.txt`** 作为机器输入隐式解析。
- 不得在未满足 `docs/RESULT_LEVELS.md` 闸门时标为 **official_publication_grade**。
