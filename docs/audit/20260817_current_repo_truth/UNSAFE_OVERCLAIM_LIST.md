# UNSAFE_OVERCLAIM_LIST

规则：以下表述当前没有足够证据支持，或与仓库内记录直接冲突。汇报、论文或对外材料中应避免。

## 1. 从零建立整个 MATLAB 平台
- 事实：commit 5fa9074 已包含完整 s01-s05 主链、10 个包、56 个测试、PDF 导出与 STK/GMAT 导出。
- 安全表述：在初始代码基础上新增/扩展 BDS、CCEC、成本、治理等能力。

## 2. 用户首次提出/实现 BDS-3 接入
- 事实：初始仓库已有可解析 BDS 标签的 YUMA 解析器签名；真实 BRDM 数据链是后续新增。
- 安全表述：完成真实 BDS-3 BRDM 数据链的工程实现与验证。

## 3. CCEC、urban blockage、cost/LCC、focus/commute 属于用户原创思想
- 事实：这些思想已在 Design Concept（5ca61ed）中写明。
- 安全表述：根据既定 Design Concept，完成对应工程实现/扩展/验证。

## 4. WLS/HPE/VPE 定位精度链已实现
- 事实：源码中无 WLS/HPE/VPE 位置解算器；仅有 DOP 最小二乘标记（navperf_dop_v1_lsq 字样）与 DOP 求逆。
- 正确口径：当前能力为 DOP/几何评估，不包含加权最小二乘定位精度或水平/垂直定位误差输出。

## 5. held-out 验证已完成
- 事实：全仓无 held-out/holdout/train-test split 机制或实验。
- 正确口径：不存在 held-out 验证，不应声称。

## 6. SP3 已用于正式评估链验证 BDS 广播星历
- 事实：14 天 SP3 资产与独立真值测试存在，但 S09C 正式评估未接入 SP3（R0 审计 R8 GREEN）。
- 正确口径：SP3 独立真值测试已建立，正式评估链接入仍待完成。

## 7. 正式实验已使用 multiday BRDM 与逐历元 TOE 选择
- 事实：load_multiday_brdm 与 select_ephemeris_by_toe 已实现并有测试，但 S09C 仍用单文件 BRDM 与 select_unique_almanac_records（RISK-R0-EPH-003/004 OPEN）。
- 正确口径：组件已实现，正式主链接线未完成。

## 8. 已完成正式 14 天实验
- 事实：四项权威 run 全部为 cycle_7d；14 天仅作为 D1 稳定性对比分析。
- 正确口径：完成 7 天正式周期；14 天完成稳定性对比分析，尚未成为权威实验。

## 9. 已有官方出版级结果 / 论文可直接投稿
- 事实：paper_numbers_final.json 标记 abstract_ready=true，但 run manifest 均为 publication_grade=false，RESULT_LEVELS 记 official publication-grade result count=0；封存层与“新跑出版级 run”是两回事。
- 正确口径：已形成封存数字包与写作白名单；出版级口径需按文档边界明示。

## 10. 4.13% 与 6.71% 可互换
- 事实：4.13% 为 all-window/all-pass el30，6.71% 为 evening el30，属永久禁止互换项。
- 正确口径：分别引用并注明窗口。

## 11. Walker F1 结果可推广到全部 Walker 配置
- 事实：91.9% / 6.03× / 3.91pp 为 F1-only 口径；全 Walker 为 1.53× 等其他值。
- 正确口径：明确 F0/F1 与 all/F1-only 分层。

## 12. 成本值可表述为商业报价或最终采购价
- 事实：成本为 LCC/BOE/proxy 口径（123.51 / 116.10 MUSD 等）。
- 正确口径：明确为早期生命周期成本代理估计。

## 13. 治理与开放风险已全部闭环
- 事实：BRDM 隐式选择、last_run.txt 移动指针、multiday/TOE 未接线、SP3 未接入均为 OPEN 风险。
- 正确口径：风险已登记，闭环未完成。