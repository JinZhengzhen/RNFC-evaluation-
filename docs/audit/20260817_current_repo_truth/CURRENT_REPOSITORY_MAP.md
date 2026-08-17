# CURRENT_REPOSITORY_MAP - 2026-08-17

Classification is based on live file paths and repo policy docs.

| Category | Paths | Live count | Notes |
|---|---|---|---|
| Core scientific source | +orbit, +rnfc, +coverage, +navperf, +tempwin, +focus, +commute, +cost, +opt, +io, +validate, +viz, +constellation | 97 package .m | Core MATLAB packages |
| Simulation entries (Tier-2 root) | s00..s12 root scripts, setup_paths.m, run_all_tests.m | 21 .m | README says Tier-2 diagnostic, not paper entry |
| Paper candidate entries | scripts_paper/S*.m, scripts_paper/paper_utils | 40 .m | README says only candidate paper entry; S00/S01 precheck only |
| Legacy isolated entries | scripts_legacy/s02,s03,s05 | 3 .m | Isolated; not default paper entry |
| Other scripts | scripts/print_dop_baseline.m | 1 .m | Diagnostic |
| Configuration | configs/*.yaml | 5 | ccec_dualpeak, ccec_grid, cost_model, gba_dualpeak, gba_morningpeak |
| BDS broadcast data | data/gnss_almanac/BRDM*.rnx, data/raw/brdm/2025/*.gz | 14 + 14 | DOY 125-138 continuous |
| SP3 truth data | data/raw/sp3/cod_mgex/2025/*.gz | 14 | Not wired into S09C |
| Region shapes | data/region_shapes/*.geojson | 2 | GBA only; CCEC polygon is code-defined in coverage.load_region |
| Legacy/intermediate results | data/results/*.mat, figures/*.pdf | 5 + 6 | Legacy archive; not publication evidence |
| Paper result candidate/evidence | data/paper_results/paper_package/, data/paper_results/v20_correction/ | sealed | V32 read-only layer |
| Historical V29 run outputs | data/paper_results/v29_* | 40 v29_s09c_ccec dirs plus others | 4 authoritative runs listed in RUN_REGISTRY |
| Unit/verification outputs | data/paper_results/unittest_* | ~1000+ dirs | Not science conclusions |
| Tests | tests/*.m, test_data/*.mat | 105 .m + 1 mat | R0 historical pass only |
| Tools | tools/*.m, tools/project_governance/*.py, tools/cursor_bridge/*.py | 20 .m + 8 py + bridge | Includes forbidden tools/build_paper_package.m |
| Governance docs | AGENTS.md, ops/, docs/project_history, docs/contributions, docs/audits, docs/policies | 160 ops files + 64 docs files | Current authority in ops/PROJECT_STATE.md |
| Project control / restart evidence | project_control/restart_2026_07/20260714_113720/ | R0 bundle | Historical restart audit, not current task |
| Review/export mirror | _AI_REVIEW_EXPORT/REVIEW_REPO/ | 387 files, 261 .m | External AI review mirror; 260 basenames shared with core |
| Path vestige | Users/lyx/Desktop/LEO-RNFC-新版代码/ | 1 file | 0-byte vestige from old absolute path mapping |
| Runtime caches | __pycache__/, tools/*/__pycache__/ | 8 .pyc | Python cache only |
| Nested repositories | none | - | Only root .git found |

Entry competition risk: root s*.m, scripts_paper/S*.m, scripts_legacy/*.m and tools/run_*.m all look like runnable entry points. Repo policy says only scripts_paper is the candidate paper entry; root s*.m remain Tier-2 unless promoted.
