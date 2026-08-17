# Data Boundary Review

## A. Manuscript-authoritative files

The manuscript may directly use the following files as writing sources:

- `paper/WRITING_SOURCE_OF_TRUTH.md`
- `paper/MANUSCRIPT_START_CHECKLIST.md`
- `data/paper_results/paper_package/paper_numbers_final.json`
- `data/paper_results/paper_package/tables_latex/table3_pdop_gain_summary.tex`
- `data/paper_results/paper_package/tables_latex/table4_wilcoxon.tex`
- `data/paper_results/paper_package/tables_latex/table5_peak_window.tex`
- `data/paper_results/paper_package/tables_latex/table6_tcf.tex`
- `data/paper_results/paper_package/tables_latex/table7_cost_perf.tex`
- `data/paper_results/paper_package/tables_latex/tables_all_input.tex`
- `data/paper_results/paper_package/evidence_chain/paper_evidence_chain.md`
- `data/paper_results/paper_package/RUN_REGISTRY.md`
- `data/paper_results/paper_package/submission_checklist.md`
- `data/paper_results/paper_package/figures_meta/figure_metadata.csv`
- `data/paper_results/paper_package/figures_meta/fig6_tcf_scatter_el30.png`
- `data/paper_results/paper_package/BUILD_SUMMARY.txt`

## B. Evidence-only files

The following files or directories are for provenance, audit, or verification only. They should not independently introduce new manuscript numbers:

- `data/paper_results/paper_package/audit_report/math_audit.csv`
- `data/paper_results/paper_package/audit_report/math_audit.txt`
- `data/paper_results/paper_package/tables_csv/table3_master.csv`
- `data/paper_results/paper_package/tables_csv/math_audit_summary.csv`
- `data/paper_results/v29_s09c_ccec_20260523T060759Z/peak_window_summary.csv`
- `data/paper_results/v29_s09c_ccec_20260523T121715Z/phase_d3/spatial_summary_d3.csv`
- `data/paper_results/v29_s09c_ccec_20260523T121715Z/phase_d3/temporal_concentration_factor.csv`
- `data/paper_results/v29_s09c_ccec_20260523T123817Z/p2_leo_vis_summary.csv`
- `data/paper_results/v29_s09c_ccec_20260523T093412Z/dop_ranking_all.csv`
- `data/paper_results/v20_correction/`
- `scripts_paper/S09D_tcf_d3.m`

## C. Referenced raw run directories

Only the following raw run directories are referenced by the source-of-truth, RUN_REGISTRY, evidence chain, or figure metadata:

- `data/paper_results/v29_s09c_ccec_20260523T060759Z/`
- `data/paper_results/v29_s09c_ccec_20260523T093412Z/`
- `data/paper_results/v29_s09c_ccec_20260523T121715Z/`
- `data/paper_results/v29_s09c_ccec_20260523T123817Z/`
- `data/paper_results/v20_correction/`

Dependency directories mentioned by RUN_REGISTRY but not used as direct manuscript result sources:

- `data/paper_results/v29_s09c0_materialization_20260519T154909Z/`
- `data/paper_results/v29_s09a2_geometry_prescreen_20260520T042513Z/`

## D. Legacy / process / do-not-use-by-default data

The following categories must not be used for manuscript conclusions unless a future full audit explicitly promotes them:

- Other `v29_s09c_ccec_*` pilot or diagnostic runs not listed in Section C.
- `data/paper_results/v29_s09c_ccec_20260523T060759Z/phase_d3/`, because RUN_REGISTRY marks it as a non-authoritative D3 copy.
- `20260516T*` to `20260522T*` dry-run, smoke-test, or unittest outputs.
- `unittest_s03_*`, `unittest_s09*`, and similar unit-test output directories.
- `latest.txt`, `last_run.txt`, or similar moving pointer files.
- Old V31 manuscript values or any values listed in the deprecated numeric blacklist.
- Any untracked, unaudited, or newly generated result not referenced by the writing source-of-truth.

## E. Current working-tree caveat

At the time of this review, the repository contains many unrelated modified or untracked files. These must not be cleaned, deleted, committed, or interpreted as manuscript evidence unless explicitly reviewed later.

## F. Manuscript rule

Manuscript drafting must follow this priority order:

1. `paper/WRITING_SOURCE_OF_TRUTH.md`
2. `paper/MANUSCRIPT_START_CHECKLIST.md`
3. `data/paper_results/paper_package/paper_numbers_final.json`
4. `data/paper_results/paper_package/tables_latex/`
5. `data/paper_results/paper_package/evidence_chain/paper_evidence_chain.md`
6. `data/paper_results/paper_package/RUN_REGISTRY.md`
7. Raw Phase CSVs only when explicitly referenced by the above files

Unreferenced legacy runs must not enter manuscript claims, abstract, conclusions, or tables.
