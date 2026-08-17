function [paretoFront, paretoParams, diagnostics] = nsga2_rnfc(designSpace, objFcns, opts)
%NSGA2_RNFC  Multi-objective search on RNFC design space (gamultiobj, He 2025 §III-B).
%
%   [paretoFront, paretoParams, diagnostics] = nsga2_rnfc(designSpace, objFcns, opts)
%
%   objFcns: function_handle @(p) 1xM double (minimize each objective).
%   opts: .population_size (50), .generations (20), .pareto_fraction (0.35),
%         .use_parallel (true), .penalty (1e6) for invalid genomes.
%
%   Discrete genome: 7×[0,1] decoded via opt.decode_design_genome.
%
% See also: gamultiobj, opt.exhaustive.

if nargin < 2 || ~isa(objFcns, 'function_handle')
    error('TWRNFC:opt:InvalidInput', 'objFcns must be a function_handle.');
end
if nargin < 3 || isempty(opts)
    opts = struct();
end
pop = local_get_o(opts, 'population_size', 50);
gen = local_get_o(opts, 'generations', 20);
pf = local_get_o(opts, 'pareto_fraction', 0.35);
use_par = logical(local_get_o(opts, 'use_parallel', true));
pen = local_get_o(opts, 'penalty', 1e6);

if isempty(which('gamultiobj'))
    error('TWRNFC:opt:MissingToolbox', 'gamultiobj requires Global Optimization Toolbox.');
end

pProbe = opt.decode_design_genome(0.5 * ones(7, 1), designSpace);
if isempty(pProbe)
    plist = opt.enumerate_design_params(designSpace);
    if isempty(plist)
        paretoFront = zeros(0, 1);
        paretoParams = struct([]);
        diagnostics = struct('reason', "empty_design_space");
        return
    end
    pProbe = plist(1);
end

v0 = objFcns(pProbe);
v0 = v0(:).';
M = numel(v0);
if M < 1
    error('TWRNFC:opt:InvalidInput', 'objFcns must return a non-empty numeric vector.');
end

nVar = 7;
lb = zeros(nVar, 1);
ub = ones(nVar, 1);

objfun = @(x) local_objwrap(x(:), designSpace, objFcns, M, pen);

gom = optimoptions('gamultiobj', ...
    'PopulationSize', pop, ...
    'MaxGenerations', gen, ...
    'ParetoFraction', pf, ...
    'Display', 'off');
if use_par
    gom.UseParallel = true;
end

[xPareto, fPareto] = gamultiobj(objfun, nVar, [], [], [], [], lb, ub, gom);

paretoFront = fPareto;
np = size(xPareto, 1);
paretoParams = repmat(pProbe, np, 1);
for i = 1:np
    p = opt.decode_design_genome(xPareto(i, :).', designSpace);
    if ~isempty(p)
        paretoParams(i) = p;
    end
end

diagnostics = struct('generations', gen, 'population_size', pop, ...
    'pareto_fraction', pf, 'M', M, 'solver', 'gamultiobj');

end

function y = local_objwrap(x, designSpace, objFcns, M, pen)
p = opt.decode_design_genome(x, designSpace);
if isempty(p) || p.Ns ~= p.Fd * numel(p.eta)
    y = pen * ones(1, M);
    return
end
try
    v = objFcns(p);
    v = v(:).';
    if numel(v) ~= M || any(~isfinite(v))
        y = pen * ones(1, M);
        return
    end
    y = v;
catch
    y = pen * ones(1, M);
end
end

function v = local_get_o(opts, name, default)
if isfield(opts, name) && ~isempty(opts.(name))
    v = opts.(name);
else
    v = default;
end
end
