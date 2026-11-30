function [numOPTS, settings] = RootSolverOptions_Quadruped_v2(settings)
%ROOTSOLVEROPTIONS_QUADRUPED_V2 fsolve options for solving one periodic orbit.
%   [NUMOPTS, SETTINGS] = RootSolverOptions_Quadruped_v2(SETTINGS) builds the
%   optimset options NUMOPTS from the solver settings of the GUI's Solve tab
%   (Numerical Settings). A field that is missing or empty takes the default
%   shown there:
%       Algorithm     'levenberg-marquardt'  (or 'trust-region-dogleg')
%       ScaleProblem  'jacobian'             (or 'none')
%       Display       'off'                  (or 'iter', 'final')
%       MaxFunEvals   15000   rounded, at least 1
%       MaxIter       3000    rounded, at least 1
%       UseParallel   false   (logical, or 'true' / 'false')
%       TolFun        1e-9    at least 0
%       TolX          1e-12   at least 0
%   SETTINGS is returned with every field filled in and the bounds applied.
%   RootSolverOptions_Quadruped_v2() returns the default options.

    defaults = struct('Algorithm', 'levenberg-marquardt', ...
        'ScaleProblem', 'jacobian', ...
        'Display', 'off', ...
        'MaxFunEvals', 15000, ...
        'MaxIter', 3000, ...
        'UseParallel', false, ...
        'TolFun', 1e-9, ...
        'TolX', 1e-12);
    if nargin < 1 || isempty(settings)
        settings = struct();
    end
    names = fieldnames(defaults);
    for i = 1:numel(names)
        if ~isfield(settings, names{i}) || isempty(settings.(names{i}))
            settings.(names{i}) = defaults.(names{i});
        end
    end
    if ischar(settings.UseParallel) || isstring(settings.UseParallel)
        settings.UseParallel = strcmpi(settings.UseParallel, 'true');
    end
    settings.MaxFunEvals = max(1, round(settings.MaxFunEvals));
    settings.MaxIter = max(1, round(settings.MaxIter));
    settings.TolFun = max(0, settings.TolFun);
    settings.TolX = max(0, settings.TolX);

    numOPTS = optimset('Algorithm', char(settings.Algorithm), ...
        'ScaleProblem', char(settings.ScaleProblem), ...
        'Display', char(settings.Display), ...
        'MaxFunEvals', settings.MaxFunEvals, ...
        'MaxIter', settings.MaxIter, ...
        'UseParallel', logical(settings.UseParallel), ...
        'TolFun', settings.TolFun, ...
        'TolX', settings.TolX);
end
