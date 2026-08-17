# RGT_SSO_DIAGNOSTIC_CONTRACT

**Purpose**: RGT / SSO diagnostic discipline before forcing SSO assumptions in scans.  
**Round 07B**: NOT authorized — policy only.

---

## 1. Process order

1. **Do not** force SSO on the first diagnostic pass.
2. Measure **`local_time_drift`** per candidate.
3. Record **`SSO_flag`** (or equivalent) from orbit diagnostics.
4. Classify before committing to SSO-only search grids.

---

## 2. Classification labels

| Label | Meaning |
|-------|---------|
| `strict_sso` | Within frozen SSO tolerance on all required elements. |
| `near_sso` | Small residual drift; document tolerance used. |
| `bounded_drift` | Drift bounded but not SSO; may still be usable for RGT-only studies. |
| `rgt_only` | RGT lattice valid; SSO assumption not supported. |
| `invalid` | Fails orbit / repeatability checks — exclude from comparative tables. |

---

## 3. Paper pipeline note

Diagnostic labels belong in manifest `notes` or `reports/` under `pilot_diagnostic` runs only until authorized promotion.

---

## 4. References

- `docs/CORRIDOR_SERVICE_MODEL_CONTRACT.md`
- `RESULT_LEVELS.md`
