# ROUND_STATUS

**Last updated**: 2026-05-19 (V29 repo-alignment pass)  
**Purpose**: Single-page current round and repository maturity snapshot.

---

## Canonical status (must hold)

```text
Round 07A accepted
Round 07A-Polish accepted
Round 07B = AUTHORIZED (limited scope)
Round07B_AUTHORIZED
scope: limited-smoke-and-pilot-diagnostic
authorized_at: 2026-05-17
Round 07B local validation = PASSED
Round 07B Phase 1 (S02b pilot_diagnostic) = implemented
Repository maturity = Tier 2 / New Working Grade
official publication-grade result count = 0
scripts_paper supports dry_run / smoke / pilot_diagnostic / design_only / geometry_only / engineering_prep (+ engineering only with PAPER_ALLOW_ENGINEERING=1)
```

**Limited 07B scope** — allowed: `dry_run`, `smoke`, `pilot_diagnostic` under `data/paper_results/<run_id>/`.  
**Forbidden without separate promotion**: `engineering`, `paper_candidate`, `official`, `publication_grade=true`, 7d/14d campaigns, legacy `data/results/` inputs.

---

## What this repository is (and is not)

| Fact | Value |
|------|--------|
| Paper system? | **No** — not a publication-certified pipeline today. |
| Official results? | **None** — count = **0**. |
| Default outputs | **Non–publication-grade** unless all gates in `docs/RESULT_LEVELS.md` are satisfied under `data/paper_results/<run_id>/`. |

Any output is **non–publication-grade** unless **all** of the following hold:

1. Produced through **`scripts_paper/`** pipeline.
2. Stored under **`data/paper_results/<run_id>/`**.
3. **`result_manifest.json`** present with required fields.
4. **`clock_model`** / `clock_model_id` explicitly recorded.
5. **`data_asset_id`** and **`evaluator_version`** recorded.
6. **`result_level`** = `official_publication_grade` only after human gates — **not** auto-granted by 07B.

Otherwise treat as **legacy / working / smoke / pilot_diagnostic** only.

---

## Round history (accepted)

| Round | Status | Notes |
|-------|--------|--------|
| 00–06 | Accepted | Isolation, contracts, paper skeleton, gate hardening. |
| **07A** | **Accepted** | `scripts_paper` gate policy docs; S00 message formatting only. |
| **07A-Polish** | **Accepted** | Policy/README polish after 07A review. |
| **07A-Postcheck** | Accepted | Safe handoff docs + forbidden-pattern inventory. |
| **07B precheck** | **Completed** | Gate hardening, S01 dry-run manifest, tests. |
| **07B local validation** | **PASSED** | S00 71/0/0; S01 dry-run; S02 minimal smoke; `run_paper_tests` **20/20**; `navperf_dop_timeseries_test` **4/4**. |
| **07B authorization** | **AUTHORIZED (limited)** | User-authorized Phase 1; see scope line above. |
| **07B Phase 1** | **Completed (local)** | `S02b_paper_pilot_diagnostic.m` — 3×3 grid × 24 epochs. |
| **07B Phase 2** | **Completed (local)** | `S03_paper_rnfc_walker_smoke.m` — GEO Np=1 path (superseded for LEO). |
| **07B Phase 3** | **Completed (local)** | `S03b` — LEO RGT; Ns=6 showed BDS-only-equivalent hybrid. |
| **07B Phase 4** | **Completed (local)** | `S04_paper_leo_signal.m` — Ns=24, visibility + hybrid DOP. |
| **07B Phase 5–7.8** | **Completed (local)** | S05–S07, structural repair: fairness pre-check, Walker/RNFC orbit unification, independent true geometry, full PDOP matrix. Verify: `verify_s06_20260518T104415`. |
| **Phase 9A** | **design_only** | `S09A` — RGT lattice / altitude orbital feasibility only (no BRDM, no DOP). Ref: `20260518T155127Z_phase9a_rgt_lattice`. |
| **Phase 9B** | **design_only** | Design matrix freeze discipline; no DOP columns. Ref: `20260518T160004Z_phase9b_design_matrix`. |
| **Phase 9C0/9C1** | **geometry_only** | Candidate materialization + family-balanced geometry smoke (no PDOP). Ref: `20260518T161412Z_phase9c0_*`, `20260519T104943Z_phase9c1_*`. |
| **S08** | **engineering_prep** | BRDM readiness scan only; **not** multi-day engineering complete. |

