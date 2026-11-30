function [X1, X2, Para] = ParameterInterimSearch_Quadruped_v2(X1, X2, Para, parameter, targetValue, numOPTS, options)
%PARAMETERINTERIMSEARCH_QUADRUPED_V2 Move a seed pair to a new parameter value.
%   [X1, X2, PARA] = ParameterInterimSearch_Quadruped_v2(X1, X2, PARA, PARAMETER, TARGET, NUMOPTS)
%   carries the continuation seed pair X1, X2 (22x1 each, same gait) with
%   parameters PARA (7x1) from PARA(PARAMETER) to TARGET in equal steps. At
%   each step both seeds are re-solved (SolvePeriodicOrbit_Quadruped_v2,
%   options NUMOPTS) from the previous step and must stay accepted and of
%   one gait (SeedGaitsMatch_Quadruped_v2); otherwise it throws. PARAMETER
%   is an index into PARA or its key:
%       1 'kl'  k_leg      2 'ks'  k_swing    3 'j'   J_pitch    4 'll'  l_leg
%       5 'osa' phi_neutral                   6 'lb'  l_b        7 'krl' k_r_leg
%   Afterwards ReconditionSeedPair_Quadruped_v2 puts the pair back at the
%   continuation radius (the GUI's Parameter Varying does both, then runs
%   NumericalContinuation1D_Quadruped_v2).
%
%   ParameterInterimSearch_Quadruped_v2(..., OPTIONS):
%       Steps       10    number of parameter steps
%       Label       ''    dataset name shown in the messages
%       StopFcn     []    called before and after each solve; returns true to
%                         stop (error ParameterInterimSearch_Quadruped_v2:Stopped),
%                         or throws its own error
%       PreviewFcn  []    PreviewFcn(results, title) after each step,
%                         results = [[X1; Para], [X2; Para]]
%       StatusFcn   []    called with each status message (char)

    if nargin < 6 || isempty(numOPTS)
        numOPTS = RootSolverOptions_Quadruped_v2();
    end
    if nargin < 7 || isempty(options)
        options = struct();
    end
    options = DefaultOptions(options);
    [paramIdx, parameterKey] = ResolveParameter(parameter);

    X1 = EventTimingRegulation(X1(:));
    X2 = EventTimingRegulation(X2(:));
    Para = Para(:);
    parameterSteps = linspace(Para(paramIdx), targetValue, options.Steps + 1);

    for stepIdx = 2:numel(parameterSteps)
        CheckStop(options);
        Para(paramIdx) = parameterSteps(stepIdx);
        Para = EnforcePositiveParameters_Quadruped_v2(Para);

        [xTry1, solve1] = SolvePeriodicOrbit_Quadruped_v2(X1, Para, numOPTS);
        CheckStop(options);
        [xTry2, solve2] = SolvePeriodicOrbit_Quadruped_v2(X2, Para, numOPTS);
        CheckStop(options);

        if ~solve1.accepted
            error('Interim search failed for seed 1 at %s = %.6g.', ...
                parameterKey, Para(paramIdx));
        end
        if ~solve2.accepted
            error('Interim search failed for seed 2 at %s = %.6g.', ...
                parameterKey, Para(paramIdx));
        end

        [gaitsMatch, gait1, gait2] = SeedGaitsMatch_Quadruped_v2(xTry1, xTry2);
        if ~gaitsMatch
            error(['Parameter-varying seeds have mismatched gaits at %s = %.6g. ' ...
                'Seed 1: %s; Seed 2: %s.'], ...
                parameterKey, Para(paramIdx), gait1.text, gait2.text);
        end

        X1 = xTry1;
        X2 = xTry2;
        if ~isempty(options.PreviewFcn)
            options.PreviewFcn([[X1; Para], [X2; Para]], sprintf( ...
                'Parameter Varying | %s | %s = %.6g | %d/%d', ...
                options.Label, parameterKey, Para(paramIdx), stepIdx - 1, options.Steps));
        end
        Status(options, sprintf([ ...
            'Parameter Varying interim search\nDataset: %s\n' ...
            '%s = %.6g\nStep: %d/%d'], ...
            options.Label, parameterKey, Para(paramIdx), stepIdx - 1, options.Steps));
    end
end

function options = DefaultOptions(options)
    defaults = struct('Steps', 10, 'Label', '', 'StopFcn', [], 'PreviewFcn', [], 'StatusFcn', []);
    names = fieldnames(defaults);
    for i = 1:numel(names)
        if ~isfield(options, names{i})
            options.(names{i}) = defaults.(names{i});
        end
    end
end

function [paramIdx, parameterKey] = ResolveParameter(parameter)
    keys = {'kl', 'ks', 'j', 'll', 'osa', 'lb', 'krl'};
    if isnumeric(parameter)
        paramIdx = parameter;
    else
        paramIdx = find(strcmp(keys, char(string(parameter))), 1);
    end
    if isempty(paramIdx) || ~isscalar(paramIdx) || paramIdx < 1 || paramIdx > numel(keys) || paramIdx ~= round(paramIdx)
        error('ParameterInterimSearch_Quadruped_v2:Parameter', ...
            'The parameter must be an index 1-7 or one of %s.', strjoin(keys, ', '));
    end
    parameterKey = keys{paramIdx};
end

function CheckStop(options)
    if ~isempty(options.StopFcn) && options.StopFcn()
        error('ParameterInterimSearch_Quadruped_v2:Stopped', 'Parameter Varying stopped by the user.');
    end
end

function Status(options, message)
    if ~isempty(options.StatusFcn)
        options.StatusFcn(message);
    end
end
