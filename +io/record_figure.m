function row = record_figure(experiment, figure_id, source_data, output_pdf, output_png, caption_note)
%RECORD_FIGURE  Append one paper/debug figure provenance row.
%
%   row = io.record_figure(exp, id, source, pdf, png, note) appends to
%   exp.figure_manifest_path. exp may be the struct from create_experiment
%   or an experiment directory path.

arguments
    experiment
    figure_id (1,1) string
    source_data (1,1) string
    output_pdf (1,1) string
    output_png (1,1) string
    caption_note (1,1) string = ""
end

[expId, expRoot, manifestPath] = local_resolve_experiment(experiment);
generatedUtc = string(char(datetime('now', 'TimeZone', 'UTC'), 'yyyy-MM-dd''T''HH:mm:ss''Z'''));
source_data = local_relative_to_experiment(source_data, expRoot);
output_pdf = local_relative_to_experiment(output_pdf, expRoot);
output_png = local_relative_to_experiment(output_png, expRoot);

row = table(figure_id, expId, source_data, output_pdf, output_png, caption_note, generatedUtc, ...
    'VariableNames', {'figure_id','source_experiment','source_data', ...
    'output_pdf','output_png','caption_note','generated_utc'});

if isfile(manifestPath)
    T = readtable(manifestPath, 'TextType', 'string', ...
        'Delimiter', ',', 'VariableNamingRule', 'preserve');
    expected = row.Properties.VariableNames;
    if ~all(ismember(expected, T.Properties.VariableNames))
        T = row([],:);
    else
        T = T(:, expected);
        T.figure_id = string(T.figure_id);
        T.source_experiment = string(T.source_experiment);
        T.source_data = string(T.source_data);
        T.output_pdf = string(T.output_pdf);
        T.output_png = string(T.output_png);
        T.caption_note = string(T.caption_note);
        T.generated_utc = string(T.generated_utc);
        same = T.figure_id == figure_id & T.source_experiment == expId;
        T(same, :) = [];
    end
    T = [T; row]; %#ok<AGROW>
else
    d = fileparts(manifestPath);
    if ~isempty(d) && ~isfolder(d)
        mkdir(d);
    end
    T = row;
end
writetable(T, manifestPath);

end

function [expId, expRoot, manifestPath] = local_resolve_experiment(experiment)
if isstruct(experiment)
    if ~isfield(experiment, 'id') || ~isfield(experiment, 'figure_manifest_path')
        error('TWRNFC:io:InvalidInput', ...
            'Experiment struct must include .id and .figure_manifest_path.');
    end
    expId = string(experiment.id);
    if isfield(experiment, 'root')
        expRoot = string(experiment.root);
    else
        expRoot = string(fileparts(char(string(experiment.figure_manifest_path))));
    end
    manifestPath = char(string(experiment.figure_manifest_path));
    return
end

expDir = string(experiment);
expRoot = expDir;
manifestPath = char(fullfile(expDir, 'figure_manifest.csv'));
[~, id] = fileparts(char(expDir));
expId = string(id);
end

function p = local_relative_to_experiment(p, expRoot)
p = string(p);
if strlength(strtrim(p)) == 0
    return
end
root = string(expRoot);
pc = char(p);
rc = char(root);
if startsWith(lower(pc), lower(rc))
    rel = extractAfter(p, strlength(root));
    rel = regexprep(rel, '^[\\/]+', '');
    p = string(rel);
end
end
