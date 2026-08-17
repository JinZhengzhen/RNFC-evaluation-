# Manuscript Start Checklist

Use before drafting formal manuscript body text. Confirm each item against `paper/WRITING_SOURCE_OF_TRUTH.md` and `data/paper_results/paper_package/`.

## Numeric authority

- [ ] Use `paper_numbers_final.json` as the only numeric authority.
- [ ] Start manuscript drafting from writing source-of-truth seal commit `0683c3f`.
- [ ] Treat `e41d927` as the audit/provenance correction layer, not the final writing seal.
- [ ] Do not use legacy values from old V31 text.

## Required result blocks

- [ ] Section 4.1 uses F1-consistent blockage sensitivity.
- [ ] Section 4.2 reports both Wilcoxon tests: p=0.0040 and p=0.0285.
- [ ] Section 4.3 explains peak-window concentration and TCF.
- [ ] Section 4.4 explains leo_vis physical mechanism.
- [ ] Section 5.3 explains LCC and gain/MUSD.
- [ ] Conclusion reports conditional advantage, not universal RNFC superiority.

## Must-use final numbers

- [ ] Walker F1 @el30 = 0.2157% / 0.216%.
- [ ] RNFC idx0001 all@el30 = 4.13%.
- [ ] RNFC idx0001 evening@el30 = 6.71%.
- [ ] Walker degradation = 91.9%.
- [ ] RNFC degradation = 15.4%.
- [ ] Ratio = 6.03×.
- [ ] Gap = 3.92 pp.
- [ ] leo_vis = 4.55×.
- [ ] TCF idx0001 = 3.02×.
- [ ] TCF idx0004 = 26.4×.
- [ ] Walker TCF = 0.43×.
- [ ] LCC = 123.51 vs 116.10 MUSD.
- [ ] Efficiency = 18.0× / 4.4×.

## Forbidden final-claim numbers

- [ ] Do not use 82.8%.
- [ ] Do not use 5.4×.
- [ ] Do not use 3.67 pp.
- [ ] Do not use 0.46% as Walker F1 el30.
- [ ] Do not use leo_vis 3.50× / 2.18×.

## Wording constraints

- [ ] Do not claim RNFC universally beats Walker.
- [ ] Write Walker-Free as upper bound only.
- [ ] Write Walker-LowCost as the main low-cost comparator.
- [ ] Keep normal and urban_blockage results separate.
- [ ] Explain F0/F1 distinction.
- [ ] Explain cost as early-stage LCC / BOE / proxy.
- [ ] Explain 7d vs 14d stability scope.
