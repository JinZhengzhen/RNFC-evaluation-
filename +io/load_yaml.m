function cfg = load_yaml(filepath)
%LOAD_YAML  Load YAML config into nested struct (§3 schema).
%
%   R2024b+: readstruct(..., FileType="yaml") when available; else yaml.load,
%   ReadYaml (YAMLMatlab), python+PyYAML, then regex subset for project configs.
%
%   filepath — string/char, relative to repo root or absolute.

arguments
    filepath {mustBeTextScalar}
end

filepath = string(filepath);
absPath = resolve_path(filepath);
cfg = load_yaml_impl(char(absPath));

end
