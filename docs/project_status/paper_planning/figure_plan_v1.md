# 图表规划 v1

## 数据源映射

| 图编号 | 内容 | 数据源 | Phase |
|--------|------|--------|-------|
| Fig.1 | BDS-only vs hybrid PDOP 时序 | S04/S06 detailed_temporal | 4/6 |
| Fig.2 | 10 候选 PDOP mean 排序 | S06 campaign_summary | 6 |
| Fig.3 | 可见性结构对比 | S06 visibility_structure | 6 |
| Fig.4 | 6 时段增益热力图 | S06 detailed_temporal | 6 |
| Fig.5 | 早/晚通勤对比 | S05a/S06 | 5a/6 |
| Fig.6 | 49 格点增益地图 | S06 detailed_spatial | 6 |
| Fig.7 | 纬度带增益柱状图 | S06 detailed_spatial | 6 |
| Fig.8 | 条件增益曲线 ★ | S06 campaign_summary | 6 |
| Fig.9 | Ns=24 vs 48 | S07a scale_comparison | 7a |
| Fig.10 | 条件增益随规模变化 | S07a conditional_gain_by_scale | 7a |

## 表格规划

| 表编号 | 内容 | 数据源 |
|--------|------|--------|
| Tab.1 | 实验参数 | 所有 Phase |
| Tab.2 | 候选星座列表 | S06 |
| Tab.3 | 全局统计 | S06 campaign_summary |
| Tab.4 | 条件增益 | S06 |
| Tab.5 | 规模效应 | S07a |

## 核心图（论文贡献的视觉化）

★ **Fig.8（条件增益曲线）**是最重要的图：

- X 轴：LEO 可见星数（0, 1, 2, 3, 4+）
- Y 轴：PDOP 改善
- 两条线：Walker / RNFC
- 故事：RNFC 在 vis≥3 时显著优于 Walker
- 这张图如果在 Ns=48 下仍然成立 = 论文核心贡献

★ **Fig.3（可见性结构对比）**是支撑图：

- 解释为什么 RNFC 的 pct_ge3 > Walker
- 即「集中式覆盖」的可视化证据
