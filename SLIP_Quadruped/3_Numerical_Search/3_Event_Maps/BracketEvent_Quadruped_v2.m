function result = BracketEvent_Quadruped_v2(evaluate, state0, path, sEnd, opts)
%BRACKETEVENT_QUADRUPED_V2 Locate the first sign change along a parameter path.
%   RESULT = BracketEvent_Quadruped_v2(EVALUATE, STATE0, PATH, SEND, OPTS)
%   starts from STATE0 at s = 0 and tracks to SEND > 0. PATH(s) returns
%   the seven parameters, and [g, state, info] = EVALUATE(state, Para)
%   returns a signed test value and a new state when info.status is 'ok'.
%   OPTS fields are Step (0.02), MinStep (0.0025), Tolerance (1e-3),
%   Verbose (true), and ProgressFile (''; optional CSV written after each
%   evaluation).
%   RESULT contains status, sEvent and ParaEvent at the bracket midpoint,
%   lo and hi (s, g, state, info), and table with one row per evaluation.
%   A zero at s = 0 gives identical endpoints. Without a bracket, hi is
%   empty, lo holds the last successful point if available, and the event
%   coordinates are NaN. failedAt is the s of the last failed evaluation
%   for 'march-failed' and NaN otherwise.
%
%   See also TrackCrossing_Quadruped_v2.

    if nargin < 5 || isempty(opts), opts = struct(); end
    opts = BracketSettings(opts);
    validateattributes(sEnd, {'numeric'}, {'scalar','real','finite','positive'}, mfilename, 'sEnd');

    emptyPoint = struct('s', {}, 'g', {}, 'state', {}, 'info', {});
    history = table('Size', [0 10], 'VariableTypes', ...
        {'double','double','double','double','string','double','double','double','double','double'}, ...
        'VariableNames', {'s','J','ll','g','status','energy','period','leg','phase','seconds'});
    result = struct('status', '', 'sEvent', NaN, 'ParaEvent', NaN(7,1), ...
        'lo', emptyPoint, 'hi', emptyPoint, 'failedAt', NaN, 'table', history);

    lo = EvaluatePoint(0, state0);
    if ~strcmp(lo.info.status, 'ok')
        result.status = 'start-failed';
        return;
    end

    hi = emptyPoint;
    if lo.g == 0, hi = lo; end
    h = opts.Step;
    while isempty(hi) && lo.s < sEnd
        s = min(lo.s + h, sEnd);
        point = EvaluatePoint(s, lo.state);
        if ~strcmp(point.info.status, 'ok')
            h = min(h, sEnd - lo.s)/2;
            if h < opts.MinStep
                result.status = 'march-failed';
                result.lo = lo;
                result.failedAt = point.s;
                return;
            end
            continue;
        end
        if sign(point.g) ~= sign(lo.g)
            hi = point;
        else
            lo = point;
            h = opts.Step;
        end
    end
    if isempty(hi)
        result.status = 'no-sign-change';
        result.lo = lo;
        return;
    end
    result.status = 'event';
    while hi.s - lo.s > opts.Tolerance
        s = (lo.s + hi.s)/2;
        point = EvaluatePoint(s, lo.state);
        if ~strcmp(point.info.status, 'ok')
            point = EvaluatePoint(s, hi.state);
            if ~strcmp(point.info.status, 'ok')
                result.status = 'bisection-failed';
                break;
            end
        end
        if sign(point.g) == sign(lo.g)
            lo = point;
        else
            hi = point;
        end
    end
    result.lo = lo;
    result.hi = hi;
    result.sEvent = (lo.s + hi.s)/2;
    result.ParaEvent = path(result.sEvent);

    function point = EvaluatePoint(s, seed)
        Para = path(s);
        [g, state, info] = evaluate(seed, Para);
        if ~isscalar(g) || ~isreal(g) || ~isfinite(g)
            if strcmp(info.status, 'ok'), info.status = 'invalid-g'; end
            g = NaN;
        end
        point = struct('s', s, 'g', g, 'state', state, 'info', info);
        elapsed = InfoValue(info, 'seconds');
        result.table(end+1, :) = {s, Para(3), Para(4), g, string(info.status), ...
            InfoValue(info, 'energy'), InfoValue(info, 'period'), InfoValue(info, 'leg'), ...
            InfoValue(info, 'phase'), elapsed};
        if opts.Verbose
            fprintf('s=%.9g | J=%.9g | ll=%.9g | g=%+.6e | %s | %.3f s\n', ...
                s, Para(3), Para(4), g, info.status, elapsed);
        end
        if strlength(opts.ProgressFile) > 0
            writetable(result.table, opts.ProgressFile);
        end
    end
end

function opts = BracketSettings(user)
    opts = struct('Step', 0.02, 'MinStep', 0.0025, 'Tolerance', 1e-3, ...
        'Verbose', true, 'ProgressFile', '');
    names = fieldnames(user);
    for i = 1:numel(names)
        if ~isfield(opts, names{i})
            error('BracketEvent_Quadruped_v2:UnknownOption', 'Unknown option ''%s''.', names{i});
        end
        opts.(names{i}) = user.(names{i});
    end
    attrs = {'scalar','real','finite','positive'};
    validateattributes(opts.Step, {'numeric'}, attrs, mfilename, 'Step');
    validateattributes(opts.MinStep, {'numeric'}, attrs, mfilename, 'MinStep');
    validateattributes(opts.Tolerance, {'numeric'}, attrs, mfilename, 'Tolerance');
end

function value = InfoValue(info, name)
    value = NaN;
    if isfield(info, name), value = info.(name); end
end
