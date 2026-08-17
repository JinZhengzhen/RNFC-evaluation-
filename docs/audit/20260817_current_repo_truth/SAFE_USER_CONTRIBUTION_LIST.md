# SAFE_USER_CONTRIBUTION_LIST

规则：Design Concept 中已确定的思想不写成用户原创提出；属于后续新增工程能力时写“在初始代码基础上新增/扩展”；属于审计过程中识别的问题写“在迭代和审计过程中识别出”。以下每条均有源码/commit/结果文件证据。

## A. 可安全表述的贡献

1. 根据既定 Design Concept，完成 RGT 可调族的工程实现与可行性验证（rgt_lattice、S09A/S09B、多族候选）。
2. 在初始代码基础上新增真实 BDS-3 BRDM 数据链（14 天连续广播星历、PRN/健康/轨道分类过滤、BDS 广播位置解算）。
3. 在初始代码基础上新增 BDS-only、RNFC+BDS、Walker+BDS 三路评估链，并完成 CCEC 走廊 240 候选混合评估。
4. 在初始代码基础上新增 CCEC 沿海走廊区域与配置，替代单一小区域作为论文主场景。
5. 在初始代码基础上新增 urban blockage 环境链与高仰角 LEO 可见性指标（>45/60°）。
6. 在初始代码基础上新增 BDS 感知相位锁定与全局 RAAN/M 偏移扫描（RNFC 与 Walker 同口径）。
7. 在初始代码基础上新增服务重心/焦点诊断与通勤窗口稳定性组件（正式结论仍受 S12 smoke scaffold 边界约束）。
8. 在初始代码基础上新增 LCC 生命周期成本代理模型（明确为 proxy/BOE 口径，非商业报价）。
9. 在初始代码基础上建立论文向工作流：scripts_paper 入口、run registry、result manifest、实验归档、S00 契约门。
10. 在初始代码基础上实现 7 天周期正式运行（覆盖 89/6 一个重复周期），并完成 14 天与 7 天稳定性对比分析。
11. 在初始代码基础上新增显著性统计与效应量分析（Wilcoxon p、median ratio、effect size、degradation ratio）。
12. 在初始代码基础上组装 paper package：数字冻结、5 张 LaTeX 表、证据链、审计报告、提交清单与写作白名单。
13. 在初始代码基础上建立风险登记、append-only ledger、项目状态与贡献台账等证据治理机制。
14. 在迭代和审计过程中识别并修正 F0/F1 混用错误，建立 4.13%（all-window）与 6.71%（evening）不得互换的写作规则。
15. 在迭代和审计过程中识别 BRDM 隐式选择（max(datenum)）与 last_run.txt 移动指针风险，并列入开放风险登记。

## B. 归属边界（不可倒推的既有能力）

- RNFC 理论与候选枚举、RGT 89/6、J2 平均预报、ECI/ECEF、coverage/access、MRT/ART、PDOP/HDOP/VDOP、晨/晚窗口、NSGA-II、Walker delta 对照、自动 PDF 图、STK/GMAT 导出：这些在 commit 5fa9074 已存在，不能表述为用户从零新增。
- YUMA 解析器签名（含 BDS 标签）在初始仓库已存在，不能表述为“用户首次提出 BDS 接入”；可表述为“完成真实 BRDM 数据链的工程实现与验证”。
- 7d/14d 周期仅作为 YAML 数值在初始仓库出现；可表述为“把配置值实现为可运行的正式周期”，不能表述为“初始仓库已能跑 7d/14d”。
- Design Concept 文档（课题、设计思路与架构）由用户引入项目库；实现动作按“根据既定 Design Concept 完成工程实现”表述。

## C. 当前证据成熟度一览

| 类别 | 成熟度 |
|------|--------|
| BDS 混合评估、CCEC、urban blockage、高仰角、峰值窗、统计、cost proxy | 有源码 + 历史 run manifest + paper package 封存数字；未在本轮重跑 MATLAB |
| RGT lattice、focus、commute、TOE、multiday BRDM、SP3 真值 | 组件与测试存在；commute/TOE/multiday/SP3 未接入正式主链 |
| 7d 权威 run | 四项权威 run 均为 cycle_7d（1008 epochs） |
| 14d | 仅 D1 稳定性对比分析，无正式权威 run |
| WLS/HPE/VPE、held-out、出版级 | 无实现或无一致口径，不应进入贡献清单 |