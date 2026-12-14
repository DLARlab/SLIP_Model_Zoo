function result = FollowDaughter_Quadruped_v2(Zc, Para, bifurcation, parent, opts)
%FOLLOWDAUGHTER_QUADRUPED_V2 Follow one daughter ray from a +1 crossing.
%   RESULT = FollowDaughter_Quadruped_v2(ZC, PARA, BIFURCATION, PARENT, OPTS)
%   switches at the refined crossing ZC and continues one daughter ray at
%   fixed PARA. PARENT holds the columns named by BIFURCATION.columns.
%   OPTS.Measure must return a 1xK row for a 29xK matrix of orbit columns.
%   The ray is selected by Symmetry ('' accepts any) and Ray (1), the
%   one-based index among the matching rays.
%
%   OPTS overrides Radius (0.05), PieceSteps (60), SpeedLimit (9),
%   ColumnLimit (900), Noise (1e-7), ReturnLevel (1e-3), CrossingAngle
%   (0.2), numOPTS, runOptions, switchOptions and Verbose (false).
%   The branch ends at the first column exceeding SpeedLimit ('fast'),
%   crossing or returning to zero after a measure excursion ('returned'),
%   ending a piece with a non-iteration-limit flag ('stopped'), or
%   exceeding ColumnLimit ('limit'). Ties follow that order. Both kinds
%   of return keep the right column, after the measure's previous maximum
%   magnitude exceeds ReturnLevel.
%
%   RESULT holds the retained columns and corresponding speeds and
%   measures, their extrema, the end column and values, the piece flags,
%   the index and symmetry of the selected switching ray, the switching
%   info and elapsed seconds. Failures report 'switch-failed', 'no-ray'
%   or 'continuation-failed' with a message.
%
%   See also BranchSwitching_Quadruped_v2, NumericalContinuation1D_Quadruped_v2,
%   TrackCrossing_Quadruped_v2, ContactAdmissibility.

    if nargin < 5 || isempty(opts), opts = struct(); end
    opts = FollowSettings(opts);
    validateattributes(Zc, {'numeric'}, {'vector', 'numel', 22, 'real', 'finite'}, mfilename, 'Zc');
    validateattributes(Para, {'numeric'}, {'vector', 'numel', 7, 'real', 'finite'}, mfilename, 'Para');
    validateattributes(parent, {'numeric'}, {'2d', 'nrows', 29, 'real', 'nonempty'}, mfilename, 'parent');

    started = tic;
    result = Follow(Zc(:), Para(:), bifurcation, parent, opts);
    if ~isempty(result.columns)
        kept = 1:result.column;
        result.columns = result.columns(:, kept);
        result.speeds = result.speeds(kept);
        result.measures = result.measures(kept);
        result.meanSpeed = result.speeds(end);
        result.measure = result.measures(end);
        result.minSpeed = min(result.speeds);
        result.maxSpeed = max(result.speeds);
        result.maxMeasure = max(abs(result.measures));
    end
    result.seconds = toc(started);
end

