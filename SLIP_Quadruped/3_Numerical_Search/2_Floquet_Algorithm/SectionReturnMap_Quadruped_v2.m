function [q_return, info] = SectionReturnMap_Quadruped_v2(X, E, Para, sec, mapOPTS)
%SECTIONRETURNMAP_QUADRUPED_V2 One full stride from the selected section.
%   [Q_RETURN, INFO] = SectionReturnMap_Quadruped_v2(X, E, Para, SEC)
%   starts at a section defined by PoincareSection. Apex sections call
%   PoincareMap_Quadruped_v2. Event sections require E(SEC.EventIndex) = 0
%   and the section leg's foot on the ground at X. The eight other
%   timings solve the seven remaining event equations and the foot-height
%   equation at the stride end. Q_RETURN is the 12-state pre-reset return
%   with the section leg's angle removed, or [] when rejected.
%
%   MAPOPTS has the same fields as in PoincareMap_Quadruped_v2. For event
%   sections TimingJacobian is 8x8, with timing columns in E order and
%   rows in v2 residual order followed by the return foot-height row.
%   TransversalityTol defaults to SEC.TransversalityTol.
%   INFO fields for events: accepted, reasons, E (9x1, wrapped),
%   timing_residual, timing_iterations, X_return (13x1), closure
%   (X_return - X), rate_start, rate_return, event_times (1x8, mod T),
%   timing_jacobian.

    if nargin < 5 || isempty(mapOPTS), mapOPTS = struct(); end
    sec = PoincareSection(sec);
    if strcmp(sec.Type, 'apex')
        [q_return, info] = PoincareMap_Quadruped_v2(X, E, Para, mapOPTS);
        return;
    end

    opts = MapSettings(mapOPTS, sec);
    X = X(:); E = E(:); Para = Para(:);
    q_return = [];
    info = struct('accepted', false, 'reasons', {{}}, 'E', E, ...
        'timing_residual', NaN, 'timing_iterations', 0, 'X_return', NaN(13,1), ...
        'closure', NaN(13,1), 'rate_start', NaN, 'rate_return', NaN, ...
        'event_times', NaN(1,8), 'timing_jacobian', []);

    if E(sec.EventIndex) ~= 0
        info.reasons{end+1} = 'The section event time at the start must be exactly 0.';
        return;
    end
    [height, info.rate_start] = FootHeight(X, Para, sec);
    if ~(abs(height) <= 1e-10)
        info.reasons{end+1} = sprintf('Start foot height is %.1e (expected 0).', height);
        return;
    end
    if ~IsTransverse(info.rate_start, opts.TransversalityTol)
        info.reasons{end+1} = sprintf('Start event is not transverse: rate = %.2e.', info.rate_start);
        return;
    end

    % The v2 foot residuals group touchdowns before liftoffs within a side.
    footRow = [1 3 2 4 5 7 6 8];
    rows = setdiff(1:8, footRow(sec.EventIndex));
    free = setdiff(1:9, sec.EventIndex);

    %% Event times
    try
        [E, r, iterations] = SolveTiming(X, E, Para, sec, rows, free, opts);
    catch ME
        info.reasons{end+1} = ['Timing solve failed: ' ME.message];
        return;
    end
    E = EventTimingRegulation(E);
    info.E = E; info.timing_residual = norm(r, inf); info.timing_iterations = iterations;
    if ~(info.timing_residual <= opts.TimingAcceptTolerance)
        info.reasons{end+1} = sprintf('Timing equations not solved: |r| = %.1e.', info.timing_residual);
        return;
    end

    %% Stride
    try
        [r, T, P, info.X_return] = TimingResidual(X, E, Para, sec, rows);
        if opts.ReturnTimingJacobian
            info.timing_jacobian = TimingJacobianFD(X, E, Para, sec, rows, free, r);
        end
    catch ME
        info.reasons{end+1} = ['Return evaluation failed: ' ME.message];
        return;
    end
    info.timing_residual = norm(r, inf);
    info.closure = info.X_return - X;
    info.event_times = mod(P(1:8), P(9));
    [~, info.rate_return] = FootHeight(info.X_return, Para, sec);
    if ~(info.timing_residual <= opts.TimingAcceptTolerance)
        info.reasons{end+1} = sprintf('Wrapped timing equations not solved: |r| = %.1e.', info.timing_residual);
    end
    if abs(T(end) - P(9)) > 1e-10*max(1, P(9))
        info.reasons{end+1} = 'Trajectory does not end at the return time.';
    end
    if ~IsTransverse(info.rate_return, opts.TransversalityTol)
        info.reasons{end+1} = sprintf('Return event is not transverse: rate = %.2e.', info.rate_return);
    end
    info.accepted = isempty(info.reasons);
    if info.accepted
        q_return = info.X_return(setdiff(1:13, sec.EliminatedState));
    end
