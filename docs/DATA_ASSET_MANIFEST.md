# DATA_ASSET_MANIFEST

**Document role**: Paper-pipeline **pre-registration** of data assets (paths, types, coverage intent).  
**Not**: An assertion of reproducibility, completeness, or publication grade.

**Current official publication-grade result count**: **0**  
**Repository maturity**: Tier 2 / New Working Grade (`CODE_STATUS.md`).

---

## 1. Purpose

- This file is the **human-maintained catalogue** of inputs that a future `data/paper_results/<run_id>/` run may reference via `data_asset_manifest.json` (machine-readable draft: `docs/schemas/data_asset_manifest.schema.json`; run-level path: `data/paper_results/<run_id>/data_asset_manifest.json`).
- Listing here **does not** certify almanac health, BRDM span, or legal reuse—only **what exists on disk** at Round 02 inventory time.
- **`data/results/`** contents are **legacy_result** class unless promoted; see `data/results/README_LEGACY_RESULTS.md`.
- **`data/paper_results/`** holds **non-official** pilot/design/geometry runs with manifests; **official count = 0** (see `data/paper_results/README.md`).
- **BDS broadcast parser**: sanity/unit tests exist; **independent truth validation (SP3/golden ECEF) is pending** unless `tests/fixtures/bds_broadcast_truth_sp3.csv` is added.
- **Official data qualification**: none in this workspace today (`qualification.official_data_qualification` would remain false until multi-day real assets and gates are met).

---

## 2. Asset classes

| Class | Meaning |
|-------|---------|
| **region_shape** | GeoJSON / polygon inputs under `data/region_shapes/`. |
| **gnss_almanac** | BRDM / YUMA / RINEX almanac inputs under `data/gnss_almanac/`. |
| **config_yaml** | Scenario and cost YAML under `configs/`. |
| **legacy_result** | `.mat` / CSV / logs under `data/results/` (working / smoke / historical). |
| **paper_result_candidate** | Future artefacts under `data/paper_results/<run_id>/` once pipeline exists—not present as data yet. |
| **generated_figure** | PDF/PNG exports (typically under experiment `paper_figures/` or legacy `figures/`). |
| **source_data** | Tabular provenance copied to `source_data/` inside an experiment tree. |

---

## 3. Current detected assets (inventory only — no payload reads)

**Method**: PowerShell `Get-ChildItem` (name, `Length`, `LastWriteTime` date). **No** `.mat` or almanac body was loaded into any evaluator.

### 3.1 `data/gnss_almanac/`

| relative_path | byte_size | mtime (local) |
|---------------|-----------|----------------|
| `.gitkeep` | 2 | 2026-05-08 |
| `BRDM00DLR_S_20251250000_01D_MN.rnx` | 8,088,362 | 2026-05-08 |
| `BRDM00DLR_S_20251260000_01D_MN.rnx` | (see disk) | 2026-05-08 |

**Coverage (V29)**: Two single-day BRDM files → **2-day pilot/readiness asset** only. Do **not** label as 7-day or 14-day engineering campaign data. Use `S08a_prepare_multiday_data.m` for `engineering_prep` readiness reports.
| `empty.yuma` | 0 | 2026-05-08 |
| `gps_yuma_sample.yuma` | 9,642 | 2026-05-08 |

**Naming note**: `*_01D_*` in the BRDM filename is consistent with a **single-day** merged navigation file convention (IGS-style). This is **not** proof of internal epoch span without RINEX header inspection; treat as **single-day candidate** for planning.

### 3.2 `data/region_shapes/`

| relative_path | byte_size | mtime (local) |
|---------------|-----------|----------------|
| `.gitkeep` | 2 | 2026-05-08 |
| `gba.geojson` | 827 | 2026-05-08 |
| `gba_hires.geojson` | 827 | 2026-05-08 |

### 3.3 `configs/`