**Ns=48 Phase 7a** archives are **pre–Phase 7.8**; do not cite as post-repair engineering evidence without re-run.

Detail: `docs/ROUND_07A_ACCEPTANCE_RECORD.md`, `docs/ROUND_07B_AUTHORIZATION_DECISION.md`, `docs/V29_REPO_ALIGNMENT_SUMMARY.md`.

---

## `scripts_paper` capability boundary

### S00 gate (`S00_validate_paper_contracts.m`)

- **Can** check forbidden patterns, contracts, schemas (PASS / WARNING / FAIL report).
- **Does not** run scientific pipeline or read `.mat` payloads.
- **S00 PASS ≠ paper-ready.** With `Round07B_AUTHORIZED`, S00 still forbids official paths in executables.

### S01 dry-run (`S01_paper_dry_run.m`)

- **Modes**: `dry_run` | `smoke` | `pilot_diagnostic` only (env `PAPER_RESULT_LEVEL`).
- **Writes** manifest + gate summaries under `data/paper_results/<run_id>/`.
- **Rejects** `engineering`, `paper_candidate`, `official`, `official_publication_grade`.

### S02 / S02b science bridge

| Script | Role |
|--------|------|
| `S02_paper_science_smoke.m` | Minimal 1×1 smoke (`result_level=smoke`). |
| `S02b_paper_pilot_diagnostic.m` | Phase 1 extended pilot (`result_level=pilot_diagnostic`). |
| `S03_paper_rnfc_walker_smoke.m` | Phase 2 RNFC vs Walker (GEO Np=1 reference only). |
| `S03b_paper_leo_multi_candidate.m` | Phase 3 LEO RGT + multi-candidate (`PAPER_S03B_QUICK=1` for tests). |
| `S04_paper_leo_signal.m` | Phase 4 Ns=24 signal (`PAPER_S04_QUICK=1`, `PAPER_S04_FORCE_DOP=1` for tests). |

---

## Entry points

| Path | Role |
|------|------|
| `scripts_paper/` | Paper entry (S00–S02b). |
| Root `s*.m` | Tier-2 engineering — **not** paper default. |
| `scripts_legacy/` | Isolated legacy — **not** paper entry. |
| `data/results/` | Legacy archive — **not** publication evidence root. |
| `data/paper_results/` | Paper result root. |

---

## Next gate

See **`docs/NEXT_ROUND_AUTHORIZATION_GATE.md`** for promotion beyond limited 07B.

Risk inventory: **`docs/CURRENT_RISK_REGISTER.md`**.

**Local MATLAB validation**: **`docs/LOCAL_MATLAB_VALIDATION.md`** · **`scripts_paper/RUN_LOCAL_VALIDATION.m`**.

---

## Phase 7c: Audit-Parallel Fix + Engineering Prep (2026-05-18)

### 完成项

- [x] A1 CRITICAL 修复：`S01_paper_dry_run.m`、`paper_utils/result_manifest_writer.m`（薄封装）
- [x] 文档位置标准化：`CLOCK_MODEL_DECISION.md`、`RESULT_LEVELS.md`、`DATA_ASSET_MANIFEST.md` → `docs/`
- [x] `data/paper_results/README.md` 标注时间网格差异与 canonical runs
- [x] 测试矩阵文档：`docs/TEST_MATRIX.md`（70 函数）
- [x] 反欺骗测试补充（+3：零 LEO / 同星座 / 不同几何）
- [x] Engineering 基础设施框架：`S08a` / `S08b` / `S08c` / `S09a`

### 状态

- GPT 外部审查：进行中（`+navperf/`、`+rnfc/` 等禁触）
- Engineering 授权：待用户决策（见 `docs/ENGINEERING_AUTHORIZATION_DRAFT.md`）
- 新增 S08/S09 脚本均为 **FRAMEWORK ONLY**，未执行

### 测试计数

- 旧：67 函数（65 pass + 2 Incomplete）
- 新：70 函数（预期 68 pass + 2 Incomplete）
- 待验证：GPT 审查报告返回后统一运行全套
