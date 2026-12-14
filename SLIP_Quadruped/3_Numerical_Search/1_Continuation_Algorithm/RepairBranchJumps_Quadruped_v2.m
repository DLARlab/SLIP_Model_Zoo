function [repaired, report] = RepairBranchJumps_Quadruped_v2(results, opts)
%REPAIRBRANCHJUMPS_QUADRUPED_V2 Continue through holes in a stored branch.
%   [REPAIRED, REPORT] = RepairBranchJumps_Quadruped_v2(RESULTS) classifies
%   jumps in the 29xN branch with BranchJumps. For each interior hole, it
%   continues from the two columns before the gap, in their stored order.
%   An arrival within four new points marks a section switch and leaves
%   both sides of the jump intact, including with OnFailure set to 'trim'.
%   For a later arrival, the repair inserts new canonical apex columns
%   through the arrival. It omits the arrival column if it is closer than
%   half the median step to the target state or one of its apexes.
%   The splice keeps the original columns on both sides.
%
%   OPTS can override the following settings:
%       Radius         half the median of up to four intact pre-hole steps
%                      in continuation coordinates, to allow 2x growth
%       MaxSteps       ceil(6 * jump step / median raw step) + 20 per hole
%       ArrivalFactor  2 times the median raw step in the apex comparison
%       OnFailure      'keep' the branch (default), or 'trim' at the hole
%       numOPTS        optimset options for the continuation corrector
%   Jump detection and classification options are passed to BranchJumps.
%   Continuation uses the 'search' preset with RequireRetraction=false and
%   AllowNegativeSpeed=false. It stops when an accepted tracked point
%   reaches the target state or one of its apexes. For the first four new
%   points, their apexes are also compared with the stored target state.
%   Without an early online match, arrival is checked on the canonical
%   piece, including alternate apexes of up to five closest candidates.
%
%   REPORT has one entry per original jump in column order. Kind is the
%   BranchJumps classification ('section', 'hole', or 'unknown'). Status
%   'section' comes from BranchJumps (note 'classified') or from an early
%   continuation arrival (note 'orbit continuous; stored apex changes').
%   Other statuses are 'unknown', 'edge', 'filled', 'diverged' (iteration
%   limit), and 'stopped' (another continuation flag or an error).
%   Each entry holds the attempted piece, newPointsAtArrival (NaN when no
%   arrival was found), maxStep across the two joins and the insert,
%   maxResidual (infinity norm), and push/retract failure counts. Seconds
%   measures the work after jump classification. Trimming an earlier hole
%   can discard columns from a later repair attempt.
%
%   See also BranchJumps, NumericalContinuation1D_Quadruped_v2.

    if nargin < 2 || isempty(opts), opts = struct(); end
    [opts, jumpOptions] = RepairSettings(opts);
    [jumps, info] = BranchJumps(results, jumpOptions);
    repaired = results;
    entry = struct('column', NaN, 'kind', "", 'status', "", 'inserted', 0, ...
        'flag', "", 'speedBefore', NaN, 'speedAfter', NaN, 'piece', zeros(29, 0), ...
        'seconds', 0, 'newPointsAtArrival', NaN, 'maxStep', NaN, 'maxResidual', NaN, ...
        'pushFailures', 0, 'retractFailures', 0, 'trimmed', false, 'note', "");
    report = repmat(entry, 1, height(jumps));
    n = size(results, 2);
    for i = height(jumps):-1:1
        started = tic;
        k = jumps.column(i);
        rec = entry;
        rec.column = k;
        rec.kind = jumps.kind(i);
        rec.status = rec.kind;
        rec.speedBefore = jumps.speedBefore(i);
        rec.speedAfter = jumps.speedAfter(i);
        rec.note = jumps.note(i);
        if rec.kind == "section"
            rec.note = "classified";
        elseif rec.kind == "hole"
            if k == 1 || k == n-1
                rec.status = "edge";
                if opts.OnFailure == "trim"
                    if k == 1
                        repaired(:, 1) = [];
                    else
                        repaired(:, end) = [];
                    end
                    rec.trimmed = true;
                end
            else
                radius = opts.Radius;
                if isempty(radius)
                    radius = 0.5 * MedianContinuationStep(results, info.breaks, k);
                end
                [insert, rec] = FillHole(results, k, jumps.step(i), info.medianStep, radius, opts, rec);
                if rec.status == "filled"
                    repaired = [repaired(:, 1:k), insert, repaired(:, k+1:end)];
                elseif rec.status ~= "section" && opts.OnFailure == "trim"
                    repaired = repaired(:, 1:k);
                    rec.trimmed = true;
                end
            end
        end
        rec.seconds = toc(started);
        report(i) = rec;
        fprintf(['Column %d | %s | %s | %g new points at arrival | %d inserted | ' ...
            'max fill step %.3f x median | %.2f s\n'], k, rec.kind, rec.status, ...
            rec.newPointsAtArrival, rec.inserted, rec.maxStep / info.medianStep, rec.seconds);
    end