| relative_path | byte_size | mtime (local) |
|---------------|-----------|----------------|
| `ccec_dualpeak.yaml` | 894 | 2026-05-08 |
| `cost_model.yaml` | 2,233 | 2026-05-08 |
| `gba_dualpeak.yaml` | 1,157 | 2026-05-08 |
| `gba_morningpeak.yaml` | 857 | 2026-05-08 |

### 3.4 `data/results/` (legacy / working / smoke)

| relative_path | byte_size | mtime (local) |
|---------------|-----------|----------------|
| `README_LEGACY_RESULTS.md` | 1,302 | 2026-05-10 |
| `s01_rnfc_config_pool.mat` | 2,025,016 | 2026-05-08 |
| `s02_coverage_candidates.mat` | 4,275,212 | 2026-05-08 |
| `s03_navperf_candidates.mat` | 520,616 | 2026-05-08 |
| `s04_pareto_front.mat` | 198,688 | 2026-05-08 |
| `s05_comparison_table.mat` | 488,304 | 2026-05-08 |

**Note**: `data/results/experiments/` subdirectory was **not present** at inventory time (empty tree).

### 3.5 `data/paper_results/`

| relative_path | byte_size | mtime (local) |
|---------------|-----------|----------------|
| `README.md` | 1,046 | 2026-05-10 |

---

## 4. BDS data qualification (policy, Round 02 + 07B precheck)

### Primary single-day BRDM asset (current workspace)

| Field | Value |
|-------|--------|
| **`data_asset_id`** | `gnss_brdm_2025_125_01d_single_day` |
| **File** | `data/gnss_almanac/BRDM00DLR_S_20251250000_01D_MN.rnx` |
| **Current allowed result levels** | `dry_run`, `smoke`, `pilot_diagnostic` **only** |
| **Forbidden result levels** | `engineering`, `paper_candidate`, `official`, `official_publication_grade` |

Every `result_manifest.json` that reads this asset **must** set `data_asset_id` to the registered id above (or a successor id with explicit manifest row).

- **Observed BRDM** follows a **1-day** naming pattern (`01D`). No second independent BRDM day file is registered.
- Therefore the workspace **cannot** support **engineering** or **official** claims on this asset alone.
- **Multi-day experiments** must register additional dated assets with `date_range` and update `allowed_result_levels`.
- **Forbidden pattern**: simulating 7d/14d wall-clock on one calendar day of almanac and labelling results `engineering` or `official`.

---

## 5. Required fields for future `data_asset_manifest.json` (per-asset row)

| Field | Description |
|-------|-------------|
| `asset_id` | Stable string, unique in manifest (e.g. `gnss_brdm_2025_125_01d`). |
| `asset_type` | One of §2 classes. |
| `relative_path` | Repo-relative POSIX-style path. |
| `filename` | Base name. |
| `byte_size` | Bytes at registration time. |
| `sha256_required` | Boolean; if true, `sha256` must be populated before `paper_candidate`. |
| `sha256` | Optional until required; hex string. |
| `date_start_utc` | ISO-8601 Z; almanac / scenario validity start. |
| `date_end_utc` | ISO-8601 Z; end of covered span. |
| `source_provider` | e.g. `DLR`, `IGS`, `internal`. |
| `source_url_or_note` | Download URL or procurement note. |
| `license_or_usage_note` | Redistribution / citation constraints. |
| `payload_read_by_pipeline` | `true` only if bytes are read by evaluator (not audit-only). |
| `used_for_result_level` | Max level this asset may support (`smoke`…`official_publication_grade`). |
| `notes` | Free text (e.g. “single-day BRDM only”). |

---

## 6. Current conclusion

| Statement | Value |
|-----------|--------|
| **official data qualification** | **none** |
| **current BDS qualification (multi-day)** | **single-day candidate only** (one BRDM-style file present; no independent second-day asset registered) |
| **current official publication-grade result count** | **0** |
