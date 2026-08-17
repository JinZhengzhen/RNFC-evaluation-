function absPath = resolve_path(relPath)
%RESOLVE_PATH  Relative-to-repo path -> absolute.

arguments
    relPath (1, 1) string
end

root = project_root();
absPath = fullfile(root, char(relPath));
absPath = string(absPath);
if ~isfile(absPath)
    error('TWRNFC:io:FileNotFound', 'Missing file: %s', absPath);
end

end
