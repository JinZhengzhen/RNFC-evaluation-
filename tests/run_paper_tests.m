function results = run_paper_tests()
%RUN_PAPER_TESTS  Run all paper_* unit tests (MATLAB versions without runtests('paper_*') glob).
%
%   Usage:
%     cd('<repo>/tests')
%     results = run_paper_tests;
%     disp(results)

testsDir = fileparts(mfilename('fullpath'));
d = dir(fullfile(testsDir, 'paper_*_test.m'));
if isempty(d)
    error('TWRNFC:paper:NoPaperTests', 'No paper_*_test.m files under %s', testsDir);
end

paths = cell(numel(d), 1);
for k = 1:numel(d)
    paths{k} = fullfile(d(k).folder, d(k).name);
end

fprintf('run_paper_tests: running %d test file(s)\n', numel(paths));
for k = 1:numel(paths)
    fprintf('  %s\n', paths{k});
end

if exist('runtests', 'file') ~= 2
    error('TWRNFC:paper:NoRuntests', 'runtests not available in this MATLAB release.');
end

try
    results = runtests(paths);
catch ME
    if contains(ME.message, '未识别') || contains(ME.message, 'not recognize', 'IgnoreCase', true)
        suite = [];
        for k = 1:numel(paths)
            suite = [suite; testsuite(paths{k})]; %#ok<AGROW>
        end
        results = run(suite);
    else
        rethrow(ME);
    end
end

nPass = sum([results.Passed]);
nFail = sum([results.Failed]);
nInc = sum([results.Incomplete]);
fprintf('\nrun_paper_tests summary: Passed=%d Failed=%d Incomplete=%d\n', nPass, nFail, nInc);
if nFail > 0
    warning('TWRNFC:paper:TestsFailed', 'paper_* tests: %d failed.', nFail);
end
end
