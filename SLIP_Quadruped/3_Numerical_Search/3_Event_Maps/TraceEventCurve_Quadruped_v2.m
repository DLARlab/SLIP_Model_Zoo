function curve = TraceEventCurve_Quadruped_v2(evaluate, seed, opts)
%TRACEEVENTCURVE_QUADRUPED_V2 Follow a sign change in a two-parameter plane.
%   CURVE = TraceEventCurve_Quadruped_v2(EVALUATE, SEED, OPTS) starts at
%   SEED.Para (7x1), the midpoint of SEED.lo and SEED.hi (each with Para,
%   g, state and optional info). Their g values must have opposite signs.
%   SEED.plane selects the two varying parameters (default [3 4]).
%   [g, state, info] = EVALUATE(state, Para) returns a new state and a
%   signed scalar on success (info.status is 'ok'). Each call is seeded
%   from near the requested parameters in the successful evaluation history.
%   OPTS fields are Direction (+1), Step (0.02), MinStep (0.0025),
%   MaxStep (0.05), NormalStep (0.005), MaxNormal (0.08), Tolerance (1e-3),
%   Bounds ([0.8 2.1; 0.6 1.0]), MaxPoints (200), Names ({'x1','x2'}),
%   CloseLoops (true), GrowWithBracket (false), Verbose (true), and
%   ProgressFile ('', optional CSV of accepted points). With GrowWithBracket
%   enabled, a correction within the accepted bracket width also qualifies
%   for step growth. With CloseLoops enabled, the trace ends within
%   MaxStep of its first point after traveling farther than 3*MaxStep
%   from that point.
%   Direction sets the initial tangent by rotating the positive-to-negative
%   seed normal by 90 degrees and multiplying by +1 or -1.
%   CURVE contains status ('edge', 'lost', 'closed', 'max-points'), message, plane,
%   Direction, opts, points, ends, evaluations, failedAt and failedStatus.
%   Ends are ordered by sign (lo positive, hi negative). An exact zero has
%   identical ends. Point and evaluation histories are returned as tables.
%   The evaluation history includes energy and jump when supplied on success.
%
%   See also BracketEvent_Quadruped_v2.

    if nargin < 3 || isempty(opts), opts = struct(); end
    opts = CurveSettings(opts);
    plane = [3 4];
    if isfield(seed, 'plane'), plane = seed.plane; end
    validateattributes(plane, {'numeric'}, ...
        {'size',[1 2],'real','finite','integer','>=',1,'<=',7}, mfilename, 'seed.plane');
    if plane(1) == plane(2)
        error('TraceEventCurve_Quadruped_v2:BadSeed', 'Seed plane must use two distinct parameters.');
    end
    plane = double(plane);
    validateattributes(seed.Para, {'numeric'}, ...
        {'size',[7 1],'real','finite'}, mfilename, 'seed.Para');
    fixedPara = double(seed.Para);
    lo = SeedEnd(seed.lo);
    hi = SeedEnd(seed.hi);
    if ~UsableValue(lo.g) || ~UsableValue(hi.g) || sign(double(lo.g))*sign(double(hi.g)) ~= -1
        error('TraceEventCurve_Quadruped_v2:BadSeed', 'Seed ends must have opposite nonzero signs.');
    end
    lo.g = double(lo.g);
    hi.g = double(hi.g);
    if lo.g < 0, [lo, hi] = deal(hi, lo); end
    fixed = setdiff(1:7, plane);
    if any(lo.Para(fixed) ~= fixedPara(fixed)) || any(hi.Para(fixed) ~= fixedPara(fixed))
        error('TraceEventCurve_Quadruped_v2:BadSeed', 'Seed ends must agree with seed.Para outside the plane.');
    end
    p = fixedPara(plane);
    lower = opts.Bounds(:,1);
    upper = opts.Bounds(:,2);
    if any(p < lower | p > upper)
        error('TraceEventCurve_Quadruped_v2:BadSeed', 'Seed point lies outside Bounds.');
    end
    normal = hi.Para(plane) - lo.Para(plane);
    if norm(normal) == 0
        error('TraceEventCurve_Quadruped_v2:BadSeed', 'Seed ends must have distinct plane positions.');
    end
    normal = normal / norm(normal);

    pointNames = [{'k'}, opts.Names, strcat('n_', opts.Names), ...
        {'width','sigma','g_lo','g_hi','energy','period','leg','phase','h','evaluations','seconds'}];
    points = table('Size', [0 numel(pointNames)], ...
        'VariableTypes', repmat({'double'}, size(pointNames)), 'VariableNames', pointNames);
    history = table('Size', [0 9], ...
        'VariableTypes', {'double','string','double','double','double','string','double','double','double'}, ...
        'VariableNames', [{'point','role'}, opts.Names, {'g','status','seconds','energy','jump'}]);
    % Preserve the returned options for callers using the original step control.
    savedOpts = opts;
    if ~opts.GrowWithBracket
        savedOpts = rmfield(savedOpts, 'GrowWithBracket');
    end
    curve = struct('status', 'max-points', 'message', '', 'plane', plane, ...
        'Direction', opts.Direction, 'opts', savedOpts, 'points', points, ...
        'ends', struct('lo', {}, 'hi', {}), 'evaluations', history, ...
        'failedAt', [], 'failedStatus', '');

    pastPositions = [lo.Para(plane), hi.Para(plane)];
    pastStates = {lo.state, hi.state};
    first = p;
    leftStart = false;
    AcceptPoint(p, normal, lo, hi, NaN, 0, 0, 0);
    h = opts.Step;
    while height(curve.points) < opts.MaxPoints
        k = height(curve.points) + 1;
        if k == 2
            t = opts.Direction * [-normal(2); normal(1)];
        else
            t = p - previous;
            t = t / norm(t);
        end
        n = [t(2); -t(1)];
        if dot(n, normal) < 0, n = -n; end
        pointStarted = tic;
        firstCall = height(curve.evaluations);

        while true
            [reach, axisIndex, limit] = RayBoundary(p, t, lower, upper);
            edge = h >= reach;
            h = min(h, reach);
            q = p + h*t;
            d = n;
            if edge
                q = min(max(q, lower), upper);
                q(axisIndex) = limit;
                other = 3 - axisIndex;
                d = zeros(2,1);
                d(other) = 1;
                if n(other) < 0, d(other) = -1; end
            end
            [lo, hi, failure] = Correct(q, d, edge, k);
            if isempty(failure), break; end
            curve.failedAt = failure.Para;
            curve.failedStatus = failure.info.status;
            h = h/2;
            if h < opts.MinStep
                curve.status = 'lost';
                break;
            end
        end
        if strcmp(curve.status, 'lost'), break; end

        previous = p;
        p = (lo.Para(plane) + hi.Para(plane))/2;
        normal = n;
        sigma = dot(p - q, d);
        bracketWidth = AcceptPoint(p, d, lo, hi, sigma, h, ...
            height(curve.evaluations) - firstCall, toc(pointStarted));
        if opts.CloseLoops
            fromStart = norm(p - first);
            leftStart = leftStart || fromStart > 3*opts.MaxStep;
            if leftStart && fromStart <= opts.MaxStep
                curve.status = 'closed';
                break;
            end
        end
        if edge
            curve.status = 'edge';
            break;
        end
        if abs(sigma) > 0.5*h
            h = max(h/2, opts.MinStep);
        elseif abs(sigma) < 0.1*h || (opts.GrowWithBracket && abs(sigma) <= bracketWidth)
            h = min(1.5*h, opts.MaxStep);
        end
    end

    switch curve.status
        case 'edge'
            reason = 'Reached a plane boundary';
        case 'lost'
            reason = sprintf('The corrector failed (%s) and the step fell below MinStep', curve.failedStatus);
        case 'closed'
            reason = 'Closed the loop';
        otherwise
            reason = 'Reached MaxPoints';
    end
    curve.message = sprintf('%s at the last accepted point (%s=%.9g, %s=%.9g).', ...
        reason, opts.Names{1}, p(1), opts.Names{2}, p(2));

    function width = AcceptPoint(position, direction, a, b, correction, step, calls, elapsed)
        if a.g < b.g, [a, b] = deal(b, a); end
        closest = a;
        if abs(b.g) < abs(a.g), closest = b; end
        width = norm(b.Para(plane) - a.Para(plane));
        index = height(curve.points) + 1;
        curve.points(index,:) = {index, position(1), position(2), direction(1), direction(2), ...
            width, correction, a.g, b.g, InfoValue(closest.info, 'energy'), ...
            InfoValue(closest.info, 'period'), InfoValue(closest.info, 'leg'), ...
            InfoValue(closest.info, 'phase'), step, calls, elapsed};
        curve.ends(index) = struct('lo', a, 'hi', b);
        if strlength(opts.ProgressFile) > 0
            writetable(curve.points, opts.ProgressFile);
        end
    end

    function [a, b, failed] = Correct(position, direction, atEdge, index)
        failed = [];
        role = 'predict';
        if atEdge, role = 'edge'; end
        a = EvaluateAt(position, index, role);
        b = a;
        if ~strcmp(a.info.status, 'ok'), failed = a; return; end
        if a.g == 0, return; end

        predictor = a;
        ray = sign(a.g)*direction;
        probeReach = min(opts.MaxNormal, RayBoundary(position, ray, lower, upper));
        for probeIndex = 1:ceil(probeReach/opts.NormalStep)
            distance = min(probeIndex*opts.NormalStep, probeReach);
            probe = min(max(position + distance*ray, lower), upper);
            b = EvaluateAt(probe, index, 'probe');
            if ~strcmp(b.info.status, 'ok'), failed = b; return; end
            if b.g == 0, a = b; return; end
            if sign(b.g) ~= sign(a.g), break; end
            a = b;
        end
        if sign(a.g) == sign(b.g)
            failed = predictor;
            failed.info.status = 'no-crossing';
            return;
        end

        while norm(b.Para(plane) - a.Para(plane)) > opts.Tolerance
            mid = (a.Para(plane) + b.Para(plane))/2;
            if isequal(mid, a.Para(plane)) || isequal(mid, b.Para(plane))
                failed = predictor;
                failed.info.status = 'no-crossing';
                return;
            end
            probe = EvaluateAt(mid, index, 'bisect');
            if ~strcmp(probe.info.status, 'ok'), failed = probe; return; end
            if probe.g == 0, a = probe; b = probe; return; end
            if sign(probe.g) == sign(a.g)
                a = probe;
            else
                b = probe;
            end
        end
    end

    function item = EvaluateAt(position, index, role)
        [~, nearest] = sort(vecnorm(pastPositions - position, 2, 1));
        para = fixedPara;
        para(plane) = position;
        item = CallEvaluate(para, pastStates{nearest(1)}, index, role);
        if ~strcmp(item.info.status, 'ok')
            distinct = any(pastPositions(:,nearest) ~= pastPositions(:,nearest(1)), 1);
            next = find(distinct, 1);
            if ~isempty(next)
                item = CallEvaluate(para, pastStates{nearest(next)}, index, role);
            end
        end
        if strcmp(item.info.status, 'ok')
            pastPositions(:,end+1) = position;
            pastStates{end+1} = item.state;
        end
    end

    function item = CallEvaluate(para, startState, index, role)
        started = tic;
        [g, state, info] = evaluate(startState, para);
        elapsed = toc(started);
        if isfield(info, 'seconds'), elapsed = info.seconds; end
        if ~UsableValue(g) && strcmp(info.status, 'ok'), info.status = 'invalid-g'; end
        energy = NaN;
        jump = NaN;
        if strcmp(info.status, 'ok')
            g = double(g);
            energy = InfoValue(info, 'energy');
            jump = InfoValue(info, 'jump');
        else
            g = NaN;
        end
        item = struct('Para', para, 'g', g, 'state', state, 'info', info);
        curve.evaluations(end+1,:) = {index, string(role), para(plane(1)), para(plane(2)), ...
            g, string(info.status), elapsed, energy, jump};
        if opts.Verbose
            fprintf('k=%d | %s | %s=%.9g | %s=%.9g | g=%+.6e | %s | %.3f s\n', ...
                index, role, opts.Names{1}, para(plane(1)), opts.Names{2}, para(plane(2)), ...
                g, info.status, elapsed);
        end
    end
