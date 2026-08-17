# CURRENT_STATUS

Status snapshot generated 2026-08-17 from the real LEO-RNFC repository and the same-day report workspace. This handoff does not rerun any experiment.

## 1. Research objective

BDS-3 plus a regional low-orbit RNFC constellation, evaluated over the China Coastal Economic Corridor (CCEC), with commute-window (morning/evening) metrics, urban blockage, and a fair comparison against a Walker baseline.

The research question is a **task-conditioned applicability / advantage boundary**: when and where does a restricted-necklace LEO constellation add value over BDS-3 alone or over a comparably sized Walker constellation? The project does not assume RNFC is universally superior.

## 2. What currently works

| Module | Status |
|---|---|
| RNFC enumeration / necklace generation / RGT / J2 | EXISTS, core packages |
| Propagation, ECI/ECEF, coverage access, elevation | EXISTS, core packages |
| Walker generation (`build_walker_delta`) and global phase offsets | EXISTS, core packages |
| BDS-3 BRDM single-file loader and RINEX parse | EXISTS, runtime verified |
| Multiday BRDM loader (`load_multiday_brdm`) | EXISTS, runtime verified |
| Per-epoch TOE selector (`select_ephemeris_by_toe`) | EXISTS, runtime verified (contract provisional) |
| BDS-3 PRN filter / health filter / orbit classification | EXISTS, runtime verified for PRN + health path |
| GNSS visibility, geometry matrix, DOP timeseries, peak-window metrics | EXISTS, runtime verified |
| CCEC / commute / blockage / cost / focus / visualization infrastructure | EXISTS |
| `scripts_paper` contract gate (`S00`) and dry-run (`S01`) | EXISTS, contract-only |
| Phase 9 design chain (S09A / S09A2 / S09B / S09C0 / S09C1) | EXISTS, design/geometry-only |
| Tests | 105 test files plus fixtures, kept in this handoff |

## 3. What has been runtime verified

Runtime verification was performed on 2026-08-17 in the source environment and report workspace. No scientific campaign was rerun for this handoff.

- MATLAB version: 9.13.0.2166757 (R2022b) Update 4.
- Unique core path resolution: 18 core functions resolved to exactly one real repo file with `which -all`; no mirror/legacy path was on the MATLAB path.
- Explicit candidate reconstruction: `RNFC_Ns24_Np13_Nd1_idx0001` (RAAN/MA 90/90) and `WLC_Ns24_P2_S12_F1_RGT13_1` (0/0) reconstructed correctly at Ns=24, matching pool rows.
- Multiday BRDM loader: DOY125 + DOY126 merged 2320 records, 48 unique epochs, 48 unique PRNs; SHA256 checks passed.
- Per-epoch TOE runtime path: `select_ephemeris_by_toe` with `max_toe_age_hours=2.0` (provisional) gave 100% coverage on the diagnostic grid; `gnss_visibility` with `ephemeris_mode="multiday"` returned valid metadata.
- Non-periodic propagation: dual-peak demo used `use_RGT_periodicity=false` and confirmed `non_periodic_propagation=true`.
- Short report-only reproduction: `TASK-REPORT-SHORT-DEMO-20260817` completed 2026-08-17 12:41:39Z (2 h window, 5 CCEC points).
- Dual-peak report-only demo: `TASK-REPORT-DUAL-PEAK-PDOP-AND-FIGURE-POLISH-20260817` completed 2026-08-17 13:08:55Z (fixed date 2025-05-06, morning/evening windows).
- Not rerun here: full unit suite, 7d/14d campaigns, NSGA-II, formal S09C, PDOP campaign. Those require separate authorization.

## 4. What is NOT formal-ready

`FORMAL_S09C_READY = NO`

- Multiday BRDM and per-epoch TOE are not wired into formal `S09C_ccec_dop_executor.m`.
- Implicit BRDM behavior: `local_find_bds_file()` selects `max(datenum)` when env vars are unset (current default would be DOY138, while simulation t0 is 2025-05-05).
- Health-filter gap: `filter_healthy_almanac` is called by the safe demo chain but not by S09C.
- `last_run.txt` / `latest` pointer risk: S09C writes it and several derived scripts read it.
- SP3 is not formally integrated into the evaluation chain.
- WLS / HPE / VPE positioning-error chains are absent.
- A fair, optimized (or strong upper-bound) Walker baseline is not complete.
- Formal long multiday campaign is not authorized.

## 5. Result status

### SAFE

- Geometry / design-space assets and candidate IDs.
- Candidate reconstruction paths and infrastructure.
- Tests and governance/contract scaffolding.

### PILOT

- Historical BDS/PDOP results, including the sealed V32 paper package and the four authoritative V29 runs (`060759Z`, `093412Z`, `121715Z`, `123817Z`).
- These runs carry a known DOY/time alignment question (DOY131 = 2025-05-11 vs t0 = 2025-05-05). Treat as pilot/historical, not fresh formal evidence.

### REPORT_ONLY

- Current short reproduction (2 h) and dual-peak demo (2025-05-06), run in the report workspace with explicit inputs.
- `TOE max_age_hours=2.0` is diagnostic/provisional, not scientifically frozen.
- Not publication-grade; no general RNFC-vs-Walker conclusion.

### NOT_AVAILABLE

- Formal WLS / HPE / VPE results.
- Publication-grade final campaign.
- A strong/optimized same-Ns Walker baseline.
