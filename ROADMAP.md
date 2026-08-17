# ROADMAP

Only the three phases that matter most for the next scientific step are listed.

## P0 FORMAL FOUNDATION

- Multiday BRDM wired into the formal chain with explicit file list / DOY range / data asset id and SHA256.
- Per-epoch TOE selection wired through `ephemeris_mode="multiday"` with a human-approved TOE contract (direction, max age, boundary, missing-record behavior).
- Health filtering and BDS-3 PRN count reconciled.
- Explicit provenance everywhere: no `max(datenum)`, no `last_run.txt`, no `latest.txt` as machine input; manifest written through the paper manifest gate.
- Strong/fair Walker baseline definition and search policy.

## P1 FALSIFICATION

- RNFC vs Same-Ns optimized Walker, with identical data, evaluator, clock model, and comparable search space.
- Morning and evening commute windows under normal and blockage conditions.
- SP3 validation of the BDS broadcast ephemeris chain.
- Small WLS sanity chain to confirm the positioning-error pathway.

## P2 FORMAL CAMPAIGN

- Freeze candidates and all config values.
- Multi-day formal campaign with explicit run IDs and held-out/robustness checks.
- HPE/VPE outputs.
- Publication-grade evidence package with full provenance.

## Not before P0

- Do not start formal 7d/14d campaigns.
- Do not treat the current low-cost Walker instance as the baseline.
- Do not use the sealed V32 numbers as fresh formal evidence without resolving ISSUE-02.
