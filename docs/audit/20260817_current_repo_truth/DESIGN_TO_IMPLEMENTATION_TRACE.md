# DESIGN_TO_IMPLEMENTATION_TRACE

追溯对象：Design Concept（commit 5ca61ed 快照，含后续边界说明）
当前实现：HEAD 459913b（源码、数据、paper package 与治理文件）
原则：Design Concept 中已确定的思想不写成用户原创提出；实现贡献按“根据既定 Design Concept，完成工程实现/扩展/验证”表述。

## 1. 设计要素 -> 当前实现状态

| 设计要素（Design Concept） | 当前实现证据 | 状态 | 成熟度 |
|---------------------------|--------------|------|--------|
| 核心科学问题：沿海走廊晨/晚高峰内，RGT 可调 RNFC 能否以更低 LCC 接近 Walker-LowCost 的 BDS-3 增强收益，或在城市遮挡/高仰角/tail-risk 上体现条件优势 | 240 候选×BDS 混合 run、peak_window_summary、cost_performance、degrad/ratio、Wilcoxon、TCF、leo_vis 均落地 | 已实现并有封存数字 | paper package 封存层；尚未达到“官方出版级”口径 |
| RGT 可调：Np/Nd 族 [15,1]...[89,6]，gcd 过滤与 LEO 高度约束 | +orbit/rgt_lattice.m；S09A_rgt_lattice_feasibility.m；S09B_design_matrix_builder.m；tests/orbit_rgt_lattice_test.m | 已实现 | 组件/测试就绪 |
| 主区 CCEC：沿海条带走廊，替代单一 GBA 小区域 | coverage.load_region 支持 CCEC；configs/ccec_dualpeak.yaml、ccec_grid.yaml；v29_s09c_ccec_20260523T121715Z（ccec_poly, 32pts） | 已实现并跑过 | 权威 run 之一 |
| normal 与 urban_blockage 两套独立环境链（30/40/50°） | scripts_paper/S09C_urban_blockage.m；s09_environmental_performance_eval.m；v29 run urban_blockage/ 产物 | 已实现 | 结果文件在案；口径独立 |
| 统一指标：可见星数均值/p05、>45/60° 高仰角 LEO、PDOP median/p95/p99、HDOP/VDOP、availability/outage、dPDOP | campaign_summary.json metrics 字段（leo_vis_above_45/60、PDOP_p95/p99、outage_rate 等） | 已实现 | run 级指标落地 |
| 高峰窗统计口径：北京时 [07,09] / [17,19] | +navperf/compute_peak_window_metrics.m；S09C peak_cfg；peak_window_summary.csv | 已实现 | 封存数字（4.13% / 6.71% 区分） |
| 周期三档：debug_48h / cycle_7d / target_14d | S09C local_build_time_vector（288/1008/2016 epochs）；四项权威 run 均为 cycle_7d；S09D_temporal_stability_d1.m 做 target_14d vs cycle_7d | 已实现；14d 为稳定性分析而非正式权威 run | 7d=权威；14d=pilot/稳定性 |
| LCC 成本模型：space/launch/deployment/operations/replenishment + BOE + USD_2026 区间 | +cost/load_model.m、estimate_lcc.m；configs/cost_model.yaml；s08_cost_performance_curve.m；S09D_cost_proxy_d2.m | 已实现 | cost proxy 口径，非报价 |
| Walker 对照分层：Free / LowCost / SamePlane | v29 run 的 WLC 候选；scripts_paper/paper_utils/assert_fairness.m；tests/paper_fairness_anti_spoof_test.m、paper_walker_fairness_contract_test.m | 已实现 | 契约+测试就绪 |
| BDS 感知相位锁定：RNFC 与 Walker 同口径相位扫描 | s03c_bds3_phase_lock_scan.m；s03c_bds3_walker_phase_lock_scan.m；s03c_peak_phase_lock_scan.m | 已实现 | 工程脚本就绪 |
| 全局 RAAN/M 偏移工具 | +constellation/apply_global_offsets.m；tests/constellation_apply_global_offsets_test.m | 已实现 | 组件+测试 |
| 服务重心/焦点/星下点与窗口间稳定性 | +focus/*；+commute/*；s11_service_focus_diagnostics.m；s12_commute_stability_optimize.m | 已实现；S12 明确为 smoke scaffold | 诊断组件就绪；正式结论不依赖 S12 |
| 未来子区域（GBA、长三角、京津冀等） | 保留 GBA 区域与 config；当前权威实验以 CCEC/沿海为主 | 部分实现 | 未作为正式主场景 |
| 论文解释规则：条件优势而非全面优于 Walker | WRITING_SOURCE_OF_TRUTH 第 10 条；evidence_chain 口径 | 已实现 | 封存层写入规则 |
| 未来论文入口：scripts_paper 为唯一候选入口 | scripts_paper/README.md；S00_validate_paper_contracts.m；S01_paper_dry_run.m | 已实现 | 政策+门禁 |

## 2. 关键实现事件（按 commit）

| Commit | 事件 | 对应设计要素 |
|-------|------|-------------|
| 5ca61ed | 加入 Design Concept 文档 | 设计思想落地为项目文档 |
| cfc8d5f | 第一个大型工程实现提交：+focus/+commute/+cost/+constellation、rgt_lattice、BRDM 单日数据、s03a-s03d、s07-s12、实验归档 io.create_experiment、测试补全 | RGT 可调、BDS 链、CCEC、成本、焦点/通勤、归档 |
| 099bfb1..d82c8a4 | 论文向管线与 CCEC DOP 主链：S00-S09D、manifest、peak metrics、ranking | 论文工作流、高峰窗、BDS 混合评估 |
| 59c76b6 | 封存数字快照：number log、F1-only 统计、4.13/6.71、1.53× 验证 | 统计与数字固化 |
| a0a232c | paper package 组装：5 张 LaTeX 表、evidence chain、checklist、paper_numbers_final.json | 论文数字包 |
| e41d927 / 0683c3f / 459913b | 审计修正（表格标签、字段、provenance）、写作 source-of-truth 封存、数据边界记录 | 治理与写作边界 |

## 3. 未完成/待接线（如实登记）

- multiday BRDM 加载器与 TOE 选择器已实现并通过测试，但 S09C 正式评估仍使用单文件 BRDM 与 select_unique_almanac_records：RISK-R0-EPH-003/004 OPEN。
- SP3 独立真值资产与测试存在，但未接入 S09C 正式评估链（R0 审计 R8 GREEN）。
- 14d 周期仅出现在 D1 稳定性对比；四项权威 run 全部为 cycle_7d。
- WLS/HPE/VPE 定位精度链不存在；held-out 验证不存在。
- 出版级口径：paper package 封存层存在，但 run manifest 均记 publication_grade=false；RESULT_LEVELS 仍记 official publication-grade result count=0。