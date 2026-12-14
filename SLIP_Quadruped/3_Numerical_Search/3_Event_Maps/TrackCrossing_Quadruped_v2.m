function [state, info] = TrackCrossing_Quadruped_v2(state, ParaNew, opts)
%TRACKCROSSING_QUADRUPED_V2 Track a parent branch's +1 crossing in parameter space.
%   [STATE, INFO] = TrackCrossing_Quadruped_v2(STATE, PARANEW, OPTS) carries
%   STATE.pair (29x2) from STATE.Para (7x1) to PARANEW (7x1), extends the
%   branch on either side, and refines the matched crossing. STATE also
%   holds Zc (22x1), direction (12x1, unit), multiplier (1x2), orientation
%   (slope sign against energy), and energy at Zc.
%   OPTS overrides Radius (0.02), Steps (8), MaxSteps (32), CarrySteps (2),
%   CarryTolerance (1e-9), CosineMin (0.9), AmbiguityRatio (2), InPlace
%   (true), SpeedTolerance (1e-6), numOPTS, continuation runOptions and
%   Verbose (false). In-place seeds are carried at zero mean speed and
%   at their respective starting energies to keep them on the parent
%   branch and distinct near the crossing.
%   INFO holds status, message, stretch, detections, candidates, chosen,
%   refinement and seconds. STATE is updated when INFO.status is 'ok'.
%
%   See also ParameterInterimSearch_Quadruped_v2, FloquetAnalysis_Quadruped_v2,
%   CriticalOrbitRefinement_Quadruped_v2, OrbitSignature.

    if nargin < 3 || isempty(opts), opts = struct(); end
    opts = TrackSettings(opts);
    started = tic;
    [state, info] = Track(state, ParaNew(:), opts);
    info.seconds = toc(started);
    if opts.Verbose
        fprintf('Track +1 | J=%.6g | ll=%.6g | %s | %.3f s\n', ...
            ParaNew(3), ParaNew(4), info.status, info.seconds);
    end
end

