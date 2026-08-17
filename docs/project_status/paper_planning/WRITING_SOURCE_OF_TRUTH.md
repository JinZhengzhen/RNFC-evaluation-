# Writing Source of Truth

## 1. Authority boundary

The only authoritative numeric source for manuscript writing is:

`data/paper_results/paper_package/paper_numbers_final.json`

`commit_hash=59c76b6` inside `paper_numbers_final.json` is the sealed numeric baseline.

`e41d927` is an audit/provenance correction layer and does not redefine the numeric baseline.

`0683c3f` is the writing source-of-truth seal commit. It records the manuscript data boundary and does not change the sealed numeric baseline.

Supporting traceability documents (labels, sources, run roles) live under `data/paper_results/paper_package/` but do not override JSON numeric fields.

## 2. Commit boundary

| Layer | Commit | Role |
|-------|--------|------|
| Sealed numeric baseline | `59c76b6` (recorded in JSON `commit_hash`) | Frozen NL snapshot |
| Package sealing | `a0a232c` | Initial paper_package assembly |
| Audit/provenance corrections | `e41d927` | Labels, notes, table alignment, provenance docs, TCF script |
| Writing source-of-truth seal | `0683c3f` | Seals writing boundary, whitelist, blacklist, and manuscript checklist |

No sealed numeric values were changed in `e41d927` or `0683c3f`.

## 3. Allowed numeric sources

Manuscript writing may cite numbers from:

- `paper_numbers_final.json`
- `evidence_chain/paper_evidence_chain.md`
- `audit_report/math_audit.csv`
- `tables_latex/table3_pdop_gain_summary.tex`
- `tables_latex/table4_wilcoxon.tex`
- `tables_latex/table5_peak_window.tex`
- `tables_latex/table6_tcf.tex`
- `tables_latex/table7_cost_perf.tex`
- `RUN_REGISTRY.md`

Underlying Phase CSVs are for verification only; final prose should match the package artifacts above.

## 4. Final numeric whitelist

| Metric | Value |
|--------|-------|
| Walker F1 gain @el10 | 2.67% |
| Walker F1 gain @el30 | 0.2157% (prose may round to 0.216%) |
| RNFC idx0001 gain @el10 | 4.88% |
| RNFC idx0001 all-window gain @el30 | 4.13% |
| RNFC idx0001 evening gain @el30 | 6.71% |
| Walker F1 degradation | 91.9% |
| RNFC degradation | 15.4% |
| Best-phase degradation ratio | 6.03× |
| All-phase degradation ratio | 1.53× |
| F1-only all-phase ratio | 1.51× |
| Urban gap @el30 | 3.92 pp |
| Wilcoxon RNFC vs Walker-ALL | p = 0.0040 |
| Wilcoxon RNFC vs Walker-F1-only | p = 0.0285 |
| leo_vis single-candidate ratio | 4.55× |
| leo_vis family ratio | 3.99× |
| TCF idx0001 | 3.02× |
| TCF idx0004 | 26.4× |
| Walker F1 TCF | 0.43× |
| RNFC LCC | 123.51 MUSD |
| Walker LCC | 116.10 MUSD |
| LCC ratio | 1.064× |
| Gain/MUSD efficiency (best-phase) | 18.0× |
| Conservative efficiency (all-phase) | 4.4× |
| 7d vs 14d stability | Δ < 0.005 pp |

## 5. Deprecated numeric blacklist

Do not use these as final paper conclusions:

- Walker degradation = 82.8%
- Robustness ratio = 5.4×
- Urban gap = 3.67 pp
- Walker el30 = 0.46% or 0.465%, unless explicitly described as the deprecated Walker F0 mixed-candidate value
- leo_vis 3.50× / 2.18× old values

## 6. Field and precision caveats

`RNFC_idx0001_pm_el30=6.71` is valid.

It is supported by:

- File: `data/paper_results/v29_s09c_ccec_20260523T060759Z/peak_window_summary.csv`
- Column: `gain_evening_el30_pct`
- Raw value: `6.70554951192526`

`RNFC_idx0001_el30=4.13` is the all-window / all-pass el30 value:

- Column: `gain_all_el30_pct`
- Raw value: `4.13466418127743`

Do not confuse all@el30 = 4.13 with evening@el30 = 6.71.

## 7. Walker F0/F1 wording rule

- Walker-LowCost **F1** is the primary low-cost comparator for degradation, gap, and Table 3/5 headline numbers.
- Walker **F0** values (e.g. `Walker_F0_el30=0.465` in JSON, audit-only) must not be presented as Walker F1 results.
- Any F0/F1 distinction must be explicit in footnotes or §2 methodology.

## 8. TCF wording rule

- TCF idx0004 may be shown as **26.4×** in tables.
- In prose, prefer “approximately 26×” or “approximately 26.4×”.
- Do not over-interpret decimal precision because the spatial denominator is near 0.03.

## 9. Cost wording rule

Cost values are early-stage LCC / BOE / cost-proxy estimates.

Do not write them as vendor quotes or final procurement prices.

## 10. Manuscript writing rule

- Start from `paper_numbers_final.json` and LaTeX tables in `tables_latex/`.
- Use `paper/WRITING_SOURCE_OF_TRUTH.md` and `paper/MANUSCRIPT_START_CHECKLIST.md` before drafting §4–§6.
- Do not rerun `build_paper_package.m` or Phase executors for new numbers without a full audit cycle.
- Report conditional RNFC advantage (phase-aware, environment-specific), not universal superiority over all Walker configurations.
