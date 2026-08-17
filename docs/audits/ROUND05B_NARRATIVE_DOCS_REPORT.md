# Round 05B — Narrative docs boundary cleanup only

**Date**: 2026-05-10  
**Scope**: Narrative wording alignment only. No algorithm/package edits, no MATLAB pipeline execution, no generated outputs.

---

## 1. 本轮新增 / 修改文件清单

| path | action |
|------|--------|
| `Design Concept.md` | modified |
| `CODE_STATUS.md` | modified |
| `docs/audits/ROUND05B_NARRATIVE_DOCS_REPORT.md` | created |

---

## 2. 搜索过的关键词

- `official`
- `publication`
- `paper`
- `latest.txt`
- `data/results`
- `S12`
- `Walker`
- `result`
- `figure`
- `pipeline`
- `scripts_legacy`
- `scripts_paper`

---

## 3. 修改的叙事边界摘要

- 在 `Design Concept.md` 新增中英文边界声明，明确该文档是叙事说明而非证据链。
- 明确当前 `official publication-grade result count = 0`。
- 明确 `data/results/` 是 legacy / working / smoke archive，未来 paper-oriented run 写入 `data/paper_results/<run_id>/`。
- 明确 `scripts_paper/` 是 future publication-oriented workflow 唯一候选入口；`scripts_legacy/` 与 root `s*.m` 不是 paper entry 默认入口。
- 明确 `latest.txt` 与 bare `data/results/*.mat` 不能作为 publication input。
- 明确 `S12` 仍是 smoke scaffold，不能支持 official RNFC/Walker 正式比较。
- 明确 `mode="official"` 是 legacy naming risk，不等于 `official_publication_grade`。
- 将 `official_14d` 叙事改为 `target_14d`，避免读者误解为仓库已存在 official publication-grade 结果。
- 在 `CODE_STATUS.md` 增补“叙事文档不构成结果升格”的一句约束。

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

## 9. 下一轮建议

1. Round 05C 可继续做文档术语统一（例如把 remaining narrative 中的“official_*”命名统一为“target_*”或“paper_target_*”）。
2. Round 06 优先做 `scripts_paper` 的非数值 gate 强化（schema existence / text policy checks），继续避免触碰 evaluator 实现。