%% run_paper_tests.m  Paper test entry from scripts_paper (delegates to tests/).
root = fileparts(fileparts(mfilename('fullpath')));
if exist('setup_paths', 'file') == 2
    cd(root);
    setup_paths();
end
run(fullfile(root, 'tests', 'run_paper_tests.m'));
