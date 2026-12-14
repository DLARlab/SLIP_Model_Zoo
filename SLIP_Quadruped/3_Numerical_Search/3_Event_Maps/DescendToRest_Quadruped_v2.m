function result = DescendToRest_Quadruped_v2(state, opts)
%DESCENDTOREST_QUADRUPED_V2 Follow a periodic-solution family toward zero speed.
%   RESULT = DescendToRest_Quadruped_v2(STATE, OPTS) starts at STATE.Z
%   (22x1) at positive mean speed STATE.speed and holds STATE.Para (7x1)
%   fixed. The first zero crossing ('joins') or positive speed minimum
%   ('folds') ends the run. Other statuses are 'wrong-direction', 'no-end'
%   and 'failed'.
%   RESULT records the accepted columns and their speed, energy and push
%   margin g, with the limiting leg and phase. The junction is interpolated
%   at zero speed. gmin includes the junction on a join and ends at the
%   minimum-speed column on a fold. gminIndex is NaN when the interpolated
%   junction is the minimum and has no accepted column at zero speed.
%   OPTS overrides Radius (0.02), MaxColumns (400), numOPTS, continuation
%   runOptions and Verbose (false). OPTS.SpeedRatio is a positive ratio or
%   vector tried in order to solve the second orbit. The default is
%   [1.04 1.02 1.01 0.99 0.98]. Ratios above 1 place the solved orbit first
%   and ratios below 1 place it second, so the initial secant descends.
%   RESULT.seedRatio is the first ratio that solves, or NaN if none solves.
%
%   See also TrackFixedSpeed_Quadruped_v2, NumericalContinuation1D_Quadruped_v2,
%   ContactAdmissibility, ContactMargins_Quadruped_v2.

    if nargin < 2 || isempty(opts), opts = struct(); end
    opts = DescentSettings(opts);
    validateattributes(state.Z, {'numeric'}, {'size', [22 1], 'real', 'finite'}, mfilename, 'state.Z');
    validateattributes(state.Para, {'numeric'}, {'size', [7 1], 'real', 'finite'}, mfilename, 'state.Para');
    validateattributes(state.speed, {'numeric'}, {'scalar', 'real', 'positive', 'finite'}, mfilename, 'state.speed');
    validateattributes(opts.Radius, {'numeric'}, {'scalar', 'real', 'positive', 'finite'}, mfilename, 'Radius');
    validateattributes(opts.MaxColumns, {'numeric'}, {'scalar', 'integer', 'positive', 'finite'}, mfilename, 'MaxColumns');
    validateattributes(opts.SpeedRatio, {'numeric'}, ...
        {'vector', 'real', 'positive', 'finite', 'nonempty'}, mfilename, 'SpeedRatio');
    if any(opts.SpeedRatio == 1)
        error('DescendToRest_Quadruped_v2:SpeedRatio', 'SpeedRatio entries must differ from 1.');
    end

    started = tic;
    result = Descend(state, opts);
    result = MinimumMargin(result);
    result.seconds = toc(started);
    if opts.Verbose
        fprintf('Descend to rest | %s | %d columns | %.3f s\n', ...
            result.status, size(result.columns, 2), result.seconds);
    end
end

