%% S00_validate_paper_contracts.m
%S00_VALIDATE_PAPER_CONTRACTS  Non-numerical paper gate precheck (Round 07B candidate).
%
%   Does NOT run scientific evaluation. Does NOT read .mat payloads.
%   Prints PASS / WARNING / FAIL lines. Errors on any FAIL.

function S00_validate_paper_contracts %#ok<DEFNU>
root = fileparts(fileparts(mfilename('fullpath')));
lines = strings(0, 1);

lines = [lines; local_checkFiles(root)];
lines = [lines; local_checkJsonSchemas(root)];
lines = [lines; local_checkResultLevelsDoc(root)];
lines = [lines; local_checkDataAssetPolicy(root)];
lines = [lines; local_checkClockModelDoc(root)];
lines = [lines; local_checkEvaluatorDocs(root)];
lines = [lines; local_checkWalkerFairnessDoc(root)];
lines = [lines; local_checkRound07BAuth(root)];
lines = [lines; local_scanPaperMfiles(fullfile(root, 'scripts_paper'))];

local_printReport(lines);

nFail = local_countLinePrefix(lines, "[FAIL]");
nWarn = local_countLinePrefix(lines, "[WARNING]");
nPass = local_countLinePrefix(lines, "[PASS]");

fprintf('\nS00 summary: PASS=%d WARNING=%d FAIL=%d\n', nPass, nWarn, nFail);
fprintf('S00_validate_paper_contracts: official publication-grade result count must remain 0.\n');
fprintf('S00 PASS does NOT mean paper-ready or Round 07B authorized.\n');

if nFail > 0
    error('TWRNFC:paper:S00ContractFail', 'Paper gate precheck failed (%d FAIL).', nFail);
end
if nWarn > 0
    fprintf('S00_validate_paper_contracts: PASS WITH WARNINGS (%d)\n', nWarn);
else
    fprintf('S00_validate_paper_contracts: PASS\n');
end
end

%% --- Report helpers ---

function n = local_countLinePrefix(lines, prefix)
% Use startsWith (R2016b+); not startswith (invalid method name on string).
try
    n = sum(startsWith(lines, prefix));
catch
    n = sum(strncmp(cellstr(lines), prefix, strlength(prefix)));
end
end

function local_printReport(lines)
fprintf('S00_validate_paper_contracts: gate report\n');
for k = 1:numel(lines)
    fprintf('  %s\n', lines(k));
end
end

function lines = local_pass(msg)
lines = "[PASS] " + msg;
end

function lines = local_warn(msg)
lines = "[WARNING] " + msg;
end

function lines = local_fail(msg)
lines = "[FAIL] " + msg;
end

function lines = local_checkFiles(root)
lines = strings(0, 1);
req = [ ...
    "CODE_STATUS.md"
    fullfile("docs", "RESULT_LEVELS.md")
    fullfile("docs", "TEST_MATRIX.md")
    fullfile("docs", "DATA_ASSET_MANIFEST.md")
    fullfile("docs", "CLOCK_MODEL_DECISION.md")
    "BDS_FILTER_CONTRACT.md"
    fullfile("docs", "EVALUATOR_CONTRACT.md")
    fullfile("docs", "WALKER_BASELINE_FAIRNESS_CONTRACT.md")
    fullfile("docs", "ROUND_STATUS.md")
    fullfile("docs", "NEXT_ROUND_AUTHORIZATION_GATE.md")
    fullfile("docs", "ROUND_07B_ENTRY_CRITERIA.md")
    fullfile("docs", "ROUND_07B_AUTHORIZATION_CANDIDATE_CHECKLIST.md")
    fullfile("docs", "schemas", "result_manifest.schema.json")
    fullfile("docs", "schemas", "data_asset_manifest.schema.json")
    fullfile("data", "paper_results", "README.md")
    fullfile("data", "results", "README_LEGACY_RESULTS.md")
    fullfile("scripts_legacy", "README.md") ...
    ];
for k = 1:numel(req)
    p = fullfile(root, req(k));
    if isfile(p)
        lines = [lines; local_pass("required file exists: " + req(k))];
    else
        lines = [lines; local_fail("missing required file: " + req(k))];
    end
