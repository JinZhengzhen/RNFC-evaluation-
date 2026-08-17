# Data

## 1. Where the original data lives

The full source dataset is not copied into this handoff. It lives in the source repository at:

```text
<LEGACY_PROJECT_ROOT>/data/gnss_almanac/     BRDM00DLR_S_2025<DOY>0000_01D_MN.rnx  (DOY125-138, ~102 MB)
<LEGACY_PROJECT_ROOT>/data/raw/brdm/2025/     BRDM .gz archive (14 files, ~17 MB)
<LEGACY_PROJECT_ROOT>/data/raw/sp3/cod_mgex/2025/  SP3 .gz archive (14 files, ~12.7 MB)
<LEGACY_PROJECT_ROOT>/data/paper_results/       run outputs (~313 MB, excluded)
```

## 2. Filename rule

BRDM files follow the DLR/IGS merged RINEX naming convention:

```text
BRDM00DLR_S_2025<DOY>0000_01D_MN.rnx
```

Example: DOY125 = `BRDM00DLR_S_20251250000_01D_MN.rnx`.

## 3. Current verified use

The 2026-08-17 runtime preflight and report-only demos used exactly two files:

| File | DOY | SHA256 |
|---|---|---|
| `data/gnss_almanac/BRDM00DLR_S_20251250000_01D_MN.rnx` | 125 | `dbc01dc9716ab1a63e62b33a9290c2e153d091aac36ff27537b1568f049acfd7` |
| `data/gnss_almanac/BRDM00DLR_S_20251260000_01D_MN.rnx` | 126 | `522a30d2bcb788635fe643efce253afd276ac2e48eda02566938b170fe0b9647` |

## 4. Current demo date

- Short demo simulation epoch: 2025-05-05T00:00:00Z.
- Dual-peak demo date: 2025-05-06 (morning and evening commute windows in Asia/Shanghai).

## 5. Where BRDM / SP3 should be placed

- BRDM: `<PROJECT_ROOT>/data/gnss_almanac/`
- BRDM raw archive: `<PROJECT_ROOT>/data/raw/brdm/2025/`
- SP3: `<PROJECT_ROOT>/data/raw/sp3/cod_mgex/2025/`

## 6. Git LFS

- The 2-day demo subset in this handoff is small (~16 MB) and fine for regular Git.
- If the full 14-day BRDM + SP3 set is later added, Git LFS is recommended (~132 MB total, individual files 0.7-8.1 MB).

## 7. Included in this handoff

- `data/gnss_almanac/` - DOY125 + DOY126 only.
- `data/region_shapes/` - GBA GeoJSON inputs.
- `test_data/` - `compute_access_geo_beijing.mat` unit fixture.
- `tests/fixtures/` - `bds_broadcast_truth_sp3.csv` SP3 truth fixture and other small fixtures.

## 8. Excluded by design

- Full BRDM DOY127-138.
- BRDM `.gz` and SP3 `.gz` archives.
- All `data/paper_results/` run trees and sealed V32 package.
- `data/results/` legacy `.mat` files.