end

function [insert, rec] = FillHole(results, k, jumpStep, medianStep, radius, opts, rec)
    insert = zeros(29, 0);
    maxSteps = opts.MaxSteps;
    if isempty(maxSteps)
        maxSteps = ceil(6 * jumpStep / medianStep) + 20;
    end
    if ~isfinite(medianStep) || ~isfinite(radius) || radius <= 0 || ~isfinite(maxSteps)
        rec.status = "stopped";
        rec.flag = "RepairBranchJumps:InvalidSpacing";
        rec.note = "The branch spacing did not supply a usable radius, arrival tolerance, or iteration limit.";
        return;
    end
    Para = results(23:29, k);
    tolerance = opts.ArrivalFactor * medianStep;
    earlyArrivalLimit = 4;
    onlineArrival = NaN;
    arrival = [];
    try
        target = results(:, k+1);
        targetState = target(1:13);
        targetState(3) = 0;
        targetApex = ApexStructure(target(1:22), target(23:29));
        targetStates = [targetState, targetApex.state];
        callbacks = struct('onAcceptedPoint', @AcceptedPoint, 'onControl', @ControlState);
        [rec.piece, rec.flag, pieceInfo] = ContinueQuietly(results(1:22, k-1), ...
            results(1:22, k), Para, radius, opts.numOPTS, maxSteps, callbacks);
        % An early online match already identifies a section switch.
        if isnan(onlineArrival) || onlineArrival > earlyArrivalLimit
            arrival = FindArrival(rec.piece, targetStates, tolerance);
        end
    catch ME
        rec.flag = string(ME.identifier);
        rec.note = string(ME.message);
    end
    rec.newPointsAtArrival = onlineArrival;
    if ~isempty(arrival)
        rec.newPointsAtArrival = arrival - 2;
    end
    if rec.newPointsAtArrival <= earlyArrivalLimit
        rec.status = "section";
        rec.note = "orbit continuous; stored apex changes";
        return;
    end
    if isempty(arrival)
        rec.status = "stopped";
        if rec.flag == "Maximum iteration count reached."
            rec.status = "diverged";
        end
        return;
    end

    kept = 3:arrival-1;
    if DistanceToTarget(rec.piece(1:13, arrival), targetStates) >= 0.5 * medianStep
        kept = 3:arrival;
    end
    sectionInfo = pieceInfo.section_info(kept);
    if ~isempty(kept)
        failed = find(~ismember(string({sectionInfo.status}), ["canonical", "shifted"]), 1);
        if ~isempty(failed)
            rec.status = "stopped";
            rec.flag = "RepairBranchJumps:CanonicalizationFailed";
            rec.note = sprintf('Piece column %d could not be saved at its canonical apex (%s).', ...
                kept(failed), sectionInfo(failed).status);
            return;
        end
        % The continuation measures both on the canonical output columns.
        rec.maxResidual = max([sectionInfo.residual_after], [], 'includenan');
        rec.pushFailures = nnz(~pieceInfo.admissibility.push(kept));
        rec.retractFailures = nnz(~pieceInfo.admissibility.retract(kept));
    end
    insert = rec.piece(:, kept);
    if ~isempty(kept)
        insert(23:29, :) = repmat(Para, 1, numel(kept));
    end
    rec.status = "filled";
    rec.inserted = numel(kept);
    window = double([results([1:13 22], k), insert([1:13 22], :), results([1:13 22], k+1)]);
    rec.maxStep = max(vecnorm(diff(window, 1, 2), 2, 1));

    function AcceptedPoint(state)
        % The callback receives the wrapped point on the tracked section.
        newPoints = state.pointIndex - 2;
        reachedTarget = DistanceToTarget(state.X(1:13), targetStates) <= tolerance;
        if newPoints <= earlyArrivalLimit
            apex = TryApexStructure(state.X, state.Para);
            if ~isempty(apex)
                apexDistance = DistanceToTarget([apex.state], targetState);
                reachedTarget = reachedTarget || any(apexDistance <= tolerance);
            end
        end
        if reachedTarget
            onlineArrival = newPoints;
        end
    end

    function control = ControlState()
        control = struct('stopRequested', ~isnan(onlineArrival));
    end
