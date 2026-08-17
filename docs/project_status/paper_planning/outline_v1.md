# 论文框架 v1（pilot_diagnostic 级，非终稿）

## 暂定标题

LEO Constellation Design for GNSS Enhancement:
A Comparative Study of Walker-δ and RNFC Configurations

## 摘要占位

[待 official 阶段填写]

## 1. Introduction

- GNSS 定位精度提升需求
- LEO 增强概念（已有文献综述）
- Walker vs RNFC 对比的研究空缺
- 本文贡献（3 点）

## 2. Methodology

### 2.1 Problem Formulation

- LEO 增强 GNSS 的 DOP 改善问题
- 公平比较框架（同 Ns, 同 h, 同 grid, 同 BRDM, 同 evaluator）

### 2.2 RNFC Constellation Theory

- 定义（Ns, Np, Nd, NOmega, Fn, Fd, Fh, necklace, k_shift）
- RGT 条件
- 枚举算法
- 与 Walker-δ 的结构差异

### 2.3 Walker-δ Constellation

- 定义（Ns, P, F, i）
- 标准构型

### 2.4 DOP Evaluator

- H 矩阵构建
- per_system clock model
- PDOP 计算
- BDS 基线整合

### 2.5 Fairness Framework

- assert_fairness 机制
- 共用条件约束
- 双路独立构建（`build_fairness_config_pair`）

### 2.6 Evaluation Metrics

- PDOP mean / improvement %
- 有增益历元 %
- 可见性结构（pct_ge1/ge2/ge3/ge4）
- 条件增益
- 分时段 / 分空间

## 3. Experimental Setup

### 3.1 BDS Baseline

- BRDM 数据源
- 30 颗 BDS 卫星
- 中国区域格点
- [表格：实验参数]

### 3.2 LEO Constellation Parameters

- RGT: Np=14, Nd=1, h≈859km, i=55°
- Ns: 24, 48
- [表格：候选列表]

### 3.3 Evaluation Grid

- 7×7=49 格点，lat 18-50°N, lon 95-125°E
- 288 历元 × 5 min = 24h 覆盖

## 4. Results

### 4.1 Ns=24 Comparative Study

- [图 1] BDS-only vs hybrid PDOP 时间序列
- [图 2] 10 候选 PDOP mean 排序柱状图
- [图 3] 可见性结构对比（Walker 分散 vs RNFC 集中）
- [表格] 全局统计

### 4.2 Temporal Analysis

- [图 4] 6 时段增益热力图
- [图 5] RNFC 晚通勤 vs 早通勤对比

### 4.3 Spatial Analysis

- [图 6] 49 格点增益地图
- [图 7] 纬度带增益柱状图

### 4.4 Conditional Gain Analysis

- [图 8] 增益 vs LEO 可见星数（核心图）
- [表格] vis=0/≥1/≥2/≥3 条件增益

### 4.5 Scale Effect (Ns=48)

- [图 9] Ns=24 vs Ns=48 改善对比
- [图 10] 条件增益随规模变化
- [表格] 规模效应数据

## 5. Discussion

### 5.1 为什么 RNFC 优于 Walker？

- 集中式覆盖假说
- 多星同现与几何增益的关系
- [待 official 阶段完善]

### 5.2 时段不对称性解释

- RNFC 相位分布与地面轨迹
- [待物理分析]

### 5.3 工程启示

- 对 LEO 星座设计的指导
- 需要多少颗 LEO 才有意义？
- [待 Ns 扫描完成]

### 5.4 局限性

- 单日数据
- 固定倾角
- 未考虑信号传播误差

## 6. Conclusion

[待 official 阶段填写]

## References

[待完善]
