# CURRENT_RESULTS_DATA_INVENTORY - 2026-08-17

## Sealed / authoritative

| Item | Count / size | Status |
|---|---|---|
| paper_package | present | 17/17 SHA256 match R0 baseline |
| v20_correction | 4 files present | SHA256 match |
| Four authoritative runs | 060759Z, 093412Z, 121715Z, 123817Z | all present with result_manifest.json + campaign_summary.json |
| paper_numbers_final.json | 1544 bytes | commit_hash=59c76b6, abstract_ready=true |

## Run outputs

| Bucket | Count |
|---|---|
| data/paper_results run directories | 1206 |
| v29_s09c_ccec_* | 40 |
| unittest_s07a | 168 |
| unittest_s05b | 145 |
| unittest_s06 | 120 |
| unittest_s05a | 116 |
| unittest_s09b | 116 |
| unittest_s04 | 99 |
| unittest_s03 | 96 |
| unittest_s03b | 93 |
| unittest_s09a | 89 |
| unittest_s09c0 | 33 |
| unittest_s09c1 | 16 |
| unittest_s09d | 15 |
| unittest_s09a2 | 12 |
| v29_s08a_readiness | 7 |
| other v29/verify/202605* | ~50 |

- data/paper_results total files: 6412
- data/paper_results total size: 313.65 MB
- last_run.txt content: v29_s09c_ccec_20260523T123817Z

## Legacy / working

| Path | Content | Classification |
|---|---|---|
| data/results/s01_rnfc_config_pool.mat | 2.0 MB | legacy |
| data/results/s02_coverage_candidates.mat | 4.3 MB | legacy |
| data/results/s03_navperf_candidates.mat | 0.5 MB | legacy |
| data/results/s04_pareto_front.mat | 0.2 MB | legacy |
| data/results/s05_comparison_table.mat | 0.5 MB | legacy |
| figures/s00..s05 | 6 PDFs | legacy/working |

## Raw data

| Path | Count | DOY |
|---|---|---|
| data/gnss_almanac/BRDM*.rnx | 14 | 125-138 |
| data/raw/brdm/2025/*.gz | 14 | 125-138 |
| data/raw/sp3/cod_mgex/2025/*.gz | 14 | 125-138 |
| data/region_shapes/*.geojson | 2 | GBA only |
| test_data/compute_access_geo_beijing.mat | 1 | unit fixture |

## Notes

- RESULT_LEVELS and data/paper_results/README both state official publication-grade result count = 0. The sealed paper_package is the frozen V32 evidence layer, not a newly re-run official-grade campaign.
- No MATLAB run was performed for this audit; all historical test counts are HISTORICAL_ONLY.
