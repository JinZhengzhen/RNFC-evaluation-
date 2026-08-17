# Round 05A — Docs cleanup for architecture / README boundaries

**Date**: 2026-05-10  
**Scope**: Documentation only. No MATLAB numerical pipeline, no evaluator code, no core algorithm package edits.

---

## 1. 本轮新增 / 修改文件清单

| path | action |
|------|--------|
| `ARCHITECTURE.md` | modified |
| `README.md` | modified |
| `docs/audits/ROUND05A_DOCS_CLEANUP_REPORT.md` | created |

---

## 2. ARCHITECTURE.md 更新摘要

- 将 `data/paper_results/` 明确为 future paper pipeline root，并补出未来 `data/paper_results/<run_id>/` 的目标目录结构。
- 将 `scripts_legacy/` 明确为 legacy drivers，且不是 paper entry。
- 将根目录 `s*.m` 驱动标注为 engineering / legacy，而不是 publication entry。
- 补充 paper workflow boundary：`scripts_paper/` 只负责未来 publication-oriented runs，且只写入 `data/paper_results/<run_id>/`。
- 明确 `latest.txt` 与 bare `data/results/*.mat` 不是 publication inputs。

---

## 3. README.md 更新摘要

- 在结果说明段补充了对 [ARCHITECTURE.md](../../ARCHITECTURE.md) 和 [RESULT_LEVELS.md](../../RESULT_LEVELS.md) 的指引，用于查看结构与结果等级门槛。
- 保持 `scripts_paper/` 为 paper workflow 入口、`data/results/` 为 legacy / working / smoke archive、current official count = 0 的现有边界不变。

---

## 4. 是否触碰核心算法包

- **否**。未修改 `+navperf/`、`+coverage/`、`+orbit/`、`+rnfc/`、`+validate/`。

---

## 5. 是否运行 MATLAB 或任何数值 pipeline

- **否**。

---

## 6. 是否生成 `.mat` / 数值 csv / 图

- **否**。

---

## 7. 是否使用 `latest.txt` 作为机器输入

- **否**。

---

## 8. 当前 official publication-grade result count

- **0**。

---

## 9. Round 05B / Round 06 建议

1. Round 05B 如需继续，只做其他叙事文档收口，例如 `Design Concept.md`、`CODE_STATUS.md` 的措辞统一，不碰算法包。
2. Round 06 若要推进，优先做 `scripts_paper` 侧的纯契约检查强化，而不是恢复 legacy roots 或触碰 evaluator 实现。