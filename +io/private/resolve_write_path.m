function absCharPath = resolve_write_path(filepath)
%RESOLVE_WRITE_PATH  Output path relative to repo root or absolute (no extension logic).

arguments
    filepath (1, 1) string
end

root = project_root();
fp = filepath;
ch = char(fp);
isWinDrive = numel(ch) >= 2 && ch(2) == ':';
if ~isWinDrive && ~startsWith(fp, "/") && ~startsWith(fp, "\")
    absCharPath = char(fullfile(root, char(fp)));
else
    absCharPath = char(fp);
end

end
