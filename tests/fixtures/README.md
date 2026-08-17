# Test fixtures

## BDS broadcast truth validation

Expected path: `tests/fixtures/bds_broadcast_truth_sp3.csv`

Columns (when added):

- `prn` — BDS PRN
- `t_utc` — ISO-8601 UTC epoch
- `ecef_x_m`, `ecef_y_m`, `ecef_z_m` — independent truth ECEF (SP3 or survey-grade golden)

**Status**: Not present in repository. `paper_bds_broadcast_truth_validation_test` remains **Incomplete** until an independent fixture is supplied.

Do **not** store parser self-output as golden values.
