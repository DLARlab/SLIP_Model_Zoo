function [q_return, info] = PoincareMap_Quadruped_v2(X, E, Para, mapOPTS)
%POINCAREMAP_QUADRUPED_V2 One full stride from the local apex section back to it.
%   [Q_RETURN, INFO] = PoincareMap_Quadruped_v2(X, E, Para) starts at the
%   13-state X on the apex section (X(3) = dy = 0), solves the nine timing
%   equations r(1:9) of Quadrupedal_ZeroFun_v2(X,E,Para,'skipSolve') for the
%   event times (E = initial guess, E(9) = return time), integrates the
%   stride and returns the section coordinates of the return state
%       Q_RETURN = X_return([1 2 4:13])            (12x1).
%   Q_RETURN is [] when the map is rejected (INFO.reasons says why).
%
%   PoincareMap_Quadruped_v2(X, E, Para, MAPOPTS) sets:
%       TimingJacobian        9x9 dr(1:9)/dE at a nearby orbit; enables a
%                             chord Newton timing solve (1 stride per step)
%       ReturnTimingJacobian  false; true also returns INFO.timing_jacobian
%                             at the solved event times
%       TimingTolerance       1e-13  Newton target for |r(1:9)|
%       TimingAcceptTolerance 1e-10  map accepted if |r(1:9)| is below this
%                             (round-off floor of some orbits ~3e-12)
%       MaxTimingIterations   12
%       TransversalityTol     1e-2   (start and return: ddy <= -tol)
%   INFO fields: accepted, reasons, E (9x1, wrapped), timing_residual,
%   timing_iterations, X_return (13x1), closure (X_return - X), ddy_start,
%   ddy_return, event_times (1x8, mod T), timing_jacobian.
%
%   See BUILD_PLAN_Poincare_Floquet_v2.md, section 4.6.

    if nargin < 4 || isempty(mapOPTS), mapOPTS = struct(); end
    opts = MapSettings(mapOPTS);
    X = X(:); E = E(:); Para = Para(:);
    q_return = [];
    info = struct('accepted', false, 'reasons', {{}}, 'E', E, ...
        'timing_residual', NaN, 'timing_iterations', 0, 'X_return', NaN(13,1), ...
        'closure', NaN(13,1), 'ddy_start', NaN, 'ddy_return', NaN, ...
        'event_times', NaN(1,8), 'timing_jacobian', []);

    if abs(X(3)) > 1e-8
        info.reasons{end+1} = sprintf('Start is not on dy = 0 (|dy| = %.1e).', abs(X(3)));
        return;
    end

    %% Event times
    try
        [E, r, iterations] = SolveTiming(X, E, Para, opts);
    catch ME
        info.reasons{end+1} = ['Timing solve failed: ' ME.message];
        return;
    end
    E = EventTimingRegulation(E);
    info.E = E; info.timing_residual = norm(r, inf); info.timing_iterations = iterations;
    if ~(info.timing_residual <= opts.TimingAcceptTolerance)
        info.reasons{end+1} = sprintf('Timing equations not solved: |r(1:9)| = %.1e.', info.timing_residual);
        return;
    end

    %% Stride
    [~, T, ~, P, GRFs, Y_EVENT] = Quadrupedal_ZeroFun_v2(X.', E.', Para.', 'skipSolve');
    ddy = sum(GRFs(:,9:12), 2) - 1;
    info.ddy_start = ddy(1); info.ddy_return = ddy(end);
    info.X_return = Y_EVENT(9,2:14).';
    info.closure = info.X_return - X;
    info.event_times = mod(P(1:8), P(9));
    if abs(T(end) - P(9)) > 1e-10*max(1, P(9))
        info.reasons{end+1} = 'Trajectory does not end at the return time.';
    end
    if ~(info.ddy_start <= -opts.TransversalityTol)
        info.reasons{end+1} = sprintf('Start apex not transverse: ddy = %.2e.', info.ddy_start);
    end
    if ~(info.ddy_return <= -opts.TransversalityTol)
        info.reasons{end+1} = sprintf('Return apex not transverse: ddy = %.2e.', info.ddy_return);
    end
    if opts.ReturnTimingJacobian
        info.timing_jacobian = TimingJacobianFD(X, E, Para, r);
    end
    info.accepted = isempty(info.reasons);
    if info.accepted
        q_return = info.X_return([1 2 4:13]);
    end
end

%% Configuration Helpers
function opts = MapSettings(user)
    opts = struct('TimingJacobian', [], 'ReturnTimingJacobian', false, ...
        'TimingTolerance', 1e-13, 'TimingAcceptTolerance', 1e-10, 'MaxTimingIterations', 12, ...
        'TransversalityTol', 1e-2);
    names = fieldnames(user);
    for i = 1:numel(names)
        if ~isfield(opts, names{i})
            error('PoincareMap_Quadruped_v2:UnknownOption', 'Unknown option ''%s''.', names{i});
        end
        opts.(names{i}) = user.(names{i});
    end
end

%% Timing Solve Helpers
function [E, r, iterations] = SolveTiming(X, E, Para, opts)
    r = TimingResidual(X, E, Para); iterations = 0;
    J = opts.TimingJacobian;
    fresh = isempty(J);
    if fresh, J = TimingJacobianFD(X, E, Para, r); end
    for k = 1:opts.MaxTimingIterations
        if norm(r, inf) <= opts.TimingTolerance, return; end
        En = E - J \ r; rn = TimingResidual(X, En, Para);
        if ~(norm(rn, inf) < norm(r, inf))
            if fresh, return; end
            J = TimingJacobianFD(X, E, Para, r); fresh = true;   % chord failed: refresh once
            continue;
        end
        E = En; r = rn; iterations = iterations + 1;
    end
end

function r = TimingResidual(X, E, Para)
    r = Quadrupedal_ZeroFun_v2(X(:).', E(:).', Para(:).', 'skipSolve');
    r = r(1:9); r = r(:);
end

function J = TimingJacobianFD(X, E, Para, r)
    J = zeros(9, 9);
    for i = 1:9
        h = 1e-7*max(1, abs(E(i)));
        Ep = E; Ep(i) = Ep(i) + h;
        J(:,i) = (TimingResidual(X, Ep, Para) - r)/h;
    end
end
