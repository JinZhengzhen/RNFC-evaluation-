# Current Reproduction (Report Only)

Status: **REPORT-ONLY. NOT FORMAL PAPER RESULT.**

These demos reproduce the current core MATLAB chain with explicit inputs (explicit BRDM files, explicit candidate IDs, explicit grid/time). They do not read `last_run.txt`, `latest.txt`, or `max(datenum)`, and they write outputs outside the repository.

## Contents

- `report_short_demo/` - 2 h short demo (2026-08-17 12:41:39Z), 5 CCEC points, BDS-only / RNFC+BDS / Walker+BDS.
- `dual_peak_demo/` - fixed-date dual-peak demo (2026-08-17 13:08:55Z), morning and evening windows, non-periodic propagation.

Each folder contains:

- The run script.
- Input contract JSON.
- Provenance JSON.
- Metrics CSV.
- Result report MD.
- Selected final figures.

## How to run

See `QUICK_START.md` section C for exact `DEMO_REPO_ROOT`, `DEMO_OUT_DIR`, and `DEMO_AUX_CSV` commands.

## Known limits

- `TOE max_age_hours=2.0` is provisional, not scientifically frozen.
- The short demo RNFC idx0001 window has zero LEO-visible satellites at the fixed 2 h window (geometric gap); do not generalize.
- The dual-peak demo covers one fixed date and two windows only.
- No general RNFC-vs-Walker conclusion should be drawn from either demo.
