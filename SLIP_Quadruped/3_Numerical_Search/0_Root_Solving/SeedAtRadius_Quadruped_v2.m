function [X2, info] = SeedAtRadius_Quadruped_v2(seed, radius, numOPTS, options)
%SEEDATRADIUS_QUADRUPED_V2 Second seed of a continuation pair at a state radius.
%   [X2, INFO] = SeedAtRadius_Quadruped_v2(SEED, RADIUS, NUMOPTS) finds a
%   periodic orbit X2 (22x1) with the parameters SEED.Para whose state
%   distance from SEED.X (SeedStateDistance_Quadruped_v2) is RADIUS and whose
%   gait matches SEED.X (SeedGaitsMatch_Quadruped_v2). fsolve (options
%   NUMOPTS) solves the residual of Quadrupedal_ZeroFun_v2 with one extra row,
%   (distance - RADIUS) / RADIUS, from guesses SEED.X + f*RADIUS*d along
%   directions d, with f = 1, 0.75, 0.5, 0.25 for each direction:
%       transported seed pair  towards OPTIONS.PreferredSecondSeed
%       branch neighbours      towards and away from SEED.results(:, SEED.index +- 1),
%                              when SEED has a branch (fields results, index)
%       state axes             +- states 1, 2, 3, 5, 6, 8, 10, 12
%       random                 8 directions from randn (rng fixes them)
%   The first guess that converges (exit flag > 0, periodic residual below
%   1e-9, distance within max(1e-7, 1e-4*RADIUS)) with the seed's gait wins.
%   Throws when none does, with the best residual and distance error seen.
%
%   [X2, INFO] = SeedAtRadius_Quadruped_v2(SEED, RADIUS, NUMOPTS, OPTIONS):
%       PreferredSecondSeed  []    22x1 guess tried first (e.g. a transported seed)
%       Label                'Second seed solver'   prefix of the status messages
%       LocalDirectionsOnly  false true: only the preferred seed and branch neighbours
%       StatusFcn            []    called with each status message (char)
%   INFO holds periodicResidualNorm, distance, distanceError, seed1GaitType,
%   seed1GaitAbbr, seed2GaitType, seed2GaitAbbr, exitflag, output and
%   attemptName (the direction that succeeded).
%
%   Example:
%       X2 = SeedAtRadius_Quadruped_v2(struct('X', X1, 'Para', Para), 0.05, numOPTS);

    if nargin < 3 || isempty(numOPTS)
        numOPTS = RootSolverOptions_Quadruped_v2();
    end
    if nargin < 4 || isempty(options)
        options = struct();
    end
    options = DefaultOptions(options);

    seed1Gait = SeedGait_Quadruped_v2(seed.X);
    if ~seed1Gait.valid
        error('Seed 1 gait could not be identified: %s', seed1Gait.reason);
    end

    guesses = SecondSeedDirections(seed, radius, options.PreferredSecondSeed, options.LocalDirectionsOnly);
    if isempty(guesses)
        error('No second-seed guesses could be generated.');
    end

    rollbackFactors = [1, 0.75, 0.5, 0.25];
    distanceTolerance = max(1e-7, 1e-4 * radius);
    bestResidual = Inf;
    bestDistanceError = Inf;
    bestMessage = '';

    for guessIdx = 1:numel(guesses)
        baseGuess = guesses(guessIdx);
        for factorIdx = 1:numel(rollbackFactors)
            rollbackFactor = rollbackFactors(factorIdx);
            guess = SecondSeedGuess(seed.X, baseGuess.direction, ...
                baseGuess.timingSource, radius, rollbackFactor);
            if rollbackFactor < 1
                Status(options, sprintf(['%s rollback triggered.\n' ...
                    'Attempt: %s\nRollback factor: %.2f\nTarget state distance: %.6g'], ...
                    options.Label, baseGuess.name, rollbackFactor, radius));
            else
                Status(options, sprintf(['%s in progress.\n' ...
                    'Attempt: %s\nTarget state distance: %.6g'], ...
                    options.Label, baseGuess.name, radius));
            end

            try
                [xTry, ~, exitflag, output] = fsolve(@SecondSeedResidual, guess, numOPTS);
                xTry = EventTimingRegulation(xTry(:));
                periodicResidual = Quadrupedal_ZeroFun_v2(xTry, seed.Para, 'skipSolve');
                periodicResidualNorm = ResidualNorm_Quadruped_v2(periodicResidual);
                distanceValue = SeedStateDistance_Quadruped_v2(seed.X, xTry);
                distanceError = abs(distanceValue - radius);
                if periodicResidualNorm < bestResidual || ...
                        (abs(periodicResidualNorm - bestResidual) < eps && distanceError < bestDistanceError)
                    bestResidual = periodicResidualNorm;
                    bestDistanceError = distanceError;
                    bestMessage = sprintf('best residual %.3e, best distance error %.3e', bestResidual, bestDistanceError);
                end

                if exitflag > 0 && periodicResidualNorm < 1e-9 && distanceError <= distanceTolerance
                    [gaitsMatch, ~, seed2Gait] = SeedGaitsMatch_Quadruped_v2(seed1Gait, xTry);
                    if ~gaitsMatch
                        bestMessage = sprintf('gait mismatch: seed 1 %s, candidate %s', ...
                            seed1Gait.text, seed2Gait.text);
                        continue;
                    end
                    X2 = xTry;
                    info = struct('periodicResidualNorm', periodicResidualNorm, ...
                        'distance', distanceValue, ...
                        'distanceError', distanceError, ...
                        'seed1GaitType', seed1Gait.type, ...
                        'seed1GaitAbbr', seed1Gait.abbr, ...
                        'seed2GaitType', seed2Gait.type, ...
                        'seed2GaitAbbr', seed2Gait.abbr, ...
                        'exitflag', exitflag, ...
                        'output', output, ...
                        'attemptName', baseGuess.name);
                    return;
                end
            catch solverException
                bestMessage = strrep(solverException.message, sprintf('\n'), ' | ');
            end
        end
    end

    if isempty(bestMessage)
        bestMessage = 'no valid candidate was found';
    end
    error('Could not find a valid second seed at radius %.6g (%s).', radius, bestMessage);

    function residual = SecondSeedResidual(X)
        dynamicsResidual = Quadrupedal_ZeroFun_v2(X, seed.Para, 'skipSolve');
        distanceResidual = (SeedStateDistance_Quadruped_v2(seed.X, X(:)) - radius) / max(radius, 1e-9);
        residual = [dynamicsResidual(:); distanceResidual];
    end
