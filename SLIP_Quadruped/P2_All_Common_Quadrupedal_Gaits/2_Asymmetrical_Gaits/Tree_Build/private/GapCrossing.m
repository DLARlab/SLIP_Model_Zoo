function [cutColumn, gatherFirst] = GapCrossing(results, stageName, cfg)
%GAPCROSSING Locate the unique cut between gathered and extended columns.

    measures = MidStanceMeasures(results);
    cutColumn = find(ZeroCrossings(measures.gap, cfg));
    if numel(cutColumn) ~= 1
        error('BuildC0C1:GapCrossings', ...
            'Stage %s expected one hind-to-fore gap crossing, found %d.', stageName, numel(cutColumn));
    end
    gatherFirst = measures.gap(cutColumn) > 0;
end
