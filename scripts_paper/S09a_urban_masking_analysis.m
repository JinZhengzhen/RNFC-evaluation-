function S09a_urban_masking_analysis()
%S09a_urban_masking_analysis  Deep-dive: urban elevation masking (framework).
%
%   Result level: engineering — not authorized under Round 07B limited scope.

fprintf('=== S09a: Urban Masking Analysis ===\n');
fprintf('Status: FRAMEWORK ONLY\n\n');

el_masks = [10, 30, 50];

fprintf('Elevation masks to test:\n');
for i = 1:numel(el_masks)
    fprintf('  el_min = %d° — %s\n', el_masks(i), local_mask_description(el_masks(i)));
end

fprintf('\nKey hypothesis:\n');
fprintf('  At el=50°: BDS visible drops to ~6-8 sats\n');
fprintf('  → BDS-only PDOP degrades significantly\n');
fprintf('  → LEO high-elevation passes become more valuable\n');
fprintf('  → Hypothesis: urban masks may amplify conditional LEO benefit;\n');
fprintf('     must be evaluated with solvable-epoch ratios (framework-only).\n');

fprintf('\n=== S09a: FRAMEWORK COMPLETE ===\n');
end

function desc = local_mask_description(el)
if el <= 10
    desc = 'Open sky (baseline)';
elseif el <= 30
    desc = 'Light urban / suburban';
else
    desc = 'Deep urban canyon';
end
end
