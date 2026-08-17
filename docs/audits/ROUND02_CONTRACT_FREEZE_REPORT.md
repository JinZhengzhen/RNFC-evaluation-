# ROUND02_CONTRACT_FREEZE_REPORT

**Round**: Round 02 — data asset / clock model / evaluator version **documentation freeze**  
**Date**: 2026-05-10  
**Prerequisites read**: `CODE_STATUS.md`, `RESULT_LEVELS.md`, `README.md` (Status block), `data/results/README_LEGACY_RESULTS.md`, `data/paper_results/README.md`, `PIPELINE_INTERFACE_AUDIT.md` §6–§8 / §10–§12, `ROUND01_ISOLATION_REPORT.md`.

---

## 1. 本轮新增 / 修改文件清单

| path | action |
|------|--------|
| `DATA_ASSET_MANIFEST.md` | created |
| `docs/EVALUATOR_CONTRACT.md` | created |
| `CLOCK_MODEL_DECISION.md` | created |
| `BDS_FILTER_CONTRACT.md` | created |
| `docs/schemas/result_manifest.schema.json` | created |
| `docs/audits/ROUND02_CONTRACT_FREEZE_REPORT.md` | created (this file) |
| `RESULT_LEVELS.md` | modified (小幅补充 contract 引用；更新 official 计数句至 Round 02) |

---

## 2. 未触碰核心算法包确认

以下路径 **无** `git diff` 变更：

- `+navperf/`
- `+coverage/`
- `+orbit/`
- `+rnfc/`
- `+validate/`

---

## 3. 未运行项目脚本确认

未执行 MATLAB、`run_all_tests`、或项目内数值实验脚本。

---

## 4. 未生成结果确认

未生成新的 `.mat`、数值型 `.csv`、或论文图文件；`data/paper_results/` 仍仅含既有 `README.md` 与本 schema 引用链（schema 在 `docs/schemas/`，非结果）。

---

## 5. `data/gnss_almanac` 检测到的文件名与大小

| filename | bytes | mtime (local) |
|----------|-------|----------------|
| `.gitkeep` | 2 | 2026-05-08 |
| `BRDM00DLR_S_20251250000_01D_MN.rnx` | 8,088,362 | 2026-05-08 |
| `empty.yuma` | 0 | 2026-05-08 |
| `gps_yuma_sample.yuma` | 9,642 | 2026-05-08 |

（来源：PowerShell `Get-ChildItem`，未读取历书正文。）

---

## 6. 当前 BDS 数据资格结论

- 观测到的 BRDM 文件名含 `01D`，与 **单日** 合并文件惯例一致；仓库内 **未见** 独立多日 BRDM 资产对。  
- **不能**自动支持 48h / 7d / 14d 的 `official_publication_grade` 叙事，除非后续登记更多日期覆盖的历书并更新 `DATA_ASSET_MANIFEST`。  
- **禁止**用单日历书几何在仿真日历上“复制粘贴”冒充多日真实数据（见 `DATA_ASSET_MANIFEST.md` §4、`BACKGROUND_SYNC §3.3`）。

---

## 7. 当前 clock model 决策

- 冻结 ID：**`per_system_clock_bias`**，`clock_per_system: true`（详见 `CLOCK_MODEL_DECISION.md`）。  
- 与当前 `navperf.dop_timeseries` / `geometry_matrix` 默认行为对齐；**未改代码**。

---

## 8. 当前 evaluator contract 结论

- 主入口仍为 `navperf.dop_timeseries` + `coverage.compute_access` + `navperf.gnss_visibility` 等（见 `docs/EVALUATOR_CONTRACT.md` §2–§3）。  
- **`evaluator_version` 仍未在代码中实现**；manifest 层必须先于任何 publication 声明填充约定字符串（待 Round 03+ 与代码 tag 对齐）。

---

## 9. 当前 `bds_filter_version` 草案

- 提议字符串：**`bds3_unique_healthy_v1`**（见 `BDS_FILTER_CONTRACT.md` §3）。  
- 与 `filter_bds3_prn` / `filter_healthy_almanac` / `select_unique_almanac_records` 行为绑定；逻辑 **未改**。

---

## 10. 当前 official result count

**0**

---

## 11. Round 03 建议

1. 在授权下新增 `scripts_paper/` 空骨架与单一 **wrapper** 脚本模板，仅调用已契约化的 manifest 字段。  
2. 在 CI 或 `run_all_tests` 外围增加 **仅校验 JSON/schema 存在性** 的轻量检查（不跑 pipeline）。  
3. 为 `evaluator_version` 与 `bds_filter_version` 在 `+navperf` 增加 **只读常量返回函数**（需单独 Round 授权，以免被视为“静默改公式”）。  
4. 扩充 `DATA_ASSET_MANIFEST`：每新增一日 BRDM，登记 `date_start_utc` / `date_end_utc` 与 `sha256`。  
5. 文档层链接 `ARCHITECTURE.md` 中过时目录树到本契约集（纯文档 PR）。

---

**End of Round 02 contract freeze. Core packages unchanged. official_publication_grade count = 0.**
