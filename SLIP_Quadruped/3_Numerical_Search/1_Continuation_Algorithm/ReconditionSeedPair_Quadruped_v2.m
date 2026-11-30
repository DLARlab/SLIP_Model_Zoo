function [X1, X2, info] = ReconditionSeedPair_Quadruped_v2(X1, X2, Para, Radius, numOPTS, options)
%RECONDITIONSEEDPAIR_QUADRUPED_V2 Put a transported seed pair back at the continuation radius.
%   [X1, X2, INFO] = ReconditionSeedPair_Quadruped_v2(X1, X2, PARA, RADIUS, NUMOPTS)
%   takes a seed pair moved to new parameters PARA (for example by
%   ParameterInterimSearch_Quadruped_v2):
%     1. X1 is re-solved (fsolve on Quadrupedal_ZeroFun_v2, options NUMOPTS)
%        when its residual is not below 1e-9; it must then be;
%     2. X2 is re-solved at state distance RADIUS from X1 by
%        SeedAtRadius_Quadruped_v2, trying the old X2 and the directions
%        along the pair only (LocalDirectionsOnly);
%     3. the pair must be within max(1e-7, 1e-4*RADIUS) of RADIUS and have
%        one identifiable gait, otherwise it throws.
%   INFO is the SeedAtRadius_Quadruped_v2 info with seed1ResidualNorm,
%   distance and distanceError of the final pair.
%
%   ReconditionSeedPair_Quadruped_v2(..., OPTIONS):
%       Label       ''    dataset name shown in the messages
%       StopFcn     []    called before and after the Seed 1 solve; returns
%                         true to stop (error ReconditionSeedPair_Quadruped_v2:Stopped),
%                         or throws its own error
%       PreviewFcn  []    PreviewFcn(results, title) with the final pair
%       StatusFcn   []    called with each status message (char)

    if nargin < 5 || isempty(numOPTS)
        numOPTS = RootSolverOptions_Quadruped_v2();
    end
    if nargin < 6 || isempty(options)
        options = struct();
    end
    options = DefaultOptions(options);

    X1 = EventTimingRegulation(X1(:));
    X2 = EventTimingRegulation(X2(:));
    Para = EnforcePositiveParameters_Quadruped_v2(Para(:));

    seed1ResidualNorm = ResidualNorm_Quadruped_v2(Quadrupedal_ZeroFun_v2(X1, Para, 'skipSolve'));
    if seed1ResidualNorm >= 1e-9
        CheckStop(options);
        Status(options, sprintf([ ...
            'Parameter Varying final seed refinement\nDataset: %s\n' ...
            'Seed 1 residual: %.3e\nTarget state distance: %.6g'], ...
            options.Label, seed1ResidualNorm, Radius));
        [X1, solve1] = SolvePeriodicOrbit_Quadruped_v2(X1, Para, numOPTS);
        CheckStop(options);
        seed1ResidualNorm = ResidualNorm_Quadruped_v2(Quadrupedal_ZeroFun_v2(X1, Para, 'skipSolve'));
        if solve1.exitflag <= 0 || seed1ResidualNorm >= 1e-9
            error('Final parameter-varying Seed 1 residual %.3e is not below 1e-9.', ...
                seed1ResidualNorm);
        end
    end

    transportedSeed = struct('datasetName', options.Label, ...
        'sourceMode', 'Parameter Varying', ...
        'index', 1, ...
        'percent', [], ...
        'X', X1, ...
        'Para', Para, ...
        'results', [X1, X2]);
    Status(options, sprintf([ ...
        'Parameter Varying final radius correction\nDataset: %s\n' ...
        'Transported state distance: %.6g\nTarget state distance: %.6g'], ...
        options.Label, SeedStateDistance_Quadruped_v2(X1, X2), Radius));
    [X2, info] = SeedAtRadius_Quadruped_v2(transportedSeed, Radius, numOPTS, ...
        struct('PreferredSecondSeed', X2, ...
        'Label', 'Parameter Varying final radius correction', ...
        'LocalDirectionsOnly', true, ...
        'StatusFcn', options.StatusFcn));

    distanceTolerance = max(1e-7, 1e-4 * Radius);
    finalDistance = SeedStateDistance_Quadruped_v2(X1, X2);
    finalDistanceError = abs(finalDistance - Radius);
    [gaitsMatch, gait1, gait2] = SeedGaitsMatch_Quadruped_v2(X1, X2);
    if finalDistanceError > distanceTolerance
        error('Final seed state-distance error %.3e exceeds tolerance %.3e.', ...
            finalDistanceError, distanceTolerance);
    end
    if ~gaitsMatch
        error('Final parameter-varying seed gait mismatch: Seed 1 %s; Seed 2 %s.', ...
            gait1.text, gait2.text);
    end

    info.seed1ResidualNorm = seed1ResidualNorm;
    info.distance = finalDistance;
    info.distanceError = finalDistanceError;
    if ~isempty(options.PreviewFcn)
        options.PreviewFcn([[X1; Para], [X2; Para]], sprintf( ...
            'Parameter Varying | final seed pair | radius %.6g', Radius));
    end
    Status(options, sprintf([ ...
        'Parameter Varying seed pair validated\nDataset: %s\n' ...
        'Gait: %s\nSeed residuals: %.3e, %.3e\n' ...
        'State distance: %.6g\nDistance error: %.3e'], ...
        options.Label, gait1.abbr, seed1ResidualNorm, info.periodicResidualNorm, ...
        finalDistance, finalDistanceError));
end

function options = DefaultOptions(options)
    defaults = struct('Label', '', 'StopFcn', [], 'PreviewFcn', [], 'StatusFcn', []);
    names = fieldnames(defaults);
    for i = 1:numel(names)
        if ~isfield(options, names{i})
            options.(names{i}) = defaults.(names{i});
        end
    end
end

function CheckStop(options)
    if ~isempty(options.StopFcn) && options.StopFcn()
        error('ReconditionSeedPair_Quadruped_v2:Stopped', 'Parameter Varying stopped by the user.');
    end
end

function Status(options, message)
    if ~isempty(options.StatusFcn)
        options.StatusFcn(message);
    end
end