function result = Follow(Zc, Para, bifurcation, parent, opts)
    result = struct('status', '', 'message', '', 'column', NaN, 'meanSpeed', NaN, ...
        'measure', NaN, 'flag', "", 'flags', strings(1, 0), 'columns', zeros(29, 0), ...
        'speeds', zeros(1, 0), 'measures', zeros(1, 0), 'minSpeed', NaN, ...
        'maxSpeed', NaN, 'maxMeasure', NaN, 'ray', NaN, 'symmetry', '', ...
        'switching', [], 'seconds', NaN);
    switchOptions = opts.switchOptions;
    switchOptions.ParentBranch = parent;
    try
        [seeds1, seeds2, Para, result.switching] = BranchSwitching_Quadruped_v2( ...
            Zc, Para, bifurcation, opts.Radius, opts.numOPTS, switchOptions);
    catch ME
        result.status = 'switch-failed';
        result.message = ME.message;
        return;
    end
    rays = result.switching.rays;
    if isempty(rays)
        result.status = 'switch-failed';
        result.message = result.switching.status;
        return;
    end
    matches = 1:numel(rays);
    if strlength(opts.Symmetry) > 0
        matches = find(strcmp({rays.symmetry}, opts.Symmetry));
    end
    if opts.Ray > numel(matches)
        result.status = 'no-ray';
        result.message = sprintf('Requested matching ray %d, but found %d for symmetry "%s".', ...
            opts.Ray, numel(matches), opts.Symmetry);
        return;
    end
    result.ray = matches(opts.Ray);
    result.symmetry = rays(result.ray).symmetry;
    X1 = seeds1(:, result.ray);
    X2 = seeds2(:, result.ray);

    tempFolder = tempname;
    [created, message] = mkdir(tempFolder);
    if ~created
        result.status = 'continuation-failed';
        result.message = message;
        return;
    end
    cleanup = onCleanup(@() rmdir(tempFolder, 's'));
    runOptions = opts.runOptions;
    runOptions.LogFolder = tempFolder;
    runOptions.TemporarySolutionFile = fullfile(tempFolder, 'solution_tempo.mat');
    runOptions.DirectionCount = 1;
    runOptions.PreserveSeedOrder = true;
    runOptions.MaxIterationsPerDirection = opts.PieceSteps;
    runOptions.CoupletChangeGraceSteps = opts.PieceSteps;

    while true
        try
            [piece, flag, pieceInfo] = ContinueQuietly(X1, X2, Para, opts, runOptions);
        catch ME
            result.status = 'continuation-failed';
            result.message = ME.message;
            return;
        end
        previousCount = size(result.columns, 2);
        % Replace both seeds with the representatives returned by this piece.
        prefix = 1:max(0, previousCount - 2);
        result.columns = [result.columns(:, prefix), piece];
        result.speeds = [result.speeds(prefix), pieceInfo.admissibility.meanSpeed];
        count = size(result.columns, 2);
        result.measures = opts.Measure(result.columns);
        validateattributes(result.measures, {'numeric'}, {'size', [1 count], 'real', 'finite'}, ...
            mfilename, 'Measure output');
        result.column = count;
        result.flag = flag;
        result.flags(end+1) = flag;
        if opts.Verbose
            fprintf('Follow daughter | %d columns | mean speed %.6g | measure %.6g\n', ...
                count, result.speeds(end), result.measures(end));
        end

        [kind, cut] = EarliestStop(result.speeds, result.measures, flag, opts);
        if ~isempty(cut)
            statuses = {'fast', 'returned', 'stopped', 'limit'};
            messages = {sprintf('Mean speed exceeded %.6g.', opts.SpeedLimit), ...
                'The measure returned to zero.', char(flag), ...
                sprintf('The branch exceeded %d columns.', opts.ColumnLimit)};
            result.status = statuses{kind};
            result.message = messages{kind};
            result.column = cut;
            return;
        end
        if size(piece, 2) <= 2 || count <= previousCount
            result.status = 'continuation-failed';
            result.message = 'The iteration-limited piece added no new columns.';
            return;
        end
        X1 = result.columns(1:22, end-1);
        X2 = result.columns(1:22, end);
    end
end

function [piece, flag, info] = ContinueQuietly(X1, X2, Para, opts, runOptions) %#ok<INUSD>
    % Continuation prints a completion message even with status display off.
    [~, piece, flag, info] = evalc('NumericalContinuation1D_Quadruped_v2(X1, X2, Para, opts.Radius, opts.numOPTS, runOptions)');
end

function [kind, column] = EarliestStop(speeds, measures, flag, opts)
    before = measures(1:end-1);
    after = measures(2:end);
    crossed = sign(before).*sign(after) < 0 & ...
        max(abs(before), abs(after)) > opts.Noise & abs(before) < opts.CrossingAngle;
    returned = abs(before) > opts.Noise & abs(after) <= opts.Noise;
    departed = cummax(abs(before)) > opts.ReturnLevel;
    stops = false(4, numel(speeds));
    stops(1, :) = speeds > opts.SpeedLimit;
    stops(2, 2:end) = departed & (crossed | returned);
    stops(3, end) = ~strcmp(flag, 'Maximum iteration count reached.');
    stops(4, :) = (1:numel(speeds)) > opts.ColumnLimit;
    % FIND visits the columns in branch order and breaks ties by stop type.
    [kind, column] = find(stops, 1);