end

function column = FindArrival(piece, targetStates, tolerance)
    column = [];
    if size(piece, 2) <= 2, return; end

    targetState = targetStates(:, 1);
    distance = DistanceToTarget(piece(1:13, 3:end), targetStates);
    first = find(distance <= tolerance, 1);
    lastToCheck = numel(distance);
    if ~isempty(first)
        lastToCheck = first-1;
        column = first+2;
    end

    % Only a candidate earlier than a known arrival can replace it.
    [~, nearest] = sort(distance(1:lastToCheck));
    nearest = sort(nearest(1:min(5, numel(nearest)))) + 2;
    for j = nearest
        apex = TryApexStructure(piece(1:22, j), piece(23:29, j));
        if isempty(apex), continue; end
        if any(vecnorm([apex.state] - targetState, 2, 1) <= tolerance)
            column = j;
            return;
        end
    end
end

function apex = TryApexStructure(Z, Para)
    try
        apex = ApexStructure(Z, Para);
    catch
        % A failed orbit integration gives no alternate apex comparison.
        apex = [];
    end
end

function distance = DistanceToTarget(states, targetStates)
    states(3, :) = 0;
    distance = vecnorm(states - targetStates(:, 1), 2, 1);
    for i = 2:size(targetStates, 2)
        distance = min(distance, vecnorm(states - targetStates(:, i), 2, 1));
    end
end

function radius = MedianContinuationStep(results, breaks, k)
    % Match the continuation's local scale vector and timing lift. Use the
    % following column's period to lift the events and the pair mean to scale.
    Z = double(results(1:22, :));
    T = Z(22, :);
    left = T(1:end-1);
    right = T(2:end);
    valid = all(isfinite(Z), 1) & T > 0;
    usable = ~breaks & valid(1:end-1) & valid(2:end);

    % Measure the approach on the seed side, where the first step is taken.
    first = max(1, k-4);
    priorBreak = find(breaks(first:k-1), 1, 'last');
    if ~isempty(priorBreak)
        first = first+priorBreak;
    end
    pairs = first:k-1;
    pairs = pairs(usable(pairs));
    if isempty(pairs), pairs = find(usable); end
    if isempty(pairs)
        radius = NaN;
        return;
    end
    period = right(pairs);
    meanPeriod = (left(pairs) + period) / 2;
    delta = Z(:, pairs+1) - Z(:, pairs);
    delta(14:21, :) = mod(delta(14:21, :) + period/2, period) - period/2;
    stateScale = [10; 1; 1; 0.5; 0.5; 0.3 * ones(8, 1)];
    delta(1:13, :) = delta(1:13, :) ./ stateScale;
    delta(14:21, :) = delta(14:21, :) ./ max(0.05, 0.25 * meanPeriod);
    delta(22, :) = delta(22, :) ./ max(0.1, 0.50 * meanPeriod);
    radius = median(vecnorm(delta, 2, 1), 'omitnan');