end
end

function lines = local_checkJsonSchemas(root)
lines = strings(0, 1);
reqFields = [ ...
    "run_id", "result_level", "official", "publication_grade", "clock_model", ...
    "data_asset_id", "evaluator_version", "pipeline_entry", ...
    "forbidden_inputs_used", "legacy_inputs_used", "authorization_status"];
pRes = fullfile(root, 'docs', 'schemas', 'result_manifest.schema.json');
try
    s = jsondecode(fileread(pRes));
    lines = [lines; local_pass("result_manifest.schema.json JSON parse OK")];
    if isfield(s, 'required')
        miss = setdiff(reqFields, string(s.required));
        if isempty(miss)
            lines = [lines; local_pass("result_manifest.schema required fields complete")];
        else
            lines = [lines; local_fail("result_manifest.schema missing required: " + strjoin(miss, ", "))];
        end
    else
        lines = [lines; local_fail("result_manifest.schema missing top-level required array")];
    end
catch ME
    lines = [lines; local_fail("result_manifest.schema JSON parse: " + ME.message)];
end

pAsset = fullfile(root, 'docs', 'schemas', 'data_asset_manifest.schema.json');
try
    a = jsondecode(fileread(pAsset));
    lines = [lines; local_pass("data_asset_manifest.schema.json JSON parse OK")];
    if isfield(a, 'asset_row_required')
        need = ["data_asset_id", "asset_type", "date_range", "duration_days", ...
            "allowed_result_levels", "forbidden_result_levels", "source", ...
            "checksum_or_version", "notes"];
        missA = setdiff(need, string(a.asset_row_required));
        if isempty(missA)
            lines = [lines; local_pass("data_asset_manifest.schema asset_row_required complete")];
        else
            lines = [lines; local_fail("data_asset_manifest.schema missing asset_row_required: " + strjoin(missA, ", "))];
        end
    else
        lines = [lines; local_fail("data_asset_manifest.schema missing asset_row_required")];
    end
catch ME
    lines = [lines; local_fail("data_asset_manifest.schema JSON parse: " + ME.message)];
end
end

function lines = local_checkResultLevelsDoc(root)
lines = strings(0, 1);
txt = fileread(fullfile(root, 'docs', 'RESULT_LEVELS.md'));
levels = ["dry_run", "smoke", "pilot_diagnostic", "engineering", "paper_candidate", "official_publication_grade"];
for k = 1:numel(levels)
    if contains(txt, levels(k))
        lines = [lines; local_pass("RESULT_LEVELS mentions " + levels(k))];
    else
        lines = [lines; local_fail("RESULT_LEVELS missing level: " + levels(k))];
    end
end
if contains(txt, "official publication-grade result count") && contains(txt, "0")
    lines = [lines; local_pass("RESULT_LEVELS states official count = 0")];
else
    lines = [lines; local_warn("RESULT_LEVELS should state official count = 0")];
end
if contains(txt, "forbidden") || contains(txt, "禁止") || contains(txt, "must not") || contains(txt, "禁止实际生成")
    lines = [lines; local_pass("RESULT_LEVELS documents forbidden levels for precheck")];
else
    lines = [lines; local_warn("RESULT_LEVELS should document precheck-forbidden levels")];
end
end

function lines = local_checkDataAssetPolicy(root)
lines = strings(0, 1);
txt = fileread(fullfile(root, 'docs', 'DATA_ASSET_MANIFEST.md'));
checks = { ...
    'single-day', 'single day BRDM policy mentioned'; ...
    'pilot_diagnostic', 'pilot_diagnostic ceiling'; ...
    'engineering', 'engineering restriction'; ...
    'official_publication_grade', 'official restriction'; ...
    'data_asset_id', 'data_asset_id in manifest policy' ...
    };
for k = 1:size(checks, 1)
    if contains(txt, checks{k, 1}, 'IgnoreCase', true)
        lines = [lines; local_pass("DATA_ASSET_MANIFEST: " + checks{k, 2})];
    else
        lines = [lines; local_fail("DATA_ASSET_MANIFEST missing: " + checks{k, 2})];
    end
