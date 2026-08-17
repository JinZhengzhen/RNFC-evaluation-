# CLOCK_MODEL_DECISION

**Purpose**: Freeze the **declarative clock model** that future manifests must record for RNFC/Walker/BDS-only runs.  
**Round 02**: Documentation only—no edits to `+navperf` implementation.

---

## 1. Current observed implementation (code-aligned summary)

- `navperf.geometry_matrix` documents `opts.clock_per_system`: separate clock columns per GNSS/LEO system vs a single common clock (`+navperf/geometry_matrix.m` help block).  
- `navperf.dop_timeseries` → `normalize_dop_geom_opts` defaults `clock_per_system = true` unless overridden (`+navperf/dop_timeseries.m`).  
- BDS-only runs typically call `dop_timeseries` with an empty LEO access table and `system_id_GNSS` set to `"BDS"` per satellite.  
- RNFC+Walker hybrid comparisons in `s03b` / `s03c` scripts pass `clock_per_system`, true in struct literals.

---

## 2. Decision for future paper pipeline (frozen ID)

| Field | Frozen value |
|-------|----------------|
| `clock_model_id` | **`per_system_clock_bias`** |
| `clock_per_system` | **`true`** |
| System treatment | GNSS (BDS) and LEO treated as **separate clock groups** when both present; BDS-only runs declare GNSS-only. |
| Comparative rule | **All** designs in a comparative table must use **identical** `clock_model_id` and `clock_per_system`. |

**Rationale**: Matches current default in `dop_timeseries` / `geometry_matrix` and Li-style multi-system augmentation literature cited in `compute_DOP.m` / `geometry_matrix.m` headers.

---

## 3. Required manifest fields (clock block)

Future `result_manifest.json` **must** include a **`clock_model`** object (Round 07B precheck schema) at minimum:

| Field | Example |
|-------|---------|
| `clock_model.clock_model_id` | `per_system_clock_bias` |
| `clock_model.clock_per_system` | `true` |

**RNFC and Walker arms** in the same comparative table must use the **identical** `clock_model` object.  
**Missing `clock_model`** blocks `paper_candidate` and `official_publication_grade` promotion.
| `systems` | e.g. `["BDS"]`, `["BDS","LEO"]` with per-satellite `system_id_*` alignment |
| `evaluator_function` | `navperf.dop_timeseries` |
| `evaluator_version` | TBD string once code versioning is introduced |
| `notes` | Any deliberate deviation (default: empty = none allowed for publication grade) |

---

## 4. Current status

| Statement | Value |
|-----------|--------|
| **Clock-qualified official results** | **0** |
| **Policy** | No result shall be interpreted as `official_publication_grade` unless the manifest records the clock block above **and** matches the compared arm. |