function [state, info] = Track(state, ParaNew, opts)
    noDetections = struct('type', {}, 'columns', {}, 'coordinate', {}, ...
        'mode', {}, 'multiplier', {}, 'direction', {});
    noCandidates = table(zeros(0, 2), zeros(0, 1), zeros(0, 1), zeros(0, 1), ...
        'VariableNames', {'columns', 'cosine', 'orientation', 'distance'});
    info = struct('status', '', 'message', '', 'stretch', zeros(29, 0), ...
        'detections', noDetections, 'candidates', noCandidates, ...
        'chosen', [], 'refinement', []);

    X1 = state.pair(1:22, 1);
    X2 = state.pair(1:22, 2);
    Para = state.Para(:);
    try
        if opts.InPlace && any(ParaNew ~= Para)
            [X1, X2] = CarryInPlace(state.pair, Para, ParaNew, opts);
            Para = ParaNew;
        elseif ~opts.InPlace
            carryOptions = struct('Steps', opts.CarrySteps);
            for i = find(ParaNew ~= Para).'
                [X1, X2, Para] = ParameterInterimSearch_Quadruped_v2( ...
                    X1, X2, Para, i, ParaNew(i), opts.numOPTS, carryOptions);
            end
        end
    catch ME
        info.status = 'carry-failed';
        info.message = ME.message;
        return;
    end
    if ~isequal(Para, ParaNew)
        info.status = 'carry-failed';
        info.message = 'The carried seeds did not reach the requested parameters.';
        return;
    end

    tempFolder = tempname;
    [created, message] = mkdir(tempFolder);
    if ~created
        info.status = 'continuation-failed';
        info.message = message;
        return;
    end
    cleanup = onCleanup(@() rmdir(tempFolder, 's'));
    runOptions = opts.runOptions;
    runOptions.LogFolder = tempFolder;
    runOptions.TemporarySolutionFile = fullfile(tempFolder, 'solution_tempo.mat');
    floquetOptions = struct('Verbose', false, 'LogFile', fullfile(tempFolder, 'floquet.log'));

    steps = opts.Steps;
    while true
        runOptions.MaxIterationsPerDirection = steps;
        info.stretch = zeros(29, 0);
        info.detections = noDetections;
        info.candidates = noCandidates;
        try
            [stretch, energy] = Stretch(X1, X2, Para, opts, runOptions);
        catch ME
            info.status = 'continuation-failed';
            info.message = ME.message;
            return;
        end
        info.stretch = stretch;
        n = size(stretch, 2);
        if n < 4
            info.status = 'continuation-failed';
            info.message = sprintf('The parent stretch contains only %d columns.', n);
            return;
        end

        try
            F = FloquetAnalysis_Quadruped_v2(stretch, 1:n, [], floquetOptions);
        catch ME
            info.status = 'floquet-failed';
            info.message = ME.message;
            return;
        end
        info.detections = F.bifurcations(strcmp({F.bifurcations.type}, '+1'));
        [info.candidates, matches] = RankCandidates(info.detections, stretch, energy, [X1; Para], state, opts);
        if ~isempty(matches), break; end
        if steps >= opts.MaxSteps
            info.status = 'lost';
            info.message = 'No +1 crossing matched the direction and orientation.';
            return;
        end
        steps = min(2 * steps, opts.MaxSteps);
    end

    distance = info.candidates.distance;
    if numel(matches) > 1 && distance(2) < opts.AmbiguityRatio * distance(1)
        info.status = 'ambiguous';
        info.message = 'Two matching +1 crossings are too close in signature distance.';
        return;
    end
    detection = info.detections(matches(1));
    info.chosen = detection;
    try
        [Zc, info.refinement] = CriticalOrbitRefinement_Quadruped_v2(stretch, detection, [], opts.numOPTS);
        if ~RefinementAccepted(info.refinement)
            info.status = 'refinement-failed';
            info.message = sprintf('Critical orbit refinement returned %s.', info.refinement.status);
            return;
        end
        critical = ContactAdmissibility([Zc(:); Para]);
    catch ME
        info.status = 'refinement-failed';
        info.message = ME.message;
        return;
    end
    if ~isfinite(critical.energy)
        info.status = 'refinement-failed';
        info.message = 'Could not measure the energy of the refined orbit.';
        return;
    end

    state.Para = ParaNew;
    state.pair = stretch(:, detection.columns);
    state.Zc = Zc(:);
    state.direction = detection.direction(:) / norm(detection.direction);
    state.multiplier = real(detection.multiplier(:).');
    state.orientation = info.candidates.orientation(1);
    state.energy = critical.energy;
    info.status = 'ok';
end

function [X1, X2] = CarryInPlace(pair, Para0, ParaNew, opts)
    validateattributes(opts.CarrySteps, {'numeric'}, {'scalar', 'integer', 'positive'}, ...
        mfilename, 'CarrySteps');
    adm = ContactAdmissibility(pair);
    seeds = pair(1:22, :);
    for k = 1:opts.CarrySteps
        Para = Para0 + (k/opts.CarrySteps)*(ParaNew - Para0);
        for i = 1:2
            try
                [z, r] = fsolve(@(z) InPlaceResidual(z, Para, adm.energy(i)), ...
                    seeds(:, i), opts.numOPTS);
            catch ME
                error('TrackCrossing_Quadruped_v2:InPlaceCarry', ...
                    'In-place carry failed for seed %d at step %d: %s', i, k, ME.message);
            end
            residual = norm(r, inf);
            if any(~isfinite(r)) || ~(residual <= opts.CarryTolerance)
                error('TrackCrossing_Quadruped_v2:InPlaceCarry', ...
                    'In-place carry failed for seed %d at step %d (residual %.9g, tolerance %.9g).', ...
                    i, k, residual, opts.CarryTolerance);
            end
            seeds(:, i) = z;
        end
    end
    X1 = seeds(:, 1);
    X2 = seeds(:, 2);
end

function r = InPlaceResidual(z, Para, energy)
    r = Quadrupedal_ZeroFun_v2(z, Para, 'skipSolve');
    adm = ContactAdmissibility([z; Para]);
    r = [r(:); adm.meanSpeed; adm.energy - energy];
end

function [stretch, energy] = Stretch(X1, X2, Para, opts, runOptions) %#ok<INUSD>
    % Continuation prints a completion message even with status display off.
    [~, forward] = evalc('NumericalContinuation1D_Quadruped_v2(X1, X2, Para, opts.Radius, opts.numOPTS, runOptions)');
    [~, backward] = evalc('NumericalContinuation1D_Quadruped_v2(X2, X1, Para, opts.Radius, opts.numOPTS, runOptions)');
    stretch = [fliplr(backward(:, 3:end)), [X1; Para], [X2; Para], forward(:, 3:end)];
    adm = ContactAdmissibility(stretch);
    energy = adm.energy;
    if opts.InPlace
        inPlace = abs(adm.meanSpeed) <= opts.SpeedTolerance;
        a = size(backward, 2) - 1;
        b = a + 1;
        if ~all(inPlace(a:b))
            error('TrackCrossing_Quadruped_v2:SeedsNotInPlace', ...
                'The continuation seeds are not both in place (mean speeds %.9g and %.9g).', ...
                adm.meanSpeed(a), adm.meanSpeed(b));
        end
        first = find([true, ~inPlace(1:a-1)], 1, 'last');
        last = b - 1 + find([~inPlace(b+1:end), true], 1, 'first');
        stretch = stretch(:, first:last);
        energy = energy(first:last);
    end
end

function [candidates, matches] = RankCandidates(detections, stretch, energy, seed, state, opts)
    columns = zeros(0, 2);
    cosine = zeros(0, 1);
    orientation = zeros(0, 1);
    matches = zeros(0, 1);
    reference = state.direction(:) / norm(state.direction);
    for i = 1:numel(detections)
        detection = detections(i);
        cols = detection.columns;
        direction = detection.direction(:);
        similarity = abs(reference' * direction) / norm(direction);
        slope = sign(diff(real(detection.multiplier)) * diff(energy(cols)));
        if similarity >= opts.CosineMin && slope == state.orientation
            columns(end+1, :) = cols; %#ok<AGROW>
            cosine(end+1, 1) = similarity; %#ok<AGROW>
            orientation(end+1, 1) = slope; %#ok<AGROW>
            matches(end+1, 1) = i; %#ok<AGROW>
        end
    end
    order = zeros(0, 1);
    distance = zeros(0, 1);
    if ~isempty(matches)
        signatures = OrbitSignature([seed, stretch(:, columns(:, 1))]);
        distance = vecnorm(signatures(:, 2:end) - signatures(:, 1), 2, 1).';
        [~, order] = sort(distance);
        order = order(isfinite(distance(order)));
    end
    candidates = table(columns(order, :), cosine(order), orientation(order), distance(order), ...
        'VariableNames', {'columns', 'cosine', 'orientation', 'distance'});
    matches = matches(order);
end

function accepted = RefinementAccepted(info)
    % Same acceptance rule as BranchDaughters_Quadruped_v2.
    accepted = strcmp(info.status, 'refined') || ...
        (strcmp(info.status, 'bracket') && abs(info.g) <= 1e-4);
end

function opts = TrackSettings(opts)
    runOptions = struct('PreserveSeedOrder', true, 'DirectionCount', 1, ...
        'AdmissibilityPreset', 'search', 'RequireRetraction', false, 'CoupletChangeGraceSteps', 60, ...
        'ResetFigureOnStart', false, 'ClearCommandWindow', false, 'IlluSols', false, ...
        'DisplayCommandStatus', false, 'DirectionPauseSeconds', 0, 'FailurePauseSeconds', 0, ...
        'RadiusReductionPauseSeconds', 0, 'SaveTempSol', false);
    numOPTS = optimset('Algorithm', 'levenberg-marquardt', 'Display', 'off', ...
        'TolFun', 1e-12, 'TolX', 1e-12, 'MaxIter', 400, 'MaxFunEvals', 20000);
    defaults = struct('Radius', 0.02, 'Steps', 8, 'MaxSteps', 32, 'CarrySteps', 2, ...
        'CarryTolerance', 1e-9, 'CosineMin', 0.9, 'AmbiguityRatio', 2, ...
        'InPlace', true, 'SpeedTolerance', 1e-6, ...
        'numOPTS', numOPTS, 'Verbose', false, 'runOptions', struct());
    opts = ApplyDefaults(opts, defaults);
    opts.runOptions = ApplyDefaults(opts.runOptions, runOptions);
end

function opts = ApplyDefaults(opts, defaults)
    names = fieldnames(defaults);
    for i = 1:numel(names)
        name = names{i};
        if ~isfield(opts, name) || isempty(opts.(name))
            opts.(name) = defaults.(name);
        end
    end
end
