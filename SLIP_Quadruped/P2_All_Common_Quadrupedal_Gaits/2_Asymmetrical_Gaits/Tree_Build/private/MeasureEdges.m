function [pairEdges, speeds, apexHeights, energies] = ...
        MeasureEdges(edges, dataFolder, parentName, daughterName, rowId)
%MEASUREEDGES Measure the saved critical orbits for a parent and daughter.

    pairEdges = edges(edges.parent == parentName & edges.daughter == daughterName, :);
    speeds = zeros(height(pairEdges), 1);
    apexHeights = zeros(height(pairEdges), 1);
    energies = zeros(height(pairEdges), 1);
    if isempty(pairEdges), return; end

    [continuum, parentStem] = fileparts(char(parentName));
    floquetFiles = BranchFloquetFiles(fullfile(dataFolder, continuum), [parentStem '.mat']);
    assert(isfile(floquetFiles.critical), '%s: Missing critical orbits in %s.', rowId, floquetFiles.critical);
    criticalData = load(floquetFiles.critical, 'critical');
    assert(isfield(criticalData, 'critical') && isstruct(criticalData.critical) && ...
        all(isfield(criticalData.critical, {'columns', 'Zc', 'Para'})), ...
        '%s: Invalid critical orbit records in %s.', rowId, floquetFiles.critical);
    criticalOrbits = criticalData.critical;
    bracketLabels = strings(size(criticalOrbits));
    for k = 1:numel(criticalOrbits)
        bracket = criticalOrbits(k).columns;
        % The edge table uses the refined bracket when the solver widened it.
        if isfield(criticalOrbits, 'record')
            bracket = criticalOrbits(k).record.columns;
        end
        bracketLabels(k) = sprintf('%d-%d', bracket);
    end

    for k = 1:height(pairEdges)
        candidates = criticalOrbits(bracketLabels == pairEdges.parent_columns(k));
        assert(~isempty(candidates), '%s: No critical orbit for %s at columns %s.', ...
            rowId, parentName, pairEdges.parent_columns(k));
        candidateOrbits = [[candidates.Zc]; [candidates.Para]];
        adm = ContactAdmissibility(candidateOrbits);
        validIndices = find(adm.valid);
        assert(~isempty(validIndices), '%s: Cannot measure the critical orbit for %s at columns %s.', ...
            rowId, parentName, pairEdges.parent_columns(k));

        % Several Floquet modes can share a bracket. Identify the orbit by
        % the coordinates recorded in the edge row.
        orbitIndex = validIndices(1);
        if numel(validIndices) > 1
            coordinates = [candidateOrbits(1, validIndices); adm.energy(validIndices); ...
                candidateOrbits(22, validIndices)];
            edgeCoordinates = [pairEdges.dx(k); pairEdges.energy(k); pairEdges.period(k)];
            distances = vecnorm((coordinates - edgeCoordinates) ./ max(1, abs(edgeCoordinates)));
            [~, closestIndex] = min(distances);
            orbitIndex = validIndices(closestIndex);
        end
        speeds(k) = adm.meanSpeed(orbitIndex);
        apexHeights(k) = candidateOrbits(2, orbitIndex);
        energies(k) = adm.energy(orbitIndex);
    end
end
