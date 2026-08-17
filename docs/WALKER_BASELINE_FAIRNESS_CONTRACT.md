# WALKER_BASELINE_FAIRNESS_CONTRACT

**Purpose**: Freeze Walker baseline fairness for any RNFC vs Walker comparative claim.  
**Status**: Documentation only (Round 07B precheck). **Round 07B NOT authorized.**

---

## 1. Walker baseline classes

| Class | Definition |
|-------|------------|
| **Walker-Free** | Walker constellation with **no** LEO cost cap beyond documented baseline rules; full declared search policy. |
| **Walker-LowCost** | Walker tuned to a **declared** cost ceiling matched to an RNFC design’s cost accounting (same cost model YAML). |
| **Walker-Matched** | Walker matched to RNFC on **Ns**, coverage class, RGT/SSO diagnostic class, and declared phase-search budget. |

All three classes require the **same** data, evaluator, clock model, and visibility/DOP implementation when appearing in one table.

---

## 2. Mandatory parity (RNFC vs Walker)

Every comparative row **must** share:

- **same data** — identical `data_asset_id` bytes and date span.
- **same evaluator** — `evaluator_version` + `navperf.dop_timeseries` (or successor) with identical options.
- **same clock_model** — `clock_model_id` and `clock_per_system` identical on both arms.
- **same data_asset_id** — registered in manifest and asset catalogue.
- **same evaluator_version** — frozen string in `result_manifest.json`.
- **comparable search space** — documented phase / RAAN / M search grids; no arm gets a strictly smaller search without explicit `Walker-Matched` justification in manifest notes.

---

## 3. Forbidden unfair practices

- Optimizing **RNFC only** while Walker uses a fixed, unsearched phase.
- Walker **fixed phase** but RNFC **full scan** without documented asymmetric policy.
- Walker search space **strictly smaller** than RNFC search for the same claim class.
- Walker on **different data** or almanac file than RNFC.
- Walker on **different evaluator** or legacy synthetic GNSS chain (`scripts_legacy/`).
- Walker on **different clock_model** than RNFC.
- Walker on **different visibility / DOP implementation** (e.g. S12 visibility-only vs `dop_timeseries`).
- Reporting **only RNFC wins** without pre-registered metrics and Walker baselines.

---

## 4. Manifest hooks

Comparative runs must set `rnfc_walker_shared_evaluator=true` only when §2 is satisfied and note Walker class (`Walker-Free` | `Walker-LowCost` | `Walker-Matched`) in `notes` or extension fields.

---

## 5. Cross-references

- `docs/EVALUATOR_CONTRACT.md`
- `CLOCK_MODEL_DECISION.md`
- `RESULT_LEVELS.md`
- `docs/CONCLUSION_GATE.md`
