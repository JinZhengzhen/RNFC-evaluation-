# RNFC 通勤稳定性优化工具使用教程

本文档面向科研团队，说明本阶段新增的通勤稳定性优化基础设施。当前代码只提供可解耦工具和 smoke 级骨架，不直接启动正式 7 天或 14 天大规模仿真。

## 1. 为什么本阶段不直接跑训练

RNFC 的难点不是单次仿真能不能跑通，而是服务重心会随 RGT 周期和绝对相位漂移。如果直接全量训练，容易得到一个局部看起来 PDOP 不错、但早晚高峰窗口不稳定的构型。

因此本阶段先补齐三类基础能力：

- RGT-高度候选自动生成；
- 全局空间相位偏移；
- 星下点轨迹、服务重心和高峰窗口稳定性诊断。

这些工具完成后，正式优化可以更清楚地回答：RNFC 是否稳定服务中国沿海走廊，是否以更低成本接近 Walker-LowCost。

## 2. RGT lattice 怎么理解

当前 RNFC/RGT 框架中，轨道高度不作为任意连续变量直接调整，而是通过 RGT 整数参数 `Np/Nd` 决定：

```text
Np/Nd -> orbit.rgt_semi_major_axis -> altitude
```

这样做的好处是保持重复地面轨迹理论基础。新增函数：

```matlab
T = orbit.rgt_lattice();
```

默认搜索：

```text
Nd = 1:6
altitude = 300-1500 km
inclination = 80 deg
ecc = 0.001
argp = 0 deg
```

输出字段包括：

```text
Np, Nd, semi_major_axis_m, altitude_km,
repeat_days, orbital_period_min, orbits_per_day,
inclination_deg, ecc, argp_deg,
valid, reject_reason
```

科研解释：

- `Nd=1` 表示每日重复，是最接近早晚高峰稳定服务的 RGT 家族；
- `[89,6]` 是参考论文基准，但不一定是面向 CCEC 的工程最优；
- RGT lattice 可以让高度和周期一起进入设计空间，而不破坏 RNFC 理论结构。

## 3. 为什么使用全局相位偏移

只扫 `epoch_shift` 主要是在时间上平移星座，不能充分控制服务条带落在哪个经度。新增：

```matlab
c2 = constellation.apply_global_offsets(c, RAAN_global_offset_deg, M_global_offset_deg);
```

两个变量含义：

- `RAAN_global_offset_deg`：整体旋转轨道面，控制服务条带经度；
- `M_global_offset_deg`：整体沿轨道平移，控制服务脉冲与早晚高峰对齐。

这个函数不改变 RNFC 的相对构型，只改变绝对空间相位。Walker 也可以使用同一个函数，因此比较口径公平。

## 4. 服务重心、星下点轨迹和热力图

新增 `+focus/` 包：

```matlab
tracks = focus.subsatellite_tracks(constellation, t_arr);
centroid = focus.service_centroid(grid, weights, t_arr);
metrics = focus.focus_metrics(centroid, region, events);
heat = focus.focus_density(grid, weights, events);
```

各图含义：

- 星下点轨迹：看 LEO 地面轨迹是否扫过 CCEC 条带；
- 服务重心轨迹：用可见 LEO 或 PDOP 改善作为权重，看实际服务重点在哪里；
- 服务重点热力图：看服务能量是否集中在目标区域；
- 高峰窗口指标：看每个早晚高峰窗口的服务重心是否稳定。

注意：星下点轨迹只是几何直观，不能单独证明导航增强。服务重心和高峰窗口稳定性才是后续优化目标。

## 5. S11 服务重心诊断

S11 读取已有 phase-lock 文件，生成诊断图和 source data，不进行优化。

快速运行：

```matlab
setup_paths
setenv('S11_EXPERIMENT_ID','codex_s08_rgt_ccec_smoke')
setenv('S11_QUICK','true')
setenv('S11_NS_SWEEP','20')
setenv('S11_NPND_SWEEP','15/1')
s11_service_focus_diagnostics
```

