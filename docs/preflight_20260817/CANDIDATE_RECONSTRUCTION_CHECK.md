# CANDIDATE RECONSTRUCTION CHECK
Task: TASK-REPORT-MATLAB-RUNTIME-PREFLIGHT-20260817
Generated UTC: 2026-08-17 12:18:12Z
MATLAB version: 9.13.0.2166757 (R2022b) Update 4
Repo root: <PROJECT_ROOT>

## RNFC: RNFC_Ns24_Np13_Nd1_idx0001
- Ns=24, Np=13, Nd=1, rnfc_candidate_index=1
- a=7578089.69420265 m, e=0.001, i=80 deg, argp=0 deg
- RAAN global offset=90 deg, MA global offset=90 deg
- epoch=2025-05-05T00:00:00Z
- enumerate_all(24,[13 1],deduplicate=true) returned 13 candidates
- reconstruct = rnfc.params_to_constellation(params(1), orbit_common) -> apply_global_offsets(90,90)
- reconstruction_ok: YES

## Walker: WLC_Ns24_P2_S12_F1_RGT13_1
- Ns=24, P=2, S=12, F=1
- a=7578089.69420265 m, e=0.001, i=80 deg, argp=0 deg
- RAAN global offset=0 deg, MA global offset=0 deg
- epoch=2025-05-05T00:00:00Z
- reconstruct = validate.build_walker_delta(24,2,12,1,...) -> apply_global_offsets(0,0)
- reconstruction_ok: YES

Checks applied per constellation: sat count=24, required fields exist, orbit units (m, rad), epoch exact, no NaN, no dimension errors, offset meta correct.
No compute_access and no long propagation were executed.

## Gate
CANDIDATES_RECONSTRUCT_OK = YES
