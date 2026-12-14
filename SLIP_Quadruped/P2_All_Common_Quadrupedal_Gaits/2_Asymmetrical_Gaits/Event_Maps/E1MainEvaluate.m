function [g, state, info] = E1MainEvaluate(state, Para)
%E1MAINEVALUATE Follow the tree's BG2 from its fixed-speed anchor toward BIP.
%   [G, STATE, INFO] = E1MainEvaluate(STATE, PARA) carries the anchor in
%   adaptive steps in the J-ll plane, then descends along BG2 at fixed
%   PARA. G is the minimum push margin if BG2 joins BIP, or minus the
%   fold speed if it turns back.
%   STATE retains the carried anchor after a successful evaluation.
%   On failure G is NaN and STATE is unchanged. INFO records anchor,
%   descent and carry diagnostics. INFO.residual is the last solver
%   step's residual, or NaN when PARA is already at the anchor.
%   INFO.seedRatio is the ratio used for the descent seed. INFO.message
%   gives the carry or descent failure message.
%
%   See also E1MainStartState, E1MainCarry, DescendToRest_Quadruped_v2.

    started = tic;
    validateattributes(Para, {'numeric'}, {'numel', 7}, mfilename, 'Para');
    Para = Para(:);
    anchorPara = state.Para(:);
    fixed = [1 2 5 6 7];
    if any(Para(fixed) ~= anchorPara(fixed))
        error('E1MainEvaluate:Plane', 'Only J and ll may differ from the anchor parameters.');
    end

    cfg = EventMapSettings();
    [carried, carry] = E1MainCarry(state, Para(3:4));
    residual = NaN;
    if ~isempty(carry.track), residual = carry.track.residual; end
    g = NaN;
    info = struct('status', carry.status, 'message', carry.message, 'outcome', '', 'energy', NaN, ...
        'period', NaN, 'meanSpeed', NaN, 'jump', carry.jump, 'residual', residual, ...
        'leg', NaN, 'phase', NaN, 'junctionEnergy', NaN, 'junctionG', NaN, ...
        'foldSpeed', NaN, 'foldEnergy', NaN, 'gmin', NaN, 'gminSpeed', NaN, ...
        'gminEnergy', NaN, 'columns', 0, 'seedRatio', NaN, ...
        'descentSeconds', NaN, 'seconds', NaN, 'track', carry);
    if strcmp(carry.status, 'ok')
        adm = ContactAdmissibility([carried.Z; carried.Para]);
        info.energy = adm.energy;
        info.period = carried.Z(22);
        info.meanSpeed = adm.meanSpeed;

        result = DescendToRest_Quadruped_v2(carried, cfg.main.descend);
        info.status = result.status;
        info.junctionEnergy = result.junction.energy;
        info.junctionG = result.junction.g;
        info.foldSpeed = result.fold.speed;
        info.foldEnergy = result.fold.energy;
        info.gmin = result.gmin;
        info.gminSpeed = result.gminSpeed;
        info.gminEnergy = result.gminEnergy;
        info.columns = size(result.columns, 2);
        info.seedRatio = result.seedRatio;
        info.descentSeconds = result.seconds;
        % An interpolated junction has no sampled limiting leg or phase.
        if isfinite(result.gminIndex)
            info.leg = result.leg(result.gminIndex);
            info.phase = result.phase(result.gminIndex);
        end
        switch result.status
            case 'joins'
                g = result.gmin;
            case 'folds'
                g = -result.fold.speed;
        end
        if strcmp(result.status, 'joins') || strcmp(result.status, 'folds')
            state = carried;
            info.status = 'ok';
            info.outcome = result.status;
        else
            info.message = result.message;
        end
    end
    info.seconds = toc(started);
end
