function [state, info] = E1MainCarry(state, target)
%E1MAINCARRY Carry the main E1 anchor to a point in the J-ll plane.
%   [STATE, INFO] = E1MainCarry(STATE, TARGET) follows a straight line
%   to TARGET (2x1) at STATE.speed. It starts at main.CarryStep, halves
%   a failed step, and grows it again after two successes. If a retry
%   needs a step below main.MinCarryStep, STATE is returned unchanged.
%   INFO records successful steps, halvings, the last tracking result,
%   the failed step number (if any) and the net change in Z(1:21).
%
%   See also E1MainStartState, TrackFixedSpeed_Quadruped_v2.

    validateattributes(target, {'numeric'}, {'size', [2 1], 'real', 'finite'}, mfilename, 'target');
    cfg = EventMapSettings();
    Para0 = state.Para;
    delta = target - Para0(3:4);
    distance = norm(delta);
    info = struct('status', 'ok', 'message', '', 'step', NaN, 'track', [], ...
        'halvings', 0, 'steps', 0, 'jump', 0);
    if distance == 0, return; end

    carried = state;
    Para = Para0;
    traveled = 0;
    stepSize = cfg.main.CarryStep;
    consecutive = 0;
    while true
        remaining = distance - traveled;
        attempt = min(stepSize, remaining);
        finalStep = attempt == remaining;
        if finalStep
            Para(3:4) = target;
        else
            Para(3:4) = Para0(3:4) + ((traveled + attempt) / distance) * delta;
        end
        [candidate, track] = TrackFixedSpeed_Quadruped_v2(carried, Para, cfg.speedTrack);
        info.track = track;
        if ~strcmp(track.status, 'ok')
            stepSize = attempt / 2;
            info.halvings = info.halvings + 1;
            consecutive = 0;
            if stepSize < cfg.main.MinCarryStep
                info.status = 'carry-failed';
                info.step = info.steps + 1;
                info.message = sprintf('Anchor carry failed at step %d (J %.9g, ll %.9g). %s', ...
                    info.step, Para(3), Para(4), track.message);
                return;
            end
            continue;
        end

        carried = candidate;
        info.steps = info.steps + 1;
        if finalStep, break; end
        traveled = traveled + attempt;
        consecutive = consecutive + 1;
        if consecutive == 2
            stepSize = min(2 * stepSize, cfg.main.CarryStep);
            consecutive = 0;
        end
    end
    info.jump = norm(carried.Z(1:21) - state.Z(1:21));
    state = carried;
end
