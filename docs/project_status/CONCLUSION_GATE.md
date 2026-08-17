# CONCLUSION_GATE

**Purpose**: Prevent post-hoc promotion of diagnostic runs to paper conclusions.  
**Round 07B**: NOT authorized — policy only.

---

## 1. Conclusion classes

| Class | Meaning |
|-------|---------|
| **A — RNFC primary metric win** | Pre-registered primary metric favours RNFC over Walker baseline(s) at frozen thresholds. |
| **B — Conditional advantage** | RNFC wins only under declared conditions (region segment, time window, demand mask). |
| **C — Boundary / failure** | No win, tie, or RNFC loss; limitations explicitly reported. |

---

## 2. Frozen thresholds

- All metric thresholds and win rules must be **frozen before** the run (`config_snapshot/` + manifest notes).
- **No post-hoc** threshold changes to flip A/B/C class after seeing numbers.

---

## 3. Level → conclusion mapping (forbidden promotions)

| result_level | May write official paper conclusion? |
|--------------|--------------------------------------|
| `dry_run` | **No** |
| `smoke` | **No** |
| `pilot_diagnostic` | **No** — diagnostic notes only |
| `engineering` | Internal only until gates met |
| `paper_candidate` | Draft tables only; not official |
| `official_publication_grade` | Yes, after human approval gate |

---

## 4. Data duration rules

- **Single-day BRDM** (`*_01D_*` convention): supports **smoke / pilot_diagnostic** only.
- **Must not** support **engineering / official** conclusions without additional registered multi-day assets.
- **Smoke** must not be written up as **paper conclusion**.

---

## 5. References

- `RESULT_LEVELS.md`
- `DATA_ASSET_MANIFEST.md`
- `docs/WALKER_BASELINE_FAIRNESS_CONTRACT.md`