end

function item = SeedEnd(item)
    validateattributes(item.Para, {'numeric'}, ...
        {'size',[7 1],'real','finite'}, mfilename, 'seed end Para');
    info = struct();
    if isfield(item, 'info'), info = item.info; end
    item = struct('Para', double(item.Para), 'g', item.g, 'state', item.state, 'info', info);
end

function opts = CurveSettings(user)
    opts = struct('Direction', 1, 'Step', 0.02, 'MinStep', 0.0025, 'MaxStep', 0.05, ...
        'NormalStep', 0.005, 'MaxNormal', 0.08, 'Tolerance', 1e-3, ...
        'Bounds', [0.8 2.1; 0.6 1.0], 'MaxPoints', 200, 'Names', {{'x1', 'x2'}}, ...
        'CloseLoops', true, 'GrowWithBracket', false, 'Verbose', true, 'ProgressFile', '');
    names = fieldnames(user);
    for i = 1:numel(names)
        if ~isfield(opts, names{i})
            error('TraceEventCurve_Quadruped_v2:UnknownOption', 'Unknown option ''%s''.', names{i});
        end
        opts.(names{i}) = user.(names{i});
    end
    attrs = {'scalar','real','finite','positive'};
    names = {'Step','MinStep','MaxStep','NormalStep','MaxNormal','Tolerance'};
    for i = 1:numel(names)
        value = opts.(names{i});
        validateattributes(value, {'numeric'}, attrs, mfilename, names{i});
        opts.(names{i}) = double(value);
    end
    validateattributes(opts.Direction, {'numeric'}, {'scalar','real','finite'}, mfilename, 'Direction');
    validateattributes(abs(opts.Direction), {'numeric'}, {'>=',1,'<=',1}, mfilename, 'abs(Direction)');
    validateattributes(opts.Bounds, {'numeric'}, {'size',[2 2],'real','finite'}, mfilename, 'Bounds');
    validateattributes(diff(double(opts.Bounds), 1, 2), {'numeric'}, {'positive'}, mfilename, 'Bounds widths');
    validateattributes(opts.MaxPoints, {'numeric'}, [attrs {'integer'}], mfilename, 'MaxPoints');
    validateattributes(opts.CloseLoops, {'logical'}, {'scalar'}, mfilename, 'CloseLoops');
    validateattributes(opts.GrowWithBracket, {'logical'}, {'scalar'}, mfilename, 'GrowWithBracket');
    validateattributes(opts.Names, {'cell'}, {'size',[1 2]}, mfilename, 'Names');
    for i = 1:2
        validateattributes(opts.Names{i}, {'char'}, {'row','nonempty'}, mfilename, 'coordinate name');
    end
    opts.Direction = double(opts.Direction);
    opts.Bounds = double(opts.Bounds);
end

function [reach, axisIndex, limit] = RayBoundary(position, direction, lower, upper)
    boundary = upper;
    negative = direction < 0;
    boundary(negative) = lower(negative);
    moving = direction ~= 0;
    distance = inf(2,1);
    distance(moving) = (boundary(moving) - position(moving)) ./ direction(moving);
    [reach, axisIndex] = min(distance);
    reach = max(reach, 0);
    limit = boundary(axisIndex);
end

function ok = UsableValue(g)
    ok = isnumeric(g) && isscalar(g) && isreal(g) && isfinite(g);
end

function value = InfoValue(info, name)
    value = NaN;
    if isfield(info, name), value = info.(name); end
end