end
end

function lines = local_checkClockModelDoc(root)
lines = strings(0, 1);
txt = fileread(fullfile(root, 'docs', 'CLOCK_MODEL_DECISION.md'));
need = ["clock_model", "manifest", "RNFC", "Walker", "paper_candidate", "official"];
for k = 1:numel(need)
    if contains(txt, need(k), 'IgnoreCase', true)
        lines = [lines; local_pass("CLOCK_MODEL_DECISION mentions " + need(k))];
    else
        lines = [lines; local_fail("CLOCK_MODEL_DECISION missing: " + need(k))];
    end
end
end

function lines = local_checkEvaluatorDocs(root)
lines = strings(0, 1);
txt = fileread(fullfile(root, 'docs', 'EVALUATOR_CONTRACT.md'));
need = ["same data", "same evaluator", "same clock_model", "same data_asset_id", "same evaluator_version", ...
    "WALKER_BASELINE_FAIRNESS_CONTRACT"];
for k = 1:numel(need)
    if contains(txt, need(k), 'IgnoreCase', true)
        lines = [lines; local_pass("EVALUATOR_CONTRACT: " + need(k))];
    else
        lines = [lines; local_fail("EVALUATOR_CONTRACT missing: " + need(k))];
    end
end
end

function lines = local_checkWalkerFairnessDoc(root)
lines = strings(0, 1);
p = fullfile(root, 'docs', 'WALKER_BASELINE_FAIRNESS_CONTRACT.md');
if ~isfile(p)
    lines = [lines; local_fail("WALKER_BASELINE_FAIRNESS_CONTRACT.md missing")];
    return
end
txt = fileread(p);
tags = ["Walker-Free", "Walker-LowCost", "Walker-Matched", ...
    "same data", "same evaluator", "same clock_model", "comparable"];
for k = 1:numel(tags)
    if contains(txt, tags(k), 'IgnoreCase', true)
        lines = [lines; local_pass("Walker contract: " + tags(k))];
    else
        lines = [lines; local_fail("Walker contract missing: " + tags(k))];
    end
end
end

function lines = local_checkRound07BAuth(root)
lines = strings(0, 1);
statusTxt = fileread(fullfile(root, 'docs', 'ROUND_STATUS.md'));
statusLower = lower(statusTxt);
isAuthorized = contains(statusTxt, 'Round07B_AUTHORIZED', 'IgnoreCase', true) || ...
    (contains(statusLower, 'round 07b') && contains(statusLower, 'authorized') && ...
    contains(statusTxt, 'limited-smoke-and-pilot-diagnostic', 'IgnoreCase', true));

if isAuthorized
    lines = [lines; local_pass('ROUND_STATUS records Round07B_AUTHORIZED with limited scope')];
    if ~contains(statusTxt, 'scope:', 'IgnoreCase', true)
        lines = [lines; local_warn('ROUND_STATUS: missing scope line for authorized 07B')];
    end
else
    for rel = ["docs/ROUND_STATUS.md", "docs/NEXT_ROUND_AUTHORIZATION_GATE.md"]
        txt = fileread(fullfile(root, rel));
        if contains(txt, 'Round 07B NOT authorized', 'IgnoreCase', true) || ...
                contains(txt, 'Round07B NOT authorized', 'IgnoreCase', true) || ...
                contains(txt, 'NOT authorized', 'IgnoreCase', true)
            lines = [lines; local_pass(rel + ' states Round 07B NOT authorized')];
        else
            lines = [lines; local_fail(rel + ' must state Round 07B NOT authorized')];
        end
        if local_docHasFalseAuthorizedWarning(txt)
            lines = [lines; local_warn(rel + ' contains AUTHORIZED wording — verify still NOT authorized')];
        end
    end
    lines = [lines; local_pass('ROUND_STATUS does not declare Round 07B authorized')];
end

