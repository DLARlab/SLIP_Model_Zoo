function edges = FindDaughters(branchFile, branchId, params, cfg)
%FINDDAUGHTERS Reuse the analysis and rays for this branch and match them.

    opts = cfg.daughterOptions.(branchId);
    if branchId == "C2_BG_H"
        opts.Indices = HighBoundIndices(branchFile, params, cfg);
    elseif any(branchId == cfg.retractingParents)
        % Outside the retracting arc the multipliers run through infinity.
        [~, adm] = LoadTreeBranch(branchFile);
        opts.Indices = find(adm.retract);
    end
    knownFolders = fullfile(params.folder, ["C0", "C1", "C2"]);
    knownFolders = knownFolders(isfolder(knownFolders));
    edges = BranchDaughters_Quadruped_v2(branchFile, knownFolders, fileparts(branchFile), opts);
end

function columns = HighBoundIndices(branchFile, params, cfg)
    fgFile = RequiredBranch("C2_FG_H", params, cfg);
    fgBranch = load(fgFile, 'results');
    bound = load(branchFile, 'results');
    halfBoundEnd = fgBranch.results(:, end);
    target = OrbitSignature([halfBoundEnd, ExchangeForeLegs(halfBoundEnd)]);
    signatures = OrbitSignature(bound.results);
    distances = min(vecnorm(signatures - target(:, 1)), vecnorm(signatures - target(:, 2)));
    [nearestDistance, nearest] = min(distances, [], 'omitnan');
    if ~isfinite(nearestDistance)
        error([cfg.buildName ':InvalidHighBoundWindow'], ...
            'No usable orbit signature for the FG2_H endpoint on %s.', FileLeaf(branchFile));
    end
    % At the beginning of the loop, take the whole window on the forward side.
    window = cfg.highBoundWindow;
    columnCount = size(bound.results, 2);
    if nearest <= window + 1
        columns = 1:min(columnCount, 2*window + 1);
    else
        columns = nearest - window:min(columnCount, nearest + window);
    end
end