end

%% Configuration
function opts = MapSettings(user, sec)
    opts = struct('TimingJacobian', [], 'ReturnTimingJacobian', false, ...
        'TimingTolerance', 1e-13, 'TimingAcceptTolerance', 1e-10, 'MaxTimingIterations', 12, ...
        'TransversalityTol', sec.TransversalityTol);
    names = fieldnames(user);
    for i = 1:numel(names)
        if ~isfield(opts, names{i})
            error('SectionReturnMap_Quadruped_v2:UnknownOption', 'Unknown option ''%s''.', names{i});
        end
        opts.(names{i}) = user.(names{i});
    end
end

%% Timing solve
function [E, r, iterations] = SolveTiming(X, E, Para, sec, rows, free, opts)
    r = TimingResidual(X, E, Para, sec, rows);
    iterations = 0;
    if norm(r, inf) <= opts.TimingTolerance, return; end
    J = opts.TimingJacobian;
    fresh = isempty(J);
    if fresh, J = TimingJacobianFD(X, E, Para, sec, rows, free, r); end
    for k = 1:opts.MaxTimingIterations
        if norm(r, inf) <= opts.TimingTolerance, return; end
        En = E; En(free) = E(free) - J \ r;
        rn = TimingResidual(X, En, Para, sec, rows);
        if ~(norm(rn, inf) < norm(r, inf))
            if fresh, return; end
            J = TimingJacobianFD(X, E, Para, sec, rows, free, r);
            fresh = true;
            continue;
        end
        E = En; r = rn; iterations = iterations + 1;
    end
end

function [r, T, P, X_return] = TimingResidual(X, E, Para, sec, rows)
    if ~(isfinite(E(9)) && E(9) > 0) || any(~isfinite(E(1:8)))
        error('SectionReturnMap_Quadruped_v2:InvalidTiming', ...
            'Event times must be finite and the period must be positive.');
    end
    [res, T, ~, P, ~, Y_EVENT] = Quadrupedal_ZeroFun_v2(X.', E.', Para.', 'skipSolve');
    X_return = Y_EVENT(9,2:14).';
    r = [res(rows); FootHeight(X_return, Para, sec)];
end

function J = TimingJacobianFD(X, E, Para, sec, rows, free, r)
    J = zeros(8);
    for i = 1:numel(free)
        j = free(i);
        h = 1e-7*max(1, abs(E(j)));
        Ep = E; Ep(j) = Ep(j) + h;
        J(:,i) = (TimingResidual(X, Ep, Para, sec, rows) - r)/h;
    end
end

%% Section geometry
function [height, rate] = FootHeight(X, Para, sec)
    offset = -Para(6);
    if mod(sec.LegIndex,2) == 0, offset = offset + 1; end
    alpha = sec.EliminatedState;
    hip = X(2) + offset*sin(X(4));
    th = X(4) + X(alpha);
    height = hip - Para(4)*cos(th);
    if nargout < 2, return; end
    dHip = X(3) + offset*cos(X(4))*X(5);
    dth = X(5) + X(alpha+1);
    if strcmp(sec.Type, 'touchdown')
        rate = dHip + Para(4)*sin(th)*dth;
    else
        rate = (dHip*cos(th) + hip*sin(th)*dth)/cos(th)^2;
    end
end

function ok = IsTransverse(rate, tol)
    ok = isfinite(rate) && abs(rate) >= tol;
end
