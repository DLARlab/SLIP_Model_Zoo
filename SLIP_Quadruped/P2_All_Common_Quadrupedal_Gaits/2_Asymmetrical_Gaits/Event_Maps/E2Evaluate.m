function [g, state, info] = E2Evaluate(state, Para)
%E2EVALUATE Classify the daughter leaving the BG2 fore-leg +1 crossing.
%   [G, STATE, INFO] = E2Evaluate(STATE, PARA) carries the crossing to J
%   and ll in PARA and follows its fore-split daughter. G is +1 if the
%   daughter reaches high speed (FG3), or -1 if its fore split returns
%   to zero (FG2 below the return speed, or other at or above it).
%   A successful evaluation returns the carried STATE. On failure G is
%   NaN and STATE is unchanged. INFO records the crossing, carry and
%   daughter diagnostics.
%
%   See also E2StartState, E2Carry, FollowDaughter_Quadruped_v2, ForeSplit.

    started = tic;
    validateattributes(Para, {'numeric'}, {'numel', 7, 'real', 'finite'}, mfilename, 'Para');
    Para = Para(:);
    anchorPara = state.Para(:);
    fixed = [1 2 5 6 7];
    if any(Para(fixed) ~= anchorPara(fixed))
        error('E2Evaluate:Plane', 'Only J and ll may differ from the crossing parameters.');
    end

    cfg = EventMapSettings();
    [carried, carry] = E2Carry(state, Para(3:4));
    g = NaN;
    info = struct('status', carry.status, 'message', carry.message, 'outcome', '', ...
        'crossingSpeed', NaN, 'energy', NaN, 'period', NaN, 'multiplier', [NaN NaN], ...
        'jump', carry.jump, 'residual', NaN, 'endSpeed', NaN, 'endMeasure', NaN, ...
        'minSpeed', NaN, 'maxSpeed', NaN, 'maxMeasure', NaN, 'columns', 0, 'flag', '', ...
        'carrySteps', carry.steps, 'halvings', carry.halvings, 'carrySeconds', carry.seconds, ...
        'followSeconds', NaN, 'seconds', NaN, 'leg', NaN, 'phase', NaN, 'follow', []);
    if strcmp(carry.status, 'ok')
        adm = ContactAdmissibility([carried.Zc; carried.Para]);
        info.crossingSpeed = adm.meanSpeed;
        info.energy = carried.energy;
        info.period = carried.Zc(22);
        info.multiplier = carried.multiplier;

        opts = cfg.e2.follow;
        opts.Measure = @ForeSplit;
        result = FollowDaughter_Quadruped_v2(carried.Zc, carried.Para, ...
            carried.bifurcation, carried.parent, opts);
        info.status = result.status;
        info.message = result.message;
        info.endSpeed = result.meanSpeed;
        info.endMeasure = result.measure;
        info.minSpeed = result.minSpeed;
        info.maxSpeed = result.maxSpeed;
        info.maxMeasure = result.maxMeasure;
        info.columns = size(result.columns, 2);
        info.flag = result.flag;
        info.followSeconds = result.seconds;
        info.follow = rmfield(result, 'columns');
        switch result.status
            case 'fast'
                g = 1;
                info.outcome = 'FG3';
            case 'returned'
                g = -1;
                if result.meanSpeed < cfg.e2.ReturnSpeed
                    info.outcome = 'FG2';
                else
                    info.outcome = 'other';
                end
        end
        if isfinite(g)
            state = carried;
            info.status = 'ok';
        end
    end
    info.seconds = toc(started);
end
