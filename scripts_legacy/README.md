# scripts_legacy

本目录存放 **已从仓库根目录迁出** 的 MATLAB 脚本：它们仍保留完整内容供追溯与对照，但 **不应再作为未来论文流水线（paper pipeline）的默认入口**，除非经显式迁移、审计与 `RESULT_LEVELS.md` 中闸门对齐。

## 迁移记录（Round 01）

| 原路径 | 新路径 | 移动原因 | 未来是否可迁移 |
|--------|--------|----------|------------------|
| `s02_evaluate_coverage.m`（根目录） | `scripts_legacy/s02_evaluate_coverage.m` | 强依赖裸路径 `data/results/s01_rnfc_config_pool.mat` / `s02_coverage_candidates.mat`（Round 00 `PIPELINE_INTERFACE_AUDIT.md` §4、§11）；属 legacy residual。 | 可：在 Round 02+ 改为 `data/paper_results/<run_id>/` + manifest 后复制回根或改为 `scripts_paper/` 包装入口。 |
| `s03_evaluate_navperf.m`（根目录） | `scripts_legacy/s03_evaluate_navperf.m` | 依赖裸 `data/results/*.mat` + **synthetic GNSS** 链（Round 00 §4、§5）；与 BDS-only 论文链隔离。 | 可：仅作历史复现或教学；正式论文应使用 BDS 主线脚本。 |
| `s05_compare_with_walker.m`（根目录） | `scripts_legacy/s05_compare_with_walker.m` | 依赖裸 `data/results` + synthetic GNSS Walker 比较（Round 00 §4、§11）；不公平 BDS 官方叙事。 | 可：在统一 evaluator + 数据资产后重写包装为新脚本，不直接恢复根目录默认调用。 |

## 使用说明

- 若需在 MATLAB 中运行上述脚本，请手动 `cd` 到本目录或 `addpath('scripts_legacy')`，并自行承担路径与结果等级风险。
- **不得**将本目录脚本与 `official_publication_grade` 混用；见根目录 `RESULT_LEVELS.md`。