end

function options = DefaultOptions(options)
    defaults = struct('PreferredSecondSeed', [], ...
        'Label', 'Second seed solver', ...
        'LocalDirectionsOnly', false, ...
        'StatusFcn', []);
    names = fieldnames(defaults);
    for i = 1:numel(names)
        if ~isfield(options, names{i})
            options.(names{i}) = defaults.(names{i});
        end
    end
    if isempty(options.Label)
        options.Label = defaults.Label;
    end
end

function Status(options, message)
    if ~isempty(options.StatusFcn)
        options.StatusFcn(message);
    end
end

function guesses = SecondSeedDirections(seed, radius, preferredSecondSeed, localDirectionsOnly)
    guesses = struct('name', {}, 'direction', {}, 'timingSource', {});
    baseX = EventTimingRegulation(seed.X(:));

    if numel(preferredSecondSeed) >= 22
        preferredX = EventTimingRegulation(preferredSecondSeed(:));
        direction = UnitDirection(preferredX(1:13) - baseX(1:13));
        if ~isempty(direction)
            guesses(end + 1) = struct('name', 'transported seed pair', ...
                'direction', direction, ...
                'timingSource', preferredX);
        end
    end

    hasBranch = isfield(seed, 'results') && isfield(seed, 'index') && ...
        ~isempty(seed.results) && size(seed.results, 2) >= 2 && ~isempty(seed.index);
    if hasBranch
        pointCount = size(seed.results, 2);
        neighborOrder = unique([min(pointCount, seed.index + 1), max(1, seed.index - 1)], 'stable');
        for iNeighbor = 1:numel(neighborOrder)
            neighborIdx = neighborOrder(iNeighbor);
            if neighborIdx == seed.index
                continue;
            end
            neighborX = EventTimingRegulation(seed.results(1:22, neighborIdx));
            direction = UnitDirection(neighborX(1:13) - baseX(1:13));
            if ~isempty(direction)
                guesses(end + 1) = struct('name', sprintf('branch neighbor %d', neighborIdx), ... %#ok<AGROW>
                    'direction', direction, ...
                    'timingSource', neighborX);
                guesses(end + 1) = struct('name', sprintf('opposite branch neighbor %d', neighborIdx), ... %#ok<AGROW>
                    'direction', -direction, ...
                    'timingSource', baseX);
            end
        end
    end

    if localDirectionsOnly
        return;
    end

    preferredStateDirections = [1, 2, 3, 5, 6, 8, 10, 12];
    for iDir = 1:numel(preferredStateDirections)
        direction = zeros(13, 1);
        direction(preferredStateDirections(iDir)) = 1;
        guesses(end + 1) = struct('name', sprintf('state %d positive', preferredStateDirections(iDir)), ... %#ok<AGROW>
            'direction', direction, ...
            'timingSource', baseX);
        guesses(end + 1) = struct('name', sprintf('state %d negative', preferredStateDirections(iDir)), ... %#ok<AGROW>
            'direction', -direction, ...
            'timingSource', baseX);
    end

    for iRandom = 1:8
        direction = UnitDirection(randn(13, 1));
        guesses(end + 1) = struct('name', sprintf('random direction %d', iRandom), ... %#ok<AGROW>
            'direction', direction, ...
            'timingSource', baseX);
    end

    if isempty(guesses) && radius > 0
        direction = zeros(13, 1);
        direction(1) = 1;
        guesses = struct('name', 'fallback x velocity', 'direction', direction, 'timingSource', baseX);
    end
end

function direction = UnitDirection(directionIn)
    direction = directionIn(:);
    normValue = norm(direction);
    if normValue < 1e-12 || ~isfinite(normValue)
        direction = [];
        return;
    end
    direction = direction / normValue;
end

function guess = SecondSeedGuess(seedX, stateDirection, timingSource, radius, rollbackFactor)
    guess = EventTimingRegulation(seedX(:));
    timingSource = EventTimingRegulation(timingSource(:));
    guess(1:13) = seedX(1:13) + rollbackFactor * radius * stateDirection(:);
    guess(14:22) = timingSource(14:22);
    guess = EventTimingRegulation(guess);
end
