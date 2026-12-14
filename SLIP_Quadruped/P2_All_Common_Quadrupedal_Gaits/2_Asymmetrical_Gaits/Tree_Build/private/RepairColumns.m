function results = RepairColumns(results, P, branchId, cfg)
%REPAIRCOLUMNS Correct columns whose residual is above the build tolerance.
%   Take Newton steps with a central-difference Jacobian and a fixed
%   position along the branch. Keep only nearby, accepted corrections.

    columnCount = size(results, 2);
    if columnCount < 2
        return;
    end

    for j = 1:columnCount
        original = results(1:22, j);
        period = original(22);
        if ~(isfinite(period) && period > 0)
            continue;
        end
        residual = OrbitResidual(original, P);
        if isempty(residual)
            continue;
        end
        residualBefore = norm(residual, inf);
        if residualBefore <= cfg.residualTolerance
            continue;
        end

        left = max(j-1, 1);
        right = min(j+1, columnCount);
        direction = WrapEventDifferences(results(1:22, right) - results(1:22, left), period);
        directionNorm = norm(direction);
        if ~isfinite(directionNorm) || directionNorm == 0
            continue;
        end
        direction = direction/directionNorm;

        [corrected, residual] = NewtonRepair(original, residual, P, direction, cfg);
        if isempty(residual)
            continue;
        end
        residualAfter = norm(residual, inf);
        distanceMoved = norm(WrapEventDifferences(corrected - original, period));
        if residualAfter <= cfg.residualTolerance && ...
                SolutionAccepted_Quadruped_v2(residual, corrected) && distanceMoved <= cfg.repairDistanceLimit
            results(1:22, j) = corrected;
            meanSpeed = ContactAdmissibility(results(:, j)).meanSpeed;
            fprintf('%s | repaired column %d | mean speed %.6g | residual %.3g to %.3g | distance moved %.3g\n', ...
                branchId, j, meanSpeed, residualBefore, residualAfter, distanceMoved);
        end
    end
end

function [X, residual] = NewtonRepair(X, residual, P, direction, cfg)
    stepSize = cfg.repairJacobianStep;
    for iteration = 1:cfg.repairSteps
        J = zeros(numel(residual), numel(X));
        for k = 1:numel(X)
            plusState = X;
            plusState(k) = X(k) + stepSize;
            plusResidual = OrbitResidual(plusState, P);
            if isempty(plusResidual)
                residual = [];
                return;
            end
            minusState = X;
            minusState(k) = X(k) - stepSize;
            minusResidual = OrbitResidual(minusState, P);
            if isempty(minusResidual)
                residual = [];
                return;
            end
            J(:, k) = (plusResidual - minusResidual)/(2*stepSize);
        end

        % Use the tangent row to hold the position along the branch.
        d = -[J; direction.'] \ [residual; 0];
        X = X + d;
        residual = OrbitResidual(X, P);
        if isempty(residual) || norm(residual, inf) <= cfg.repairTarget
            return;
        end
    end
end

function residual = OrbitResidual(X, P)
    % An invalid integration rejects this repair attempt.
    try
        residual = Quadrupedal_ZeroFun_v2(X, P, 'skipSolve');
    catch
        residual = [];
    end
    residual = residual(:);
    if any(~isfinite(residual))
        residual = [];
    end
end

function difference = WrapEventDifferences(difference, period)
    % Take the short signed difference across the stride boundary.
    eventRows = 14:21;
    difference(eventRows) = difference(eventRows) - period*round(difference(eventRows)/period);
end
