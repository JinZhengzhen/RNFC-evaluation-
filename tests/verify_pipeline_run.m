%% verify_pipeline_run.m  Manual pipeline verification (not part of paper_* test suite).
%  matlab -batch "cd('<repo>'); setup_paths(); verify_pipeline_run"
function verify_pipeline_run()
repo_root = fileparts(fileparts(mfilename('fullpath')));
cd(repo_root);
restoredefaultpath;
setup_paths();
addpath(fullfile(repo_root, 'scripts_paper'));
addpath(fullfile(repo_root, 'scripts_paper', 'paper_utils'));
rehash toolboxcache;
rehash;
fprintf('PATH INITIALIZED\n');

w = which('navperf.compute_DOP', '-all');
fprintf('which navperf.compute_DOP: %d path(s)\n', numel(w));
for k = 1:numel(w)
    fprintf('  [%d] %s\n', k, w{k});
end
if numel(w) ~= 1 || ~contains(w{1}, repo_root)
    error('Path pollution or missing compute_DOP');
end

cd(fullfile(repo_root, 'tests'));
results = run_paper_tests();
fprintf('TESTS: Passed=%d Failed=%d Incomplete=%d\n', ...
    sum([results.Passed]), sum([results.Failed]), sum([results.Incomplete]));
if sum([results.Failed]) > 0
    error('Tests failed');
end
geomRan = any(strcmp({results.Name}, 'paper_true_geometry_test/test_orthogonal_geometry_pdop'));
fprintf('test_orthogonal_geometry_pdop: %d\n', geomRan);

cd(fullfile(repo_root, 'scripts_paper'));
runId = sprintf('verify_s06_%s', datestr(datetime('now', 'TimeZone', 'UTC'), 'yyyymmddTHHMMSS'));
setenv('PAPER_RUN_ID', runId);
setenv('PAPER_S06_QUICK', '');
S06_paper_pilot_campaign;
runRoot = fullfile(repo_root, 'data', 'paper_results', runId);

req = {'campaign_summary.json', 'result_manifest.json', 'pdop_full_matrix.mat'};
for k = 1:numel(req)
    fprintf('OUTPUT %s: %d\n', req{k}, isfile(fullfile(runRoot, req{k})));
end

s = jsondecode(fileread(fullfile(runRoot, 'campaign_summary.json')));
bds = s.bds_baseline.pdop_mean;
cands = s.candidates;
hyb = arrayfun(@(c) c.global.pdop_mean, cands);
ids = {cands.id};
wIx = strcmp({cands.type}, 'walker');
rIx = strcmp({cands.type}, 'rnfc');
imp = arrayfun(@(c) c.global.improvement_pct, cands);
[~, iW] = max(imp(wIx));
[~, iR] = max(imp(rIx));
wSub = cands(wIx);
rSub = cands(rIx);
fprintf('BDS: %.4f\n', bds);
fprintf('RNFC best: %.4f (%s)\n', rSub(iR).global.pdop_mean, rSub(iR).id);
fprintf('Walker best: %.4f (%s)\n', wSub(iW).global.pdop_mean, wSub(iW).id);
[~, ord] = sort(hyb, 'ascend');
fprintf('Ranking: %s\n', strjoin(ids(ord), ' < '));
fprintf('run_root: %s\n', runRoot);
end