gateTxt = fileread(fullfile(root, 'docs', 'NEXT_ROUND_AUTHORIZATION_GATE.md'));
if isAuthorized
    if contains(gateTxt, 'Round07B_AUTHORIZED', 'IgnoreCase', true) || ...
            contains(gateTxt, 'limited-smoke-and-pilot-diagnostic', 'IgnoreCase', true)
        lines = [lines; local_pass('NEXT_ROUND_AUTHORIZATION_GATE documents limited 07B authorization')];
    else
        lines = [lines; local_warn('NEXT_ROUND_AUTHORIZATION_GATE should reference limited 07B scope')];
    end
end
end

function lines = local_scanPaperMfiles(paperDir)
lines = strings(0, 1);
m = dir(fullfile(paperDir, '*.m'));
skipNames = ["S00_validate_paper_contracts.m", "RUN_LOCAL_VALIDATION.m"];
for k = 1:numel(m)
    if any(strcmp(m(k).name, skipNames))
        continue
    end
    rel = "scripts_paper/" + m(k).name;
    txt = fileread(fullfile(m(k).folder, m(k).name));
    if local_isScienceBridgeScript(m(k).name)
        lines = [lines; local_scanScienceBridgeFile(rel, txt)];
    else
        lines = [lines; local_scanOneFile(rel, txt)];
    end
end
if numel(m) <= 1
    lines = [lines; local_warn("only S00 found under scripts_paper — expect S01")];
end
end

function tf = local_isScienceBridgeScript(name)
n = string(name);
tf = startsWith(n, "S02") || startsWith(n, "S03") || startsWith(n, "S04") ...
    || startsWith(n, "S05") || startsWith(n, "S06") || startsWith(n, "S07") ...
    || startsWith(n, "S08") || startsWith(n, "S09") || startsWith(n, "S10") ...
    || startsWith(n, "S11") || startsWith(n, "S12");
end

function lines = local_scanScienceBridgeFile(rel, txt)
% Science bridge scripts may call navperf/coverage/orbit; still forbid legacy paths.
lines = strings(0, 1);
if contains(txt, 'latest.txt')
    lines = [lines; local_fail(rel + " forbidden: latest.txt literal")];
else
    lines = [lines; local_pass(rel + " no latest.txt literal")];
end
if contains(txt, 'data/results') || contains(txt, 'data\results')
    lines = [lines; local_fail(rel + " forbidden: data/results path literal")];
else
    lines = [lines; local_pass(rel + " no data/results path literal")];
end
if local_isScriptsLegacyImport(txt)
    lines = [lines; local_fail(rel + " forbidden: scripts_legacy import/run pattern")];
else
    lines = [lines; local_pass(rel + " no scripts_legacy import pattern")];
end
if contains(txt, 'load(') && contains(txt, '.mat')
    if local_isMatLoadExempt(rel)
        lines = [lines; local_pass(rel + " load(.mat) exempt (analysis result read)")];
    else
        lines = [lines; local_fail(rel + " forbidden: load(.mat)")];
    end
else
    lines = [lines; local_pass(rel + " no load(.mat)")];
end
lines = [lines; local_pass(rel + " science bridge: core namespace calls allowed")];
end

function tf = local_isMatLoadExempt(rel)
% Post-hoc analysis scripts may load saved campaign .mat artifacts (not paper inputs).
exempt = [ ...
    "S09C_phase_robustness"
    "S09C_spatial_analysis"
    "S09C_urban_blockage"
    "S09D_spatial_d3" ...
    ];
[~, base] = fileparts(char(rel));
tf = any(strcmp(string(base), exempt));
end

function lines = local_scanOneFile(rel, txt)
lines = strings(0, 1);
if contains(txt, 'latest.txt')
    lines = [lines; local_fail(rel + " forbidden: latest.txt literal in paper executable")];
else
    lines = [lines; local_pass(rel + " no latest.txt literal")];
end
if contains(txt, 'data/results') || contains(txt, 'data\results')
    lines = [lines; local_fail(rel + " forbidden: data/results path in paper executable")];
else
    lines = [lines; local_pass(rel + " no data/results path literal")];
end
if local_isScriptsLegacyImport(txt)
    lines = [lines; local_fail(rel + " forbidden: scripts_legacy import/run pattern")];
