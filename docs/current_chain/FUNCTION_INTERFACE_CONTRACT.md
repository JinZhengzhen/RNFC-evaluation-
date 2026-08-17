# FUNCTION_INTERFACE_CONTRACT

Static interface contract recovered from source. Dimensions/units are taken from function headers and implementation. MATLAB was not run.

## BDS / ephemeris layer

| Function | File | Signature | Inputs | Outputs | Dimensions / units | Coordinates / time | Actual callers | Alternatives / notes |
|---|---|---|---|---|---|---|---|---|
| load_gnss_almanac | +navperf/load_gnss_almanac.m | alm = load_gnss_almanac(file, sys) | file (string), sys "BDS"/"GPS" | Nx1 struct | N records; angles rad; sqrtA sqrt(m); toa s; epoch_utc/toe_utc UTC | BDS/GPS week seconds -> UTC; RINEX or YUMA | S09C, root s03/s09, scripts_paper, tests | single-file only; load_multiday_brdm is the multi-file wrapper |
| load_multiday_brdm | +navperf/load_multiday_brdm.m | [almRaw, file_info] = load_multiday_brdm(file_input, system_filter) | cell path list or cfg struct; "BDS" | almRaw, file_info | almRaw Nx1; file_info per file; sha256 hex | UTC | tests/paper_multiday_data_test.m | NOT called by S09C |
| select_unique_almanac_records | +navperf/select_unique_almanac_records.m | [almOut, audit] = select_unique_almanac_records(alm, refTime) | alm, refTime UTC | one record per PRN, audit table | N_unique x 1; audit: PRN, selected_index, records_for_prn, abs_epoch_delta_s | UTC | S09C, root s03/s09, scripts_paper | nearest absolute, no age limit |
| select_ephemeris_by_toe | +navperf/select_ephemeris_by_toe.m | [eph_index, validity_mask, prn_list, diagnostics] = select_ephemeris_by_toe(almRaw, t_arr, max_toe_age_hours) | almRaw with toe_utc, t_arr UTC, max age h | eph_index Nprn x Nt, validity_mask, prn_list, diagnostics | index 0=invalid; hours | UTC | navperf.gnss_visibility_multiday, tests | not called by S09C; default max age 2.0 h provisional |
| filter_bds3_prn | +navperf/filter_bds3_prn.m | [almOut, keep] = filter_bds3_prn(alm) | alm | filtered alm, keep logical | PRN ranges 19-46, 59-62 | none | S09C local_filter_bds3, root s03/s09, tests | result is 29 PRNs on current BRDM |
| filter_healthy_almanac | +navperf/filter_healthy_almanac.m | [almOut, keep] = filter_healthy_almanac(alm) | alm | filtered alm, keep logical | health text/numeric rule | none | root s09/s03, tests | not called by S09C |
| classify_bds_orbits | +navperf/classify_bds_orbits.m | types = classify_bds_orbits(alm) | alm | GEO/IGSO/MEO/UNKNOWN string | a km, i deg thresholds | none | load_gnss_almanac, bds_broadcast_position | used for GEO branch |
| bds_broadcast_position | +navperf/bds_broadcast_position.m | [r_ecef, v_ecef] = bds_broadcast_position(eph, t_utc) | single BDS eph, t_utc UTC | r_ecef 3xNt, v_ecef empty | m; rad; s | BDS ICD ECEF | navperf.gnss_visibility single BDS path, tools | v_ecef not implemented |
| bds_almanac_simplified | +navperf/bds_almanac_simplified.m | r_ecef = bds_almanac_simplified(eph, t_utc) | eph, t_utc | r_ecef 3xNt | m | legacy ECEF | tests/regression | legacy simplification, not used by S09C |

## Visibility / access / DOP layer

| Function | File | Signature | Inputs | Outputs | Dimensions / units | Coordinates / time | Actual callers | Alternatives / notes |
|---|---|---|---|---|---|---|---|---|
| gnss_visibility | +navperf/gnss_visibility.m | visGNSS = gnss_visibility(alm, grid, t_arr, opts) | alm, grid, t_arr UTC, opts | visible/elevation/meta.sat_ecef | visible Ngrid x Nsat x Nt logical; elevation rad; sat_ecef 3 x Nsat x Nt m | ECEF/ENU, UTC | S09C, root s03/s09, tests | supports ephemeris_mode single/multiday; S09C uses single |
| compute_access | +coverage/compute_access.m | [accessTab, sky] = compute_access(constellation, grid, t_arr, opts) | constellation, grid, t_arr UTC, opts | accessTab visible/elevation/meta.sat_ecef | Ngrid x Nsat x Nt logical/rad; 3 x Nsat x Nt m | ECI/ECEF/ENU, UTC | S09C, root scripts, legacy s03/s05, tests | needs store_sat_ecef=true for DOP |
| geometry_matrix | +navperf/geometry_matrix.m | H = geometry_matrix(sat_pos_ecef, user_pos_ecef, opts) | 3xNsat ECEF, 3x1 ECEF, system_id | H | Nsat x (3+Nclk) | ENU or ECEF | navperf.dop_timeseries | clock_per_system true/false |
| compute_DOP | +navperf/compute_DOP.m | dop = compute_DOP(H) | H | GDOP/PDOP/HDOP/VDOP/TDOP, Nsat | Inf when rank deficient / GDOP>1000 | ENU when H is ENU | navperf.dop_timeseries | |
| dop_timeseries | +navperf/dop_timeseries.m | dopTab = dop_timeseries(accessLEO, accessGNSS, grid, t_arr, opts) | access tables, grid, t_arr UTC, opts | dopTab.PDOP/GDOP/HDOP/VDOP/TDOP/Nsat_visible | Ngrid x Nt | ENU default | S09C, root s03/s09, scripts_paper, opt.objective_navperf | requires .meta.sat_ecef on both access tables |
| compute_peak_window_metrics | +navperf/compute_peak_window_metrics.m | metrics = compute_peak_window_metrics(pdop_mat, t_vec, peak_cfg, bds_pdop_mat, leo_acc) | pdop Ngrid x Nt, t_vec, peak_cfg | metrics struct | scalar per metric | Asia/Shanghai hours | S09C, S09C_peak_window | commute.peak_events format mismatch falls back to hour mask |

