function cfg = load_yaml_impl(absPathChar)
%LOAD_YAML_IMPL  readstruct YAML / yaml.load / ReadYaml / python / regex fallback.

raw = fileread(absPathChar);

% 1) readstruct (MATLAB R2024b+ YAML)
try
    cfg = readstruct(absPathChar, FileType = "yaml");
    if ~isempty(cfg)
        return
    end
catch
end

% 2) yaml.load (toolbox / future built-ins)
try
    if exist('yaml', 'file') == 2
        cfg = yaml.load(raw);
        if ~isempty(cfg)
            return
        end
    end
catch
end

% 3) YAMLMatlab
try
    if exist('ReadYaml', 'file') == 2
        cfg = ReadYaml(absPathChar);
        if ~isempty(cfg)
            return
        end
    end
catch
end

% 4) Python PyYAML
try
    pyPath = strrep(absPathChar, '\', '/');
    cmd = sprintf( ...
        'python -c "import yaml,json,sys; f=open(r''%s'',''r'',encoding=''utf-8''); d=yaml.safe_load(f); f.close(); print(json.dumps(d))"', ...
        pyPath);
    [st, out] = system(cmd);
    if st == 0 && strlength(strtrim(out)) > 0
        cfg = jsondecode(out);
        return
    end
catch
end

% 5) Regex (smoke / CI without Python)
cfg = yaml_fallback_configs(raw);
if isempty(fieldnames(cfg))
    error('TWRNFC:io:YamlParseFailed', 'YAML parse failed: %s', absPathChar);
end

end
