# BDS_FILTER_CONTRACT

**Purpose**: Freeze the **declarative description** of the BDS almanac filter chain and the future `bds_filter_version` string.  
**Round 02**: Documentation only—no edits to `+navperf` filter functions.

---

## 1. Current observed chain (code order)

1. `navperf.load_gnss_almanac(file, "BDS")`  
2. `navperf.select_unique_almanac_records(almRaw, refTime)`  
3. `navperf.filter_bds3_prn(almUnique)` — keeps PRN ranges **19–46** and **59–62** (`+navperf/filter_bds3_prn.m`).  
4. `navperf.filter_healthy_almanac(almBds3)` — health text heuristics (`+navperf/filter_healthy_almanac.m`).

Representative script-local wrapper: `local_load_bds3` in `s03c_bds3_phase_lock_scan.m` (and duplicates listed in Round 00 §8).

---

## 2. Known duplication (drift risk)

- `local_load_bds3` (and compact one-line variants) appears in multiple root `s*.m` files.  
- **Risk**: One copy changes env var precedence or ordering → RNFC and Walker arms diverge silently.  
- **Mitigation (future rounds)**: consolidate behind a single authorised loader **without** changing filter semantics until `bds_filter_version` is bumped.

---

## 3. Future `bds_filter_version` proposal (string ID)

**Proposed ID**: `bds3_unique_healthy_v1`

| Sub-component | Definition |
|----------------|------------|
| `include_bds3_prn_rule` | `filter_bds3_prn` as shipped: PRN ∈ [19,46] ∪ [59,62]. |
| `include_unique_record_rule` | `select_unique_almanac_records` at reference epoch. |
| `include_health_rule` | `filter_healthy_almanac` text/numeric rules. |
| `include_counts_raw_unique_bds3_healthy` | Require audit struct fields `N_raw`, `N_unique`, `N_bds3`, `N_healthy` (or manifest equivalents). |
| `include_rejected_counts` | Optional boolean; if true, manifest must list rejected PRNs / reasons (future schema extension). |

Any change to PRN bands, health parsing, or uniqueness policy **must** bump version to `…_v2` etc. before publication-grade reuse.

---

## 4. Required manifest fields (BDS filter block)

| Field | Description |
|-------|-------------|
| `bds_filter_version` | e.g. `bds3_unique_healthy_v1`. |
| `bds_prn_rule` | Citation to `filter_bds3_prn` bands or inline formula text. |
| `health_rule` | Reference to `filter_healthy_almanac` behaviour version. |
| `unique_record_rule` | Reference to `select_unique_almanac_records` policy. |
| `N_raw` | Count before uniqueness. |
| `N_unique` | After uniqueness. |
| `N_bds3` | After PRN filter. |
| `N_healthy` | After health filter. |
| `source_almanac_asset_id` | Cross-link to `DATA_ASSET_MANIFEST` / `data_asset_manifest.json` row. |

---

## 5. Current status

| Statement | Value |
|-----------|--------|
| **Official BDS-filter-qualified results** | **0** |
| **Implementation note** | Logic exists in `+navperf`; **version tag does not yet exist in outputs**—must be supplied by manifest in future runs. |
