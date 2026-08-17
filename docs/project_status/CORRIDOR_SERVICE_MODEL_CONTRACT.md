# CORRIDOR_SERVICE_MODEL_CONTRACT

**Purpose**: Coastal corridor service model — avoid whole-coast synchronous coverage errors.  
**Round 07B**: NOT authorized — policy only.

---

## 1. Wrong model (forbidden)

- Treating the **entire coastal corridor** as one synchronous coverage requirement.
- Reporting a single corridor-wide availability number without **core / segment / buffer** decomposition.

---

## 2. Correct model

| Zone | Role |
|------|------|
| **core** | Primary service enhancement target; metrics reported first. |
| **segments** | Named sub-corridors; per-segment availability / DOP. |
| **buffer** | Transition / edge zone; reported separately, not merged into core claims. |

---

## 3. Goals

- **Prioritize core** enhancement, not uniform whole-region coverage.
- Conclusions must **state which zone** (core / segment / buffer) supports each claim class (`docs/CONCLUSION_GATE.md` class A/B/C).

---

## 4. References

- `data/region_shapes/` assets in `DATA_ASSET_MANIFEST.md`
- `coverage.load_region` / grid policy in `docs/EVALUATOR_CONTRACT.md`
