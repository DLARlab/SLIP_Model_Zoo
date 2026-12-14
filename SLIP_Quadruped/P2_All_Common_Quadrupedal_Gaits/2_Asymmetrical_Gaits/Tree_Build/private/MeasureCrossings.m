function [cuts, measures] = MeasureCrossings(results, measureNames, seedIndex, cfg)
%MEASURECROSSINGS Mark the last kept columns for crossings and returns.

    measures = MidStanceMeasures(results);
    cuts = false(numel(measureNames), size(results, 2));
    for j = 1:numel(measureNames)
        values = measures.(measureNames(j));
        cuts(j, 1:end-1) = ZeroCrossings(values, cfg);

        magnitude = abs(values(seedIndex:end));
        before = magnitude(1:end-1);
        after = magnitude(2:end);
        returned = before > cfg.crossingNoise & after <= cfg.crossingNoise & ...
            cummax(before) > cfg.returnLevel;
        % A crossing keeps the left column. A return keeps the right column.
        cuts(j, seedIndex+1:end) = cuts(j, seedIndex+1:end) | returned;
    end
    cuts(:, 1:seedIndex-1) = false;
end
