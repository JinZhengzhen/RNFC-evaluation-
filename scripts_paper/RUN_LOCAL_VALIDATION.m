%% RUN_LOCAL_VALIDATION.m
%RUN_LOCAL_VALIDATION  One-shot local gate check (Round 07B-Local-Validation-Support).
%
%   Does NOT authorize Round 07B. Does NOT run scientific evaluation.
%   Runs: S00 -> S01 dry_run -> optional tests/paper_*.
%
%   Usage (from repo root or scripts_paper):
%     RUN_LOCAL_VALIDATION          % include runtests('paper_*')
%     RUN_LOCAL_VALIDATION(false)   % S00 + S01 only
%
%   Round 07B remains NOT authorized. S00 PASS != paper-ready.

function RUN_LOCAL_VALIDATION(includeTests)
if nargin < 1 || isempty(includeTests)
    includeTests = true;
end

root = fileparts(fileparts(mfilename('fullpath')));
fprintf('=== Round 07B local validation support (NOT Round 07B execution) ===\n');
fprintf('Repository: %s\n', root);
fprintf('official publication-grade result count must remain 0.\n');
fprintf('authorization_status: Round07B_NOT_AUTHORIZED\n\n');

paperDir = fullfile(root, 'scripts_paper');
if ~isfolder(paperDir)
    error('TWRNFC:paper:MissingScriptsPaper', 'Missing folder: %s', paperDir);
end

origDir = pwd;
restoreDir = onCleanup(@() cd(origDir));

fprintf('--- Step 1/3: S00_validate_paper_contracts ---\n');
cd(paperDir);
S00_validate_paper_contracts;

fprintf('\n--- Step 2/3: S01_paper_dry_run (dry_run) ---\n');
setenv('PAPER_RESULT_LEVEL', 'dry_run');
setenv('PAPER_SHORT_TAG', 'precheck');
setenv('PAPER_RUN_ID', '');
setenv('PAPER_DATA_ASSET_ID', '');
S01_paper_dry_run;

if includeTests
    fprintf('\n--- Step 3/3: run_paper_tests (paper_* unit tests) ---\n');
    testsDir = fullfile(root, 'tests');
    if ~isfolder(testsDir)
        error('TWRNFC:paper:MissingTests', 'Missing folder: %s', testsDir);
    end
    cd(testsDir);
    if exist('run_paper_tests', 'file') ~= 2
        error('TWRNFC:paper:MissingRunPaperTests', 'Missing tests/run_paper_tests.m');
    end
    results = run_paper_tests();
    disp(results);
    failed = sum([results.Failed]);
    if failed > 0
        error('TWRNFC:paper:TestsFailed', 'paper_* tests failed: %d.', failed);
    end
else
    fprintf('\n--- Step 3/3: skipped (includeTests=false) ---\n');
end

fprintf('\n=== Local validation script finished ===\n');
fprintf('Paste the full command window log for Round 07B-Local-Validation review.\n');
fprintf('S00 PASS != paper-ready. S01 dry-run != paper result. Round 07B NOT authorized.\n');
end
