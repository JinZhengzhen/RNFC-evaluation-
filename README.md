# LEO-RNFC BDS-3 Regional Navigation Augmentation

## Current handoff note — 2026-08-17

This repository is a current-state handoff for project continuation.

- The latest validated report figures are under figures/current/.
- Current MATLAB core chain has been runtime-checked.
- Historical BDS/PDOP numerical results should be treated as pilot/process evidence due to unresolved ephemeris-time alignment.
- The current Walker-LowCost example (Ns24/P2/S12/F1) is a low-cost constrained baseline and does not represent an optimized/strong Walker constellation.
- Formal S09C multiday ephemeris integration, strong Walker baseline, SP3-integrated validation and WLS/HPE/VPE remain open work.

## Current project state

- 主要 RNFC / BDS / CCEC 工程扩展已完成：枚举、RGT、J2、访问、DOP、Walker、BDS-3 BRDM、早晚高峰、遮挡、成本与可视化。
- Current core MATLAB chain 已于 2026-08-17 用 MATLAB R2022b 做运行时预检：唯一路径解析、显式候选重建、multiday BRDM、per-epoch TOE、非周期传播全部通过。
- Short explicit-input report-only reproduction 可运行，且已在 report workspace 跑通（short demo 与 dual-peak demo）。
- Formal science chain 尚未闭环：`FORMAL_S09C_READY = NO`。
- Historical BDS numeric claims 目前是 pilot；V29 四组权威 run 的 DOY/time alignment 仍有待解决。
- Current P2 Walker-LowCost（`WLC_Ns24_P2_S12_F1_RGT13_1`）不是 strong / representative Walker baseline。
- Next priorities: ephemeris/TOE 接入正式链、公平优化 Walker、WLS/HPE/VPE、formal multiday campaign。

## Start here

1. [CURRENT_STATUS.md](CURRENT_STATUS.md) - 研究目标、已验证能力、未完成事项、结果分级。
2. [QUICK_START.md](QUICK_START.md) - MATLAB 路径、测试与 report-only reproduction 入口。
3. [REPOSITORY_MAP.md](REPOSITORY_MAP.md) - 目录映射、脚本分级、路径冲突说明。
4. [examples/current_reproduction/README.md](examples/current_reproduction/README.md) - 已跑通的短演示与双峰演示。
5. [KNOWN_ISSUES.md](KNOWN_ISSUES.md) - 当前已知科学/工程阻塞项。

## Layout

```text
LEO-RNFC-HANDOFF-20260817/
├── +commute ... +viz        core MATLAB packages (preserved at repo root for path resolution)
├── scripts_paper/           paper-candidate entry; S09C = FORMAL_NOT_READY
├── tests/                   unit and paper-contract tests + fixtures
├── configs/                 scenario and cost YAML
├── data/                    minimal BRDM DOY125/126 + region/test fixtures (see data/README.md)
├── examples/current_reproduction/   report-only demos (NOT formal results)
├── docs/                    current chain, preflight, audits, project status, schemas, policies
├── figures/selected_reference_figures/   selected reference figures
├── setup_paths.m
└── run_all_tests.m
```

## Provenance

- Source HEAD: `459913b3e591cf64c11fd6fe01399f7a6f94df98`
- Source branch: `audit/v29-alignment-pass`
- Source worktree: DIRTY (this handoff is a curated copy, not a clone of source history)
- Handoff git history is independent.

## Boundaries

- Official publication-grade result count remains 0.
- Do not treat report-only demo numbers as formal science results.
- Do not push to GitHub automatically; this local handoff repo is the deliverable.
