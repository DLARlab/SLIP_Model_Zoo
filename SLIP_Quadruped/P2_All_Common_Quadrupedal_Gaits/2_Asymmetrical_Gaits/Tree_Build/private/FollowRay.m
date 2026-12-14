function [results, flags, closing, seedIndex] = FollowRay(R, measures, P, stageName, cfg, runOptions, endTarget)
%FOLLOWRAY Continue a ray to the requested end.
%   ENDTARGET defaults to "crossing" and keeps the columns before a sign change.
%   A return keeps the first column back within the zero tolerance after a
%   measure has exceeded the return level from the seed.
%   CLOSING names the measures that cross or return at the cut.
%   "push" stops for pulling and retains columns through the last pushing
%   column, with CLOSING "push". "height" retains all columns through the
%   body-height stop, with CLOSING "height". Both require no prior junction.
%   FLAGS gives the stop flag from each piece, and SEEDINDEX gives the seed
%   column of the input ray.

    if nargin < 7
        endTarget = "crossing";
    end
    endTarget = string(endTarget);
    if ~isscalar(endTarget) || ~ismember(endTarget, ["crossing", "push", "height"])
        error('FollowRay:InvalidEndTarget', ...
            'Stage %s needs a crossing, push or height end target.', stageName);
    end
    seekPush = endTarget == "push";
    seekHeight = endTarget == "height";
    if size(R, 2) < 2
        error([cfg.buildName ':ShortRay'], 'Stage %s needs a ray with at least two columns.', stageName);
    end
    seedIndex = min(size(R, 2)-1, cfg.raySeedColumn);
    [X1, X2] = SeedPair(R, seedIndex, P, cfg);
    forwardStep = R(1:13, seedIndex+1) - X1(1:13);
    if ~(dot(X2(1:13) - X1(1:13), forwardStep) > 0)
        error([cfg.buildName ':RayDirection'], ...
            'Stage %s could not seed ahead of ray column %d.', stageName, seedIndex);
    end

    results = [R(:, 1:seedIndex-1), [X1; P], [X2; P]];
    flags = strings(1, 0);
    runOptions.DirectionCount = cfg.rayDirections;
    runOptions.MaxIterationsPerDirection = cfg.rayPieceSteps;
    % The pairing signature can change while the ray is leaving its parent.
    runOptions.CoupletChangeGraceSteps = cfg.rayPieceSteps;
    while true
        [piece, pieceFlag] = NumericalContinuation1D_Quadruped_v2( ...
            results(1:22, end-1), results(1:22, end), P, cfg.radius, cfg.solver, runOptions);
        % The piece returns its two seeds on the section used for that run.
        results = [results(:, 1:end-2), piece];
        flags(end+1) = pieceFlag; %#ok<AGROW>

        [cuts, measureValues] = MeasureCrossings(results, measures, seedIndex, cfg);
        columnCount = size(results, 2);
        meanSpeed = ContactAdmissibility(results(:, end)).meanSpeed;
        measureSummary = strings(size(measures));
        for j = 1:numel(measures)
            values = measureValues.(measures(j));
            measureSummary(j) = sprintf('%s %.6g', measures(j), values(end));
        end
        fprintf('%s | %d columns | mean speed %.6g | %s\n', ...
            stageName, columnCount, meanSpeed, strjoin(measureSummary, ' | '));

        cutColumn = find(any(cuts, 1), 1);
        if ~isempty(cutColumn)
            closing = measures(cuts(:, cutColumn));
            if seekPush || seekHeight
                targetDescription = "push boundary";
                if seekHeight
                    targetDescription = "body-height stop";
                end
                junctionSpeed = ContactAdmissibility(results(:, cutColumn)).meanSpeed;
                error('FollowRay:UnexpectedCrossing', ...
                    ['Stage %s reached a %s junction at column %d (mean speed %.6g) before ' ...
                    'the %s. The piece ended at %d columns with flag %s'], ...
                    stageName, strjoin(closing, ', '), cutColumn, junctionSpeed, ...
                    targetDescription, columnCount, pieceFlag);
            end
            results = results(:, 1:cutColumn);
            return;
        end
        if seekPush && pieceFlag == cfg.pushBoundaryFlag
            % The continuation keeps the pulling column that stops the run.
            for lastPushColumn = columnCount-1:-1:1
                contact = ContactAdmissibility(results(:, lastPushColumn));
                if contact.push
                    results = results(:, 1:lastPushColumn);
                    closing = "push";
                    return;
                end
                if ~isfinite(contact.minLegForce)
                    break;
                end
            end
        end
        if seekHeight && pieceFlag == cfg.heightLimitFlag && columnCount <= cfg.rayColumnLimit
            closing = "height";
            return;
        end
        if pieceFlag ~= cfg.iterationLimitFlag || columnCount > cfg.rayColumnLimit
            if seekPush
                error('FollowRay:NoPushBoundary', ...
                    ['Stage %s ended without a usable push boundary at %d columns (limit %d) ' ...
                    'and mean speed %.6g. The continuation flag was %s'], ...
                    stageName, columnCount, cfg.rayColumnLimit, meanSpeed, pieceFlag);
            end
            if seekHeight
                error('FollowRay:NoHeightLimit', ...
                    ['Stage %s did not reach the body-height stop within %d columns. It ended at ' ...
                    '%d columns and mean speed %.6g with flag %s'], ...
                    stageName, cfg.rayColumnLimit, columnCount, meanSpeed, pieceFlag);
            end
            error('FollowRay:NoCrossing', ...
                ['Stage %s ended without a junction at %d columns (limit %d) and mean speed %.6g. ' ...
                'The continuation flag was %s'], ...
                stageName, columnCount, cfg.rayColumnLimit, meanSpeed, pieceFlag);
        end
    end
end
