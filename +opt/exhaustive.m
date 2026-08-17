function [best, allRes] = exhaustive(designSpace, evalFcn, opts)
%EXHAUSTIVE  Enumerate DesignSpace and evaluate (He 2025 §III-B).
%
%   [best, allRes] = exhaustive(designSpace, evalFcn, opts)
%
%   evalFcn(rnfc_params) -> scalar double score (minimize) or struct with .score.
%   opts: .use_parallel (false), .max_eval (Inf), .verbose (true)
%
% See also: opt.build_design_space, opt.nsga2_rnfc, rnfc.enumerate_all.

if nargin < 2 || ~isa(evalFcn, 'function_handle')
    error('TWRNFC:opt:InvalidInput', 'evalFcn must be a function_handle.');
end
if nargin < 3 || isempty(opts)
    opts = struct();
end
if ~isfield(opts, 'use_parallel')
    opts.use_parallel = false;
end
if ~isfield(opts, 'max_eval')
    opts.max_eval = inf;
end
if ~isfield(opts, 'verbose')
    opts.verbose = true;
end

plist = opt.enumerate_design_params(designSpace);
n = numel(plist);
if n == 0
    best = struct('params', struct([]), 'score', inf);
    allRes = struct('params', {}, 'score', {}, 'status', {});
    return
end

nEval = min(n, double(opts.max_eval));
if opts.verbose
    fprintf('opt.exhaustive: evaluating %d / %d configurations.\n', nEval, n);
end

scores = inf(nEval, 1);
status = repmat("ok", nEval, 1);

if opts.use_parallel
    try
        parfor i = 1:nEval
            [scores(i), status(i)] = eval_one(plist(i), evalFcn);
        end
    catch ME
        warning('TWRNFC:opt:ParforFallback', ...
            'parfor failed (%s); falling back to serial loop.', ME.message);
        for i = 1:nEval
            [scores(i), status(i)] = eval_one(plist(i), evalFcn);
        end
    end
else
    for i = 1:nEval
        [scores(i), status(i)] = eval_one(plist(i), evalFcn);
    end
end

allRes = repmat(struct('params', [], 'score', [], 'status', ""), nEval, 1);
for i = 1:nEval
    allRes(i).params = plist(i);
    allRes(i).score = scores(i);
    allRes(i).status = status(i);
end

finiteScore = scores(isfinite(scores));
if isempty(finiteScore)
    best = struct('params', struct([]), 'score', inf);
    return
end
[bestScore, ib] = min(scores);
best = struct('params', plist(ib), 'score', bestScore);

end

function [score, st] = eval_one(p, evalFcn)
st = "ok";
try
    r = feval(evalFcn, p);
    score = extract_objective_score(r);
    if ~isscalar(score) || ~isfinite(score)
        score = inf;
        st = "non_scalar_score";
    end
catch ME
    score = inf;
    st = string(ME.message);
end
end

function s = extract_objective_score(r)
if isnumeric(r) && isscalar(r)
    s = double(r);
    return
end
if isstruct(r) && isfield(r, 'score')
    s = double(r.score);
    return
end
if isnumeric(r) && isvector(r)
    s = double(sum(r(:)));
    return
end
error('TWRNFC:opt:InvalidScore', 'evalFcn must return a numeric scalar or struct with .score.');
end
