function [state, info] = TrackFixedSpeed_Quadruped_v2(state, ParaNew, opts)
%TRACKFIXEDSPEED_QUADRUPED_V2 Carry a periodic orbit at a prescribed mean speed.
%   [STATE, INFO] = TrackFixedSpeed_Quadruped_v2(STATE, PARANEW, OPTS) carries
%   STATE.Z (22x1) from STATE.Para (7x1) to PARANEW (7x1), solving the
%   periodic-orbit equations with mean speed fixed at STATE.speed. At
%   unchanged parameters the orbit is solved once at the target speed.
%   OPTS overrides CarrySteps (2), CarryTolerance (1e-9), numOPTS and
%   Verbose (false). INFO holds status ('ok' or 'carry-failed'), message,
%   residual (infinity norm), jump (norm of the change in Z(1:21)), and
%   seconds. STATE is updated only on success.
%
%   See also TrackCrossing_Quadruped_v2, ContactAdmissibility,
%   Quadrupedal_ZeroFun_v2.

    if nargin < 3 || isempty(opts), opts = struct(); end
    opts = TrackSettings(opts);
    started = tic;
    [state, info] = Carry(state, ParaNew(:), opts);
    info.seconds = toc(started);
    if opts.Verbose
        fprintf('Track speed %.6g | J=%.6g | ll=%.6g | %s | %.3f s\n', ...
            state.speed, ParaNew(3), ParaNew(4), info.status, info.seconds);
    end
end

function [state, info] = Carry(state, ParaNew, opts)
    info = struct('status', 'carry-failed', 'message', '', 'residual', NaN, 'jump', NaN);
    Para0 = state.Para(:);
    changed = ParaNew ~= Para0;
    Z0 = state.Z(:);
    z = Z0;

    steps = opts.CarrySteps;
    if ~any(changed), steps = 1; end
    try
        validateattributes(steps, {'numeric'}, {'scalar', 'integer', 'positive', 'finite'}, ...
            mfilename, 'CarrySteps');
    catch ME
        info.message = ME.message;
        return;
    end

    for k = 1:steps
        Para = ParaNew;
        if k < steps
            Para(changed) = Para0(changed) + (k / steps) * (ParaNew(changed) - Para0(changed));
        end
        info.residual = NaN;
        try
            [z, r] = fsolve(@(z) SpeedResidual(z, Para, state.speed), z, opts.numOPTS);
        catch ME
            info.message = sprintf('Fixed-speed carry failed at step %d/%d: %s', k, steps, ME.message);
            return;
        end
        info.residual = norm(r, inf);
        if any(~isfinite(r)) || ~(info.residual <= opts.CarryTolerance)
            info.message = sprintf('Fixed-speed carry failed at step %d/%d (residual %.9g, tolerance %.9g).', ...
                k, steps, info.residual, opts.CarryTolerance);
            return;
        end
    end

    state.Para = ParaNew;
    state.Z = z;
    info.status = 'ok';
    info.jump = norm(z(1:21) - Z0(1:21));
end

function r = SpeedResidual(z, Para, speed)
    r = Quadrupedal_ZeroFun_v2(z, Para, 'skipSolve');
    adm = ContactAdmissibility([z; Para]);
    r = [r(:); adm.meanSpeed - speed];
end

function opts = TrackSettings(opts)
    numOPTS = optimset('Algorithm', 'levenberg-marquardt', 'Display', 'off', ...
        'TolFun', 1e-12, 'TolX', 1e-12, 'MaxIter', 400, 'MaxFunEvals', 20000);
    defaults = struct('CarrySteps', 2, 'CarryTolerance', 1e-9, ...
        'numOPTS', numOPTS, 'Verbose', false);
    names = fieldnames(defaults);
    for i = 1:numel(names)
        name = names{i};
        if ~isfield(opts, name) || isempty(opts.(name))
            opts.(name) = defaults.(name);
        end
    end
end
