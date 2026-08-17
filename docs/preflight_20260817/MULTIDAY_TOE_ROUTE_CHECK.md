# MULTIDAY TOE ROUTE CHECK
Task: TASK-REPORT-MATLAB-RUNTIME-PREFLIGHT-20260817
Generated UTC: 2026-08-17 12:18:12Z
MATLAB version: 9.13.0.2166757 (R2022b) Update 4
Repo root: <PROJECT_ROOT>

## load_multiday_brdm({DOY125,DOY126},"BDS")
- load_ok: YES
- merged_record_count: 2320
- unique_epoch_count: 48
- unique_toe_count: 48
- unique_prn_count: 48
- file_info returned with path/filename/n_records/n_bds_records/n_unique_prn/date_start/date_end/sha256/size_bytes: YES

## select_ephemeris_by_toe (diagnostic t_arr, max_toe_age_hours=2.0)
- selection t_arr (cross-day diagnostic) = [2025-05-05T00:00:00Z; 2025-05-05T02:00:00Z; 2025-05-06T02:00:00Z]
- prn_count: 48
- valid_selection_count: 144
- overall_coverage_pct: 100.00
- selection_ok: YES

## gnss_visibility with ephemeris_mode="multiday"
- visibility t_arr (uniform diagnostic) = [2025-05-05T00:00:00Z; 2025-05-05T02:00:00Z; 2025-05-05T04:00:00Z]
- minimal_call_ok: YES
- returned meta.ephemeris_mode="multiday": YES
- returned meta.prn_list present: YES

## Static route evidence
- +navperf/gnss_visibility.m lines 37-38 dispatch to gnss_visibility_multiday when ephemeris_mode=="multiday"
- +navperf/gnss_visibility.m line 204 calls navperf.select_ephemeris_by_toe
- +navperf/gnss_visibility.m line 251 sets meta.ephemeris_mode="multiday"

## Tags
- max_toe_age_hours=2.0: DIAGNOSTIC_VALUE_ONLY
- max_toe_age_hours=2.0: NOT_SCIENTIFICALLY_FROZEN
- max_toe_age_hours=2.0: PROVISIONAL_NOT_APPROVED
- No scientific result was generated from this value.

## Gate
MULTIDAY_TOE_RUNTIME_PATH_OK = YES