常用环境变量：

```text
S11_EXPERIMENT_ID
S11_CONFIG=configs/ccec_dualpeak.yaml
S11_REGION=China_Coastal_Corridor
S11_DURATION_DAYS=1
S11_DT_MIN=30
S11_GRID_DEG=0.7
S11_NS_SWEEP
S11_NPND_SWEEP
S11_QUICK=true|false
```

输出：

```text
s11/service_focus_tracks_*.csv
s11/service_centroid_*.csv
s11/service_focus_metrics_*.csv
source_data/fig11_*.csv
paper_figures/fig11_*.pdf/png
```

这些图可以用于讨论 RNFC 是否真的把服务重点放在 CCEC，但 smoke 输出不能作为论文正式结论。

## 6. S12 通勤稳定性优化骨架

S12 是 smoke 级优化框架，只用于验证数据流和指标定义，不跑正式训练。

快速运行：

```matlab
setup_paths
setenv('S12_EXPERIMENT_ID','codex_s08_rgt_ccec_smoke')
setenv('S12_SOURCE_EXPERIMENT_ID','codex_s08_rgt_ccec_smoke')
setenv('S12_QUICK','true')
setenv('S12_NS_SWEEP','20')
s12_commute_stability_optimize
```

常用环境变量：

```text
S12_EXPERIMENT_ID
S12_CONFIG=configs/ccec_dualpeak.yaml
S12_SOURCE_EXPERIMENT_ID
S12_NS_SWEEP=20
S12_ND_RANGE=1:6
S12_MAX_RGT=3
S12_MAX_CONFIGS=2
S12_RAAN_STEP_DEG=90
S12_M_STEP_DEG=90
S12_DURATION_DAYS=1
S12_DT_MIN=30
S12_GRID_DEG=0.7
S12_QUICK=true|false
```

输出：

```text
s12/rgt_lattice_audit.csv
s12/commute_phase_scan_smoke.csv
s12/best_commute_stable_RNFC_smoke.mat
s12/best_commute_stable_Walker_smoke.mat
source_data/table_s12_rgt_lattice_audit.csv
source_data/table_s12_commute_phase_scan_smoke.csv
```

S12 预留正式评分：

```text
score_commute =
    0.30 * mean_gain
  + 0.20 * tail_gain
  - 0.20 * gain_stability
  - 0.10 * morning_evening_gap
  + 0.10 * focus_hit_rate
  - 0.05 * normalized_focus_distance
  + 0.05 * visible_LEO_elev45_mean
```

当前 smoke 版本只验证相位扫描和服务重心数据流，不计算正式 BDS 增强收益。

## 7. 从 smoke 到正式运行

建议顺序：

1. S12 smoke：确认 RGT lattice、相位偏移和服务重心指标可运行；
2. S11 smoke：检查星下点轨迹和服务重心图；
3. 7d pilot：对候选 RGT/RNFC 做小规模高峰稳定性筛选；
4. 14d official：只对入围构型跑正式 BDS-3 增强与成本-性能评估。

正式论文结论必须来自 14d official 或明确标注为 pilot/sensitivity。

## 8. 可以给导师看的输出

适合讨论：

- `rgt_lattice_audit.csv`：说明高度和 RGT 周期候选；
- `fig11_subsatellite_tracks`：说明 RNFC/Walker 星下点轨迹差异；
- `fig11_service_centroid`：说明服务重点是否落在 CCEC；
- `fig11_service_focus_heatmap`：说明服务能量是否集中；
- `commute_phase_scan_smoke.csv`：说明未来优化指标结构。

不能作为正式结论：

- 1d smoke 图；
- 只基于可见 LEO 的 smoke score；
- 没有真实 BDS-3 DOP 的 S12 smoke 排名；
- 没有 14d 复核的候选优劣判断。
