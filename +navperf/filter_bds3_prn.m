function [almOut, keep] = filter_bds3_prn(alm)
%FILTER_BDS3_PRN  Keep the main BDS-3 PRN range used by this project.
%
%   The project baseline treats C19-C46 plus C59-C62 as the BDS-3 subset for
%   GBA augmentation studies. Full-BDS audits should be saved separately.

arguments
    alm (:,1) struct
end

if isempty(alm)
    almOut = alm;
    keep = false(0, 1);
    return
end
if ~isfield(alm(1), 'prn')
    error('TWRNFC:navperf:InvalidInput', 'alm entries must include .prn.');
end

prn = double([alm.prn].');
keep = (prn >= 19 & prn <= 46) | (prn >= 59 & prn <= 62);
almOut = alm(keep);

end
