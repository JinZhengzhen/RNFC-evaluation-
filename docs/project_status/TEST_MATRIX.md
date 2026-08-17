# 测试矩阵（与仓库实际文件对齐）

**更新日期**：2026-05-19（V29 alignment）

## 测试文件清单（V29 新增门禁 / Phase 9 合约）

| 文件名 | 说明 |
|--------|------|
| `paper_manifest_guard_test` | official/publication_grade/engineering 门禁 |
| `paper_result_level_guard_test` | design_only / geometry_only / engineering_prep 通过 |
| `paper_s09a_provenance_test` | S09A 无 BRDM/DOP 语义 |
| `paper_s09b_design_matrix_contract_test` | 设计矩阵治理字段、无 DOP 列 |
| `paper_s09c0_materialization_contract_test` | job 表字段、默认 geometry_only |
| `paper_s09c1_family_balance_test` | 家族平衡与 imbalance 门槛 |
| `paper_s08_data_readiness_test` | S08a engineering_prep / sha256 |
| `paper_bds_broadcast_truth_validation_test` | 无 fixture 时 Incomplete |
| `paper_s09a2_geometry_prescreen_test` | S09A2 geometry-only 预筛（smoke 8 jobs） |

## 测试文件清单（核心 paper 套件，节选）

| # | 文件名 | 类别 | 函数数 | 说明 |
|---|--------|------|--------|------|
| 1 | `paper_gate_forbidden_paths_test` | 门禁 | 5 | S01 禁路径与 schema |
| 2 | `paper_manifest_schema_test` | 契约 | 1 | manifest 字段完整性 |
| 3 | `paper_result_level_policy_test` | 契约 | 4 | result_level 合规 |
| 4 | `paper_data_asset_level_test` | 契约 | 1 | 数据资产 ID 一致 |
| 5 | `paper_clock_model_contract_test` | 契约 | 3 | 钟差模型一致 |
| 6 | `paper_walker_fairness_contract_test` | 契约 | 1 | Walker 基线合规 |
| 7 | `paper_assert_fairness_test` | 公平性 | 5 | 公平性断言逻辑 |
| 8 | `paper_write_manifest_test` | 工具 | 2 | manifest 写入 |
| 9 | `paper_rnfc_walker_smoke_test` | 链路 | 3 | RNFC/Walker smoke |
| 10 | `paper_s03b_leo_pilot_test` | 链路 | 3 | 多候选 smoke |
| 11 | `paper_s04_leo_signal_test` | 链路 | 3 | LEO 信号 |
| 12 | `paper_s05a_temporal_test` | 链路 | 4 | 时段分析 |
| 13 | `paper_s05b_expanded_test` | 链路 | 5 | 扩展候选 |
| 14 | `paper_s06_campaign_test` | 链路 | 7 | 全面诊断 |
| 15 | `paper_independent_verification_test` | 独立验证 | 7 | 手算交叉验证 |
| 16 | `paper_fairness_anti_spoof_test` | 反欺骗 | 9 | 公平性 + Phase 7c 几何反欺骗 |
| 17 | `paper_s07a_scale_test` | 规模 | 7 | 规模效应验证 |

**总计**：70 个测试函数（预期 68 pass + 2 design-skip）

注：`paper_s07a_scale_test` 中 2 项在 quick 模式下为 Incomplete（仅 full 归档检查）。

## 运行

```matlab
cd('<repo_root>');
runtests('tests/run_paper_tests.m');
```

或：

```matlab
results = runtests('tests/paper_*_test.m');
```
