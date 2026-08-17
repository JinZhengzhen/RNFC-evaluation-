function save_results_csv(s, fp)
%SAVE_RESULTS_CSV  Flatten top-level struct to two-column table.

arguments
    s (1, 1) struct
    fp (1, 1) string
end

if istable(s)
    writetable(s, fp);
    return
end

fn = fieldnames(s);
colK = cell(0, 1);
colV = cell(0, 1);
for k = 1:numel(fn)
    key = fn{k};
    v = s.(key);
    if isnumeric(v) && isscalar(v)
        colK{end + 1, 1} = key; %#ok<AGROW>
        colV{end + 1, 1} = double(v); %#ok<AGROW>
    elseif islogical(v) && isscalar(v)
        colK{end + 1, 1} = key; %#ok<AGROW>
        colV{end + 1, 1} = logical(v); %#ok<AGROW>
    elseif ischar(v) || isstring(v)
        colK{end + 1, 1} = key; %#ok<AGROW>
        colV{end + 1, 1} = char(v); %#ok<AGROW>
    else
        colK{end + 1, 1} = key; %#ok<AGROW>
        colV{end + 1, 1} = char(jsonencode(v)); %#ok<AGROW>
    end
end
T = table(colK, colV, 'VariableNames', {'field', 'value'});
writetable(T, fp);

end
