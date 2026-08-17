# GRID TIME CONTRACT CHECK
Task: TASK-REPORT-MATLAB-RUNTIME-PREFLIGHT-20260817
Generated UTC: 2026-08-17 12:18:12Z
MATLAB version: 9.13.0.2166757 (R2022b) Update 4
Repo root: <PROJECT_ROOT>

## Region / grid
- coverage.load_region("China_Coastal_Corridor") returned CCEC polygon region
- coverage.make_grid(region, 5, 5, "latlon") used as pilot_3x3-scale diagnostic
- n_grid_points: 5
- lat_range_deg: 25.7000 to 40.7000
- lon_range_deg: 118.5000 to 123.5000
- units: lat/lon radians in grid.lat/grid.lon; alt meters; weights m2
- coordinate convention: geodetic WGS-84 latitude/longitude, lon positive east
- grid contract (lat/lon/alt/weights present, equal sizes, finite, positive weights): YES

## Time contract
- t0 = 2025-05-05T00:00:00Z (UTC)
- dt target = 10 min; final simulation span is NOT frozen this round
- future target span = 2-6 h (unfrozen)
- diagnostic t_arr used 2 h at 10 min cadence for contract validation only
- time contract (UTC, uniform 10 min, starts at t0): YES

No compute_access and no long propagation were executed.

## Gate
GRID_TIME_CONTRACT_OK = YES
