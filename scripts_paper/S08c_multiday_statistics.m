function S08c_multiday_statistics()
%S08c_multiday_statistics  Engineering: multi-day stats aggregation (framework).
%
%   Input: per-day outputs from S08b. Result level: engineering.

fprintf('=== S08c: Multi-Day Statistics ===\n');
fprintf('Status: FRAMEWORK ONLY\n\n');

fprintf('Statistical methods:\n');
fprintf('  Mean: arithmetic mean across 7 days\n');
fprintf('  Std:  sample standard deviation (N-1)\n');
fprintf('  CI:   t-distribution 95%% (t_0.025,6 = 2.447)\n');
fprintf('  CI:   mean ± t * std / sqrt(7)\n\n');

fprintf('Pilot consistency check:\n');
fprintf('  Null hypothesis: pilot day drawn from same distribution\n');
fprintf('  Test: is pilot value within 7-day [mean ± 2σ]?\n');
fprintf('  If outside: FLAG for discussion (not discard)\n\n');

fprintf('Scale effect analysis:\n');
fprintf('  For each Ns: improvement%% = (BDS - Hybrid) / BDS * 100\n');
fprintf('  Fit: improvement vs Ns → power law? linear? logistic?\n');
fprintf('  Superlinearity test: ratio(Ns2/Ns1) vs (improvement2/improvement1)\n');
fprintf('  If ratio > Ns2/Ns1 → superlinear confirmed\n\n');

fprintf('Conditional gain stability:\n');
fprintf('  Per day: gain(vis>=3) - gain(vis>=1)\n');
fprintf('  Check: is the gap consistent across 7 days?\n');
fprintf('  If CV < 0.3 → stable; if CV > 0.5 → unstable\n\n');

fprintf('Engineering-to-paper promotion criteria:\n');
fprintf('  1. 7-day RNFC best > Walker best: in >= 6/7 days\n');
fprintf('  2. Ranking stability: top-3 candidates same in >= 5/7 days\n');
fprintf('  3. Superlinearity: confirmed in >= 5/7 days\n');
fprintf('  4. Pilot within 2σ of 7-day distribution\n');
fprintf('  All 4 met → proceed to paper_candidate level\n');

fprintf('\n=== S08c: FRAMEWORK COMPLETE ===\n');
end
