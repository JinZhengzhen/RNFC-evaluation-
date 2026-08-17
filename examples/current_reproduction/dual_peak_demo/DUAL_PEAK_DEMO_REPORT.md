# DUAL PEAK DEMO REPORT
Task: TASK-REPORT-DUAL-PEAK-PDOP-AND-FIGURE-POLISH-20260817
Repo HEAD: 459913b3e591cf64c11fd6fe01399f7a6f94df98
Run timestamp UTC: 2026-08-17 13:08:55
Result level: REPORT_ONLY_SHORT_REPRODUCTION_DEMO; NOT_PUBLICATION_GRADE; NOT_FORMAL_SCIENCE_RESULT; TOE_MAX_AGE_PROVISIONAL

## Fixed candidates
SAME_FIXED_CANDIDATES_BOTH_WINDOWS = YES

## Gates
DUAL_PEAK_RUN_COMPLETED = YES
INPUT_CONTRACT_MATCH = YES
NON_PERIODIC_PROPAGATION_CONFIRMED = YES
MORNING_TOE_OK = YES
EVENING_TOE_OK = YES
MORNING_PDOP_VALID = YES
EVENING_PDOP_VALID = YES
MAIN_FIGURE_READY_FOR_STAGE_REPORT = YES
AUX_FIGURE_READY_FOR_STAGE_REPORT = YES

## Geometry sanity
MORNING_GEOMETRY_VALID = YES
EVENING_GEOMETRY_VALID = YES

| window | system | mean | min | max | zero_fraction |
|---|---|---|---|---|---|
| morning | RNFC | 0.0000 | 0.0000 | 0.0000 | 1.0000 |
| morning | Walker | 2.2769 | 0.8000 | 3.4000 | 0.0000 |
| evening | RNFC | 1.9231 | 0.0000 | 2.8000 | 0.2308 |
| evening | Walker | 0.2308 | 0.0000 | 1.0000 | 0.6154 |

## Diagnostics

| window | system | finite_PDOP_fraction_pct | PDOP_median | PDOP_p95 | mean_BDS | mean_RNFC_LEO | mean_Walker_LEO |
|---|---|---|---|---|---|---|---|
| morning | BDS-only | 100.00 | 2.0952 | 2.5770 | 0.3507 | 0.0000 | 0.0000 |
| morning | RNFC+BDS | 100.00 | 2.0952 | 2.5770 | 0.3507 | 0.0000 | 0.0949 |
| morning | Walker+BDS | 100.00 | 1.7987 | 2.5689 | 0.3507 | 0.0000 | 0.0949 |
| evening | BDS-only | 100.00 | 1.6499 | 2.2420 | 0.4318 | 0.0000 | 0.0000 |
| evening | RNFC+BDS | 100.00 | 1.5985 | 1.9613 | 0.4318 | 0.0801 | 0.0096 |
| evening | Walker+BDS | 100.00 | 1.6499 | 2.2420 | 0.4318 | 0.0801 | 0.0096 |

## RNFC service difference
- Morning RNFC LEO mean = 0.0000 (zero_fraction 1.0000)
- Evening RNFC LEO mean = 1.9231 (zero_fraction 0.2308)

## Walker service difference
- Morning Walker LEO mean = 2.2769 (zero_fraction 0.0000)
- Evening Walker LEO mean = 0.2308 (zero_fraction 0.6154)

## Runtime / interface issues
- NONE

## Safety-limited report language
- This report covers the fixed RNFC and Walker candidates only.
- Results apply to the fixed date 2025-05-06 and the two fixed commute windows.
- This is a report-only short reproduction demo, not a formal or publication-grade result.
- TOE max-age 2.0 h remains diagnostic and provisional.
- No general RNFC versus Walker conclusion is made.