end

function [piece, flag, info] = ContinueQuietly(X1, X2, Para, radius, numOPTS, maxSteps, callbacks) %#ok<INUSD>
    folder = tempname;
    [created, message] = mkdir(folder);
    if ~created
        error('RepairBranchJumps:LogFolder', 'Could not create a temporary log folder. %s', message);
    end
    cleanup = onCleanup(@() rmdir(folder, 's'));
    runOptions = struct('PreserveSeedOrder', true, 'DirectionCount', 1, ...
        'MaxIterationsPerDirection', maxSteps, 'AdmissibilityPreset', 'search', ...
        'RequireRetraction', false, 'AllowNegativeSpeed', false, ...
        'Callbacks', callbacks, ...
        'CanonicalizeOnSave', true, 'LogFolder', folder, 'SaveTempSol', false, ...
        'ResetFigureOnStart', false, 'ClearCommandWindow', false, ...
        'DisplayCommandStatus', false, 'IlluSols', false, 'DirectionPauseSeconds', 0, ...
        'FailurePauseSeconds', 0, 'RadiusReductionPauseSeconds', 0); %#ok<NASGU>
    % Even a run with command status off prints a completion message.
    [~, piece, flag, info] = evalc( ...
        'NumericalContinuation1D_Quadruped_v2(X1, X2, Para, radius, numOPTS, runOptions)');
end

function [opts, jumpOptions] = RepairSettings(opts)
    validateattributes(opts, {'struct'}, {'scalar'}, mfilename, 'opts');
    numOPTS = optimset('Algorithm', 'levenberg-marquardt', 'Display', 'off', ...
        'TolFun', 1e-12, 'TolX', 1e-12, 'MaxIter', 400, 'MaxFunEvals', 20000);
    defaults = struct('Radius', [], 'MaxSteps', [], 'ArrivalFactor', 2, ...
        'OnFailure', "keep", 'numOPTS', numOPTS);
    names = fieldnames(defaults);
    jumpOptions = opts;
    repairNames = intersect(fieldnames(opts), names);
    if ~isempty(repairNames)
        jumpOptions = rmfield(jumpOptions, repairNames);
    end
    for i = 1:numel(names)
        name = names{i};
        if ~isfield(opts, name) || isempty(opts.(name))
            opts.(name) = defaults.(name);
        end
    end
    scalarNumber = {'real', 'finite', 'scalar'};
    if ~isempty(opts.Radius)
        validateattributes(opts.Radius, {'numeric'}, [scalarNumber, {'positive'}], mfilename, 'opts.Radius');
        opts.Radius = double(opts.Radius);
    end
    if ~isempty(opts.MaxSteps)
        validateattributes(opts.MaxSteps, {'numeric'}, [scalarNumber, {'positive', 'integer'}], ...
            mfilename, 'opts.MaxSteps');
        opts.MaxSteps = double(opts.MaxSteps);
    end
    validateattributes(opts.ArrivalFactor, {'numeric'}, [scalarNumber, {'nonnegative'}], ...
        mfilename, 'opts.ArrivalFactor');
    opts.ArrivalFactor = double(opts.ArrivalFactor);
    if ~isstruct(opts.numOPTS) || ~isscalar(opts.numOPTS)
        error('RepairBranchJumps:InvalidSolverOptions', ...
            'opts.numOPTS must be an optimset structure for the continuation callbacks.');
    end
    validateattributes(opts.OnFailure, {'char', 'string'}, {}, mfilename, 'opts.OnFailure');
    opts.OnFailure = string(opts.OnFailure);
    if ~isscalar(opts.OnFailure) || ~ismember(opts.OnFailure, ["keep", "trim"])
        error('RepairBranchJumps:InvalidOnFailure', 'opts.OnFailure must be ''keep'' or ''trim''.');
    end
end