function result = Descend(state, opts)
    result = struct('status', 'no-end', 'message', '', 'columns', zeros(29, 0), ...
        'speed', zeros(1, 0), 'energy', zeros(1, 0), 'g', zeros(1, 0), ...
        'leg', zeros(1, 0), 'phase', zeros(1, 0), 'seconds', NaN, 'seedRatio', NaN, ...
        'junction', struct('energy', NaN, 'g', NaN), ...
        'fold', struct('index', NaN, 'speed', NaN, 'energy', NaN, 'g', NaN), ...
        'gmin', NaN, 'gminIndex', NaN, 'gminSpeed', NaN, 'gminEnergy', NaN);
    stop = false;
    try
        trackOpts = struct('numOPTS', opts.numOPTS);
        for ratio = opts.SpeedRatio(:).'
            seed = state;
            seed.speed = ratio * state.speed;
            [seed, track] = TrackFixedSpeed_Quadruped_v2(seed, state.Para, trackOpts);
            if strcmp(track.status, 'ok')
                result.seedRatio = ratio;
                break;
            end
        end
        if isnan(result.seedRatio)
            result.status = 'failed';
            result.message = sprintf('Could not solve a descent seed at ratios %s (last residual %.9g). %s', ...
                mat2str(opts.SpeedRatio(:).'), track.residual, track.message);
            return;
        end

        if result.seedRatio > 1
            X1 = seed.Z;
            X2 = state.Z;
        else
            X1 = state.Z;
            X2 = seed.Z;
        end
        ro = opts.runOptions;
        ro.AllowNegativeSpeed = true;
        ro.CoupletChangeGraceSteps = opts.MaxColumns + 1000;
        ro.MaxIterationsPerDirection = opts.MaxColumns;
        ro.Callbacks.onAcceptedPoint = @AcceptedPoint;
        ro.Callbacks.onControl = @StopRequested;
        flags = ContinueQuietly(X1, X2, state.Para, opts, ro);
        if strcmp(result.status, 'no-end')
            result.message = char(flags(1));
        end
    catch ME
        result.status = 'failed';
        result.message = ME.message;
        result.junction = struct('energy', NaN, 'g', NaN);
        result.fold = struct('index', NaN, 'speed', NaN, 'energy', NaN, 'g', NaN);
    end

    function AcceptedPoint(point)
        if stop, return; end
        try
            Z = point.X(1:22);
            column = [Z(:); point.Para(:)];
            [adm, margin] = Measure(column);
            k = numel(result.speed) + 1;
            result.columns(:, k) = column;
            result.speed(k) = adm.meanSpeed;
            result.energy(k) = adm.energy;
            result.g(k) = margin.pull;
            result.leg(k) = margin.pullLeg;
            result.phase(k) = margin.phase;

            v = result.speed;
            if v(k) <= 0
                result.junction = Junction(k);
                result.status = 'joins';
            elseif k >= 3 && v(k-1) < v(k-2) && v(k) > v(k-1) && v(k-1) > 0
                i = k - 1;
                result.fold = struct('index', i, 'speed', v(i), ...
                    'energy', result.energy(i), 'g', result.g(i));
                result.status = 'folds';
            elseif k == 1 && v(k) > state.speed
                result.status = 'wrong-direction';
                result.message = 'The first accepted orbit is faster than the anchor.';
            end
        catch ME
            % Continuation handles callback exceptions internally. Preserve
            % the measurement failure here so it also stops this descent.
            result.status = 'failed';
            result.message = ME.message;
        end
        stop = ~strcmp(result.status, 'no-end');
    end

    function stopRequested = StopRequested()
        stopRequested = stop;
    end

    function junction = Junction(k)
        v = result.speed(k);
        energy = result.energy(k);
        g = result.g(k);
        if v == 0
            junction = struct('energy', energy, 'g', g);
            return;
        end
        if k > 1
            prevSpeed = result.speed(k-1);
            prevEnergy = result.energy(k-1);
            prevG = result.g(k-1);
        else
            % If the first accepted point crosses zero, use the last seed.
            [adm, margin] = Measure([X2; state.Para]);
            prevSpeed = adm.meanSpeed;
            prevEnergy = adm.energy;
            prevG = margin.pull;
            if prevSpeed <= 0
                error('DescendToRest_Quadruped_v2:InvalidAnchor', ...
                    'The last seed must have positive measured mean speed.');
            end
        end
        fraction = prevSpeed / (prevSpeed - v);
        junction = struct('energy', prevEnergy + fraction * (energy - prevEnergy), ...
            'g', prevG + fraction * (g - prevG));
    end
end

function flags = ContinueQuietly(X1, X2, Para, opts, ro) %#ok<INUSD>
    logFolder = tempname;
    [created, message] = mkdir(logFolder);
    if ~created
        error('DescendToRest_Quadruped_v2:LogFolder', '%s', message);
    end
    cleanup = onCleanup(@() rmdir(logFolder, 's'));
    ro.LogFolder = logFolder;
    [~, ~, flags] = evalc('NumericalContinuation1D_Quadruped_v2(X1, X2, Para, opts.Radius, opts.numOPTS, ro)');
end

function [adm, margin] = Measure(column)
    adm = ContactAdmissibility(column);
    margin = ContactMargins_Quadruped_v2(column(1:22), column(23:29));
    if ~adm.valid || ~isfinite(adm.energy) || ~margin.valid
        error('DescendToRest_Quadruped_v2:InvalidMeasurement', ...
            'Could not measure the speed, energy and push margin of the orbit.');
    end
end

function result = MinimumMargin(result)
    last = numel(result.g);
    if strcmp(result.status, 'joins')
        last = last - 1;
    elseif strcmp(result.status, 'folds')
        last = result.fold.index;
    end
    if last > 0
        [result.gmin, i] = min(result.g(1:last));
        result.gminIndex = i;
        result.gminSpeed = result.speed(i);
        result.gminEnergy = result.energy(i);
    end
    if strcmp(result.status, 'joins') && (last == 0 || result.junction.g < result.gmin)
        result.gmin = result.junction.g;
        result.gminIndex = NaN;
        result.gminSpeed = 0;
        result.gminEnergy = result.junction.energy;
        if result.speed(end) == 0, result.gminIndex = numel(result.speed); end
    end
end

function opts = DescentSettings(opts)
    runOptions = struct('PreserveSeedOrder', true, 'DirectionCount', 1, ...
        'AdmissibilityPreset', 'search', 'RequireRetraction', false, ...
        'CoupletChangeGraceSteps', 60, 'ResetFigureOnStart', false, ...
        'ClearCommandWindow', false, 'IlluSols', false, 'DisplayCommandStatus', false, ...
        'DirectionPauseSeconds', 0, 'FailurePauseSeconds', 0, ...
        'RadiusReductionPauseSeconds', 0, 'SaveTempSol', false);
    numOPTS = optimset('Algorithm', 'levenberg-marquardt', 'Display', 'off', ...
        'TolFun', 1e-12, 'TolX', 1e-12, 'MaxIter', 400, 'MaxFunEvals', 20000);
    defaults = struct('Radius', 0.02, 'MaxColumns', 400, 'SpeedRatio', [1.04 1.02 1.01 0.99 0.98], ...
        'numOPTS', numOPTS, 'runOptions', struct(), 'Verbose', false);
    opts = ApplyDefaults(opts, defaults);
    opts.runOptions = ApplyDefaults(opts.runOptions, runOptions);
    if ~isfield(opts.runOptions, 'Callbacks') || isempty(opts.runOptions.Callbacks)
        opts.runOptions.Callbacks = struct();
    end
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