end

function opts = FollowSettings(opts)
    validateattributes(opts, {'struct'}, {'scalar'}, mfilename, 'opts');
    if ~isfield(opts, 'Measure') || isempty(opts.Measure)
        error('FollowDaughter_Quadruped_v2:MeasureRequired', 'opts.Measure is required.');
    end
    validateattributes(opts.Measure, {'function_handle'}, {'scalar'}, mfilename, 'Measure');

    runOptions = struct('AdmissibilityPreset', 'search', 'RequireRetraction', false, ...
        'ResetFigureOnStart', false, 'ClearCommandWindow', false, 'IlluSols', false, ...
        'DisplayCommandStatus', false, 'DirectionPauseSeconds', 0, 'FailurePauseSeconds', 0, ...
        'RadiusReductionPauseSeconds', 0, 'SaveTempSol', false);
    switchOptions = struct('AdmissibilityPreset', 'search', 'RequireRetraction', false);
    numOPTS = optimset('Algorithm', 'levenberg-marquardt', 'Display', 'off', ...
        'TolFun', 1e-12, 'TolX', 1e-12, 'MaxIter', 400, 'MaxFunEvals', 20000);
    defaults = struct('Radius', 0.05, 'Symmetry', '', 'Ray', 1, 'SpeedLimit', 9, ...
        'PieceSteps', 60, 'ColumnLimit', 900, 'Noise', 1e-7, 'ReturnLevel', 1e-3, ...
        'CrossingAngle', 0.2, 'numOPTS', numOPTS, 'runOptions', struct(), ...
        'switchOptions', struct(), 'Verbose', false);
    opts = ApplyDefaults(opts, defaults);
    validateattributes(opts.runOptions, {'struct'}, {'scalar'}, mfilename, 'runOptions');
    validateattributes(opts.switchOptions, {'struct'}, {'scalar'}, mfilename, 'switchOptions');
    opts.runOptions = ApplyDefaults(opts.runOptions, runOptions);
    opts.switchOptions = ApplyDefaults(opts.switchOptions, switchOptions);

    attrs = {'scalar', 'real', 'finite'};
    validateattributes(opts.Radius, {'numeric'}, [attrs, {'positive'}], mfilename, 'Radius');
    validateattributes(opts.SpeedLimit, {'numeric'}, attrs, mfilename, 'SpeedLimit');
    validateattributes(opts.Noise, {'numeric'}, [attrs, {'nonnegative'}], mfilename, 'Noise');
    validateattributes(opts.ReturnLevel, {'numeric'}, [attrs, {'nonnegative'}], mfilename, 'ReturnLevel');
    validateattributes(opts.CrossingAngle, {'numeric'}, [attrs, {'positive'}], mfilename, 'CrossingAngle');
    validateattributes(opts.Ray, {'numeric'}, [attrs, {'integer', 'positive'}], mfilename, 'Ray');
    validateattributes(opts.PieceSteps, {'numeric'}, [attrs, {'integer', 'positive'}], mfilename, 'PieceSteps');
    validateattributes(opts.ColumnLimit, {'numeric'}, [attrs, {'integer', 'positive'}], mfilename, 'ColumnLimit');
    validateattributes(opts.Verbose, {'logical', 'numeric'}, {'scalar', 'binary'}, mfilename, 'Verbose');
    validateattributes(opts.Symmetry, {'char', 'string'}, {}, mfilename, 'Symmetry');
    opts.Symmetry = string(opts.Symmetry);
    if ~isscalar(opts.Symmetry) || ismissing(opts.Symmetry)
        error('FollowDaughter_Quadruped_v2:Symmetry', 'Symmetry must be scalar text.');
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
