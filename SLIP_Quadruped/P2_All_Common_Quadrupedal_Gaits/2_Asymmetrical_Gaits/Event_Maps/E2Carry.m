function [state, info] = E2Carry(state, target)
%E2CARRY Carry the BG2 fore-leg crossing through the J-ll plane.
%   [STATE, INFO] = E2Carry(STATE, TARGET) tracks the crossing on a straight
%   path to TARGET (2x1). It starts at CFG.e2.CarryStep, halves a failed
%   step, and grows it again after two successes. If a retry needs a step
%   below CFG.e2.MinCarryStep, STATE is returned unchanged.
%   INFO records the step count, halvings, the last tracking result, the
%   failed step number (if any), the net change in Zc(1:21) and elapsed
%   seconds. At a successful step the parent branch and bracket record are
%   also updated.
%
%   See also E2StartState, E2Evaluate, TrackCrossing_Quadruped_v2.

    started = tic;
    validateattributes(target, {'numeric'}, {'size', [2 1], 'real', 'finite'}, mfilename, 'target');
    Para0 = state.Para;
    delta = target - Para0(3:4);
    distance = norm(delta);
    info = struct('status', 'ok', 'message', '', 'step', NaN, 'track', [], ...
        'halvings', 0, 'steps', 0, 'jump', 0, 'seconds', NaN);
    if distance == 0
        info.seconds = toc(started);
        return;
    end

    cfg = EventMapSettings();
    carried = state;
    Para = Para0;
    traveled = 0;
    stepSize = cfg.e2.CarryStep;
    rounding = eps(max(abs([Para0(3:4); target])));
    consecutive = 0;
    while true
        remaining = distance - traveled;
        attempt = min(stepSize, remaining);
        % Include a remainder from rounding in the final step.
        finalStep = remaining - attempt <= rounding;
        if finalStep
            Para(3:4) = target;
            attempt = remaining;
        else
            Para(3:4) = Para0(3:4) + ((traveled + attempt) / distance) * delta;
        end
        [candidate, track] = TrackCrossing_Quadruped_v2(carried, Para, cfg.e2.track);
        info.track = track;
        if ~strcmp(track.status, 'ok')
            stepSize = attempt / 2;
            info.halvings = info.halvings + 1;
            consecutive = 0;
            if stepSize < cfg.e2.MinCarryStep - rounding
                info.status = 'carry-failed';
                info.step = info.steps + 1;
                info.message = sprintf('Crossing carry failed at step %d (J %.9g, ll %.9g). %s', ...
                    info.step, Para(3), Para(4), track.message);
                info.seconds = toc(started);
                return;
            end
            stepSize = max(stepSize, cfg.e2.MinCarryStep);
            continue;
        end

        carried = candidate;
        carried.parent = track.stretch;
        carried.bifurcation = track.chosen;
        info.steps = info.steps + 1;
        if finalStep, break; end
        traveled = traveled + attempt;
        consecutive = consecutive + 1;
        if consecutive == 2
            stepSize = min(2 * stepSize, cfg.e2.CarryStep);
            consecutive = 0;
        end
    end
    info.jump = norm(carried.Zc(1:21) - state.Zc(1:21));
    info.seconds = toc(started);
    state = carried;
end
