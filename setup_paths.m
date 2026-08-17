function setup_paths()
%SETUP_PATHS  Add project root to MATLAB path so +orbit … +validate resolve.
%
%   See ARCHITECTURE.md §1.2. All paths are relative to this file's directory.
%   Compatible with MATLAB R2016b+ (no arguments block).

root = fileparts(mfilename('fullpath'));
addpath(root);
end
