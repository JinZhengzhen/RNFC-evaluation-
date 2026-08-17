function result = run_all_tests()
%RUN_ALL_TESTS  Run all tests under tests/ with matlab.unittest; CI-style exit on failure.
%
%   See ARCHITECTURE.md §5. Requires MATLAB R2022b+.

arguments
end

import matlab.unittest.TestSuite
import matlab.unittest.TestRunner

root = fileparts(mfilename('fullpath'));
setup_paths();

suite = TestSuite.fromFolder(fullfile(root, 'tests'), 'IncludingSubfolders', false);
runner = TestRunner.withTextOutput;
result = runner.run(suite);

if isempty(result)
    return
end

anyFailed = any([result.Failed]);
anyIncomplete = any([result.Incomplete]);
if anyFailed || anyIncomplete
    exit(1);
end

end