else
    lines = [lines; local_pass(rel + " no scripts_legacy import pattern")];
end
if ~isempty(regexpi(txt, 'result_level\s*=\s*["'']?official'))
    lines = [lines; local_fail(rel + " forbidden: result_level=official assignment")];
else
    lines = [lines; local_pass(rel + " no result_level=official assignment")];
end
if ~isempty(regexpi(txt, 'result_level["'']?\s*,\s*["'']official'))
    lines = [lines; local_fail(rel + " forbidden: result_level official struct literal")];
else
    lines = [lines; local_pass(rel + " no result_level official struct literal")];
end
if contains(txt, 'official_publication_grade') && contains(txt, 'result_level')
    if ~isempty(regexpi(txt, 'result_level["'']?\s*,\s*["'']official_publication_grade'))
        lines = [lines; local_fail(rel + " forbidden: result_level official_publication_grade in executable")];
    else
        lines = [lines; local_pass(rel + " official_publication_grade only in guards/rejection")];
    end
end
if ~isempty(regexpi(txt, 'publication_grade["'']?\s*,\s*true')) || ...
        ~isempty(regexpi(txt, 'publication_grade\s*=\s*true'))
    lines = [lines; local_fail(rel + " forbidden: publication_grade=true")];
else
    lines = [lines; local_pass(rel + " no publication_grade=true")];
end
if ~isempty(regexpi(txt, 'official["'']?\s*,\s*true')) && ~contains(txt, 'official_publication_grade')
    lines = [lines; local_fail(rel + " forbidden: official=true")];
elseif ~isempty(regexpi(txt, '''official''\s*,\s*true')) || ~isempty(regexpi(txt, '"official"\s*,\s*true'))
    lines = [lines; local_fail(rel + " forbidden: official=true struct field")];
else
    lines = [lines; local_pass(rel + " no official=true assignment")];
end
if ~isempty(regexpi(txt, 'pipeline_entry["'']?\s*,\s*["'']s0[0-9]')) || ...
        contains(txt, 'pipeline_entry = "s0') || contains(txt, "pipeline_entry = 's0")
    lines = [lines; local_fail(rel + " forbidden: root s*.m as pipeline_entry")];
else
    lines = [lines; local_pass(rel + " no root s*.m pipeline_entry")];
end
if contains(txt, 'load(') && (contains(txt, '.mat'))
    lines = [lines; local_fail(rel + " forbidden: load(.mat) in paper script")];
else
    lines = [lines; local_pass(rel + " no load(.mat)")];
end
algPatterns = ["navperf.", "coverage.", "orbit.", "rnfc.", "validate."];
for p = algPatterns
    if contains(txt, p)
        lines = [lines; local_fail(rel + " forbidden: core namespace " + p)];
        return
    end
end
pipelinePrefixes = ["s03", "s08", "s09", "s10", "s11", "s12"];
for p = pipelinePrefixes
    if ~isempty(regexpi(txt, ['run\s*\(\s*[''"]' char(p)]))
        lines = [lines; local_fail(rel + " forbidden: run(" + p + "*) invocation")];
        return
    end
end
lines = [lines; local_pass(rel + " paper executable scan complete")];
end

function tf = local_docHasFalseAuthorizedWarning(txt)
% Warn only when doc might claim Round 07B is authorized (avoid substring false positives).
txtLower = lower(txt);
tf = (contains(txtLower, "round 07b authorized") && ~contains(txtLower, "not authorized")) || ...
    (contains(txtLower, "round07b authorized") && ~contains(txtLower, "not authorized"));
end

function tf = local_isScriptsLegacyImport(txt)
patterns = [ ...
    "run('scripts_legacy"
    "run(""scripts_legacy"
    "addpath(genpath('scripts_legacy"
    "addpath(genpath(""scripts_legacy"
    "addpath(fullfile(root,'scripts_legacy'"
    "addpath(fullfile(root,""scripts_legacy""" ...
    ];
tf = false;
for k = 1:numel(patterns)
    if contains(txt, patterns(k))
        tf = true;
        return
    end
end
end