## Orbit / constellation layer

| Function | File | Signature | Inputs | Outputs | Dimensions / units | Coordinates / time | Actual callers | Notes |
|---|---|---|---|---|---|---|---|---|
| propagate_J2_mean | +orbit/propagate_J2_mean.m | coe_t = propagate_J2_mean(coe0, t_arr, opts) | coe0 struct, t_arr seconds | coe_t.a/e/i/RAAN/argp/M | a m, e -, angles rad | mean COE | coverage.compute_access | include_J2 default true |
| eci2ecef_matrix | +orbit/eci2ecef_matrix.m | R = eci2ecef_matrix(t_utc, opts) | UTC datetimes | 3x3xN rotation | rad | J2000 ECI -> ECEF | coverage.compute_access | simplified IAU-76/FK5 |
| kep2cart | +orbit/kep2cart.m | [r,v] = kep2cart(coe, mu) | coe struct, mu | r/v | m, m/s | inertial frame | coverage.compute_access, gnss_visibility legacy | |
| repeat_period | +orbit/repeat_period.m | Tr = repeat_period(Np, Nd) | Np, Nd | Tr | s | RGT | coverage.compute_access | |
| rgt_semi_major_axis | +orbit/rgt_semi_major_axis.m | a = rgt_semi_major_axis(Np, Nd, i, opts) | Np,Nd,i | a | m | RGT | S09B/C0, s04/s05, objective_navperf | |
| enumerate_all | +rnfc/enumerate_all.m | constSet = enumerate_all(Ns, NpNd, opts) | Ns, [Np,Nd], opts | RNFC params struct array | params fields | none | s01, S09C0, S09C, S09A2, tests | deduplicate default true |
| params_to_constellation | +rnfc/params_to_constellation.m | c = params_to_constellation(params, orbit_common) | params, orbit_common a/e/i/argp | c.sats, c.epoch_utc | a m, angles rad | epoch UTC | s01, s03 legacy, S09C, S09C0, tests | epoch default 2025-01-01; callers override |
| build_walker_delta | +validate/build_walker_delta.m | c = build_walker_delta(Ns,P,S,F,a,e,i,argp,epoch_utc) | Walker delta params | c.sats | a m, angles rad | epoch UTC | s03c, s05 legacy, S09C, S09C0, tests | requires P*S=Ns |
| apply_global_offsets | +constellation/apply_global_offsets.m | cOut = apply_global_offsets(cIn, dRAAN_deg, dM_deg) | constellation, degrees | shifted constellation | degrees input, rad internally | none | S09C, S09A2, root s03 scripts | |
| load_region | +coverage/load_region.m | region = load_region(name) | region key | region struct polygon/lat_range | degrees | geographic | S09C ccec_poly, S09A2, legacy | CCEC is hand-curated polygon |
| make_grid | +coverage/make_grid.m | grid = make_grid(region, dlat, dlon, mode) | region, spacing deg, mode | grid.lat/lon rad, alt m, weights m^2 | m, rad, m^2 | WGS-84 | S09C ccec_poly, S09A2, legacy | alt default 0 |

## Serialization / governance layer

| Function | File | Signature | Inputs | Outputs | Notes |
|---|---|---|---|---|---|
| write_result_manifest | scripts_paper/paper_utils/write_result_manifest.m | manifestPath = write_result_manifest(manifestIn, repoRoot) | manifest struct | result_manifest.json | required fields: run_id, result_level, data_asset_id, evaluator_version, clock_model; S09C does not use it |
| result_manifest_writer | scripts_paper/paper_utils/result_manifest_writer.m | alias | same | same | S09A2/S09C0 use it |
| dop_evaluator_version | +navperf/dop_evaluator_version.m | v = dop_evaluator_version() | none | 'navperf_dop_v1_lsq_20250517' | S09C manifest does not record it |
| peak_events | +commute/peak_events.m | events = peak_events(t_arr, windowSpec) | t_arr, windowSpec tz/intervals | table with event_type and mask | compute_peak_window_metrics expects logical/numeric; warning + fallback in current code |
