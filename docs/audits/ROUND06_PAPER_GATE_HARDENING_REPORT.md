Round 06 — scripts_paper non-numerical gate hardening
Date: 2026-05-10

Scope: Strengthen `scripts_paper` non-numerical contract checks and documentation only. No algorithm edits, no MATLAB numerical pipeline, and no result generation.

1. 本轮新增 / 修改文件清单
- 修改: `scripts_paper/S00_validate_paper_contracts.m`
- 修改: `scripts_paper/README.md`
- 修改: `docs/schemas/result_manifest.schema.json`（增加说明字段）
- 修改: `docs/schemas/data_asset_manifest.schema.json`（增加说明字段）
- 新增: `docs/audits/ROUND06_PAPER_GATE_HARDENING_REPORT.md`

2. S00 新增檢查項摘要
- 校驗 `docs/schemas/result_manifest.schema.json` 與 `docs/schemas/data_asset_manifest.schema.json` 存在且可被 `jsondecode` 解析。
- 在 `scripts_paper/*.m` 中掃描並禁止出現下列機器輸入風險或調用：`latest.txt`、`data/results/latest`、`data\\results\\latest`、對 `scripts_legacy` 的 `run()` / `addpath(genpath())` 導入/執行模式、直接 `load()` legacy `.mat`、對 `data/results` 的 `readtable()`、對 `data/results` 的 `dir(...*.mat)` 掃描、以及對核心算法命名空間或管線入口的引用（`navperf.`, `coverage.`, `orbit.`, `rnfc.`, `validate.`，和 `s03*`、`s08*`、`s09*`、`s10*`、`s11*`、`s12*` 的引用）。
- S00 自身可以包含上述字符串作為檢測字面量，但掃描時跳過自身文件。

3. JSON parseability gate 摘要
- 使用 MATLAB 的 `jsondecode(fileread(...))` 作為非數值合法性檢查；任何解析錯誤將導致 S00 失敗並列出原因。

4. scripts_paper forbidden-pattern gate 摘要
- 使用文字/啟發式正則檢測；若在任一 `scripts_paper/*.m` 發現違禁模式，S00 將失敗並返回具體文件與模式摘要。

5. 是否實際運行 S00
- 本次提交僅實現並保存 S00 的增強邏輯，但未在本輪自動運行該腳本。

6. 如果運行 S00，說明它是否只做非數值檢查
- 由實現可見：S00 僅進行文件存在性檢查、字串模式掃描與 JSON 可解析性檢查（`jsondecode`）；不進行任何數值仿真或 `.mat` 載入/解析。

7. 是否觸碰核心算法包
- 否。未修改 `+navperf/`、`+coverage/`、`+orbit/`、`+rnfc/`、`+validate/`。

8. 是否運行 MATLAB 數值 pipeline
- 否。

9. 是否讀取 .mat payload
- 否。本輪嚴格禁止 S00 讀取 `.mat`，且我們未運行任何腳本讀取 `.mat`。

10. 是否生成 .mat / 數值 csv / 圖
- 否。

11. 是否使用 latest.txt 作為機器輸入
- 否。S00 明確禁止腳本使用 `latest.txt`。

12. 是否修復 S12 或進行 RNFC / Walker 公平性改造
- 否。

13. 是否新增 evaluator_version / bds_filter_version 代碼常量
- 否。

14. 當前 official publication-grade result count
- 0。

15. 下一輪建議
- Round 07A: 擴展文檔與 gate 說明（例如把 forbidden-pattern 的檢測規則文件化、增加白名單/例外申報流程）。
- Round 07B: 考慮只讀方式暴露 evaluator_version / bds_filter_version（若需要），並以只讀 manifest 欄位代替代碼常量。

End of Round 06 report.
