function CheckC2(setName)
%CHECKC2 Validate the second continuum for one parameter set.
%   CHECKC2(SETNAME) checks the saved branches and certified junctions
%   against V10.4 and V10.5 of the asymmetrical bifurcation tree build plan.
%   TreeParameterSet specifies the branch ends and retraction limits.
%   Check returns to BG2 at the daughter's last column because Floquet
%   switching at BG2's push boundary is unreliable.
%   V10.7 checks the branches listed in separate.
%   Run after BuildC2 with the quadruped folders on the MATLAB path.

    setInfo = TreeParameterSet(setName);
    cfg = TreeBuildSettings(setInfo);
    c2 = setInfo.c2;
    energyTolerance = 0.001;
    periodTolerance = 0.002;
    junctionTolerance = 0.02;
    branchCheck = 'V10.4';
    junctionCheck = 'V10.5';

    returnIds = [c2.HG2_lowId, "C2_FG_H"];
    returnSpeeds = [c2.HG2_return, c2.FG2_H_return];
    hasReturn = isfinite(returnSpeeds);
    returnIds = returnIds(hasReturn);
    returnSpeeds = returnSpeeds(hasReturn);
    returnEnds = struct();
    hgIds = unique([c2.HG2_lowId, c2.HG2_highId], 'stable');
    branchIds = ["C2_BG", hgIds, "C2_FG_H", "C2_GG"];
    if c2.FG2_L_parent == "C2_FG_L"
        branchIds(end+1) = "C2_FG_L";
    end
    if isfinite(c2.BG2_H)
        branchIds(end+1) = "C2_BG_H";
    end
    hasFastGallop = isfinite(c2.GG2_H);
    if hasFastGallop
        branchIds(end+1) = "C2_GG_H";
    end
    branchNames = struct();
    for branchId = branchIds
        [branchName, orbits, adm] = ReadBranch(setInfo, branchId, branchCheck);
        branchNames.(branchId) = branchName;
        if branchId == "C2_BG" && ~isempty(returnIds)
            bg2States = orbits(1:13, :);
        elseif any(branchId == returnIds)
            returnEnds.(branchId) = struct('state', orbits(1:13, end), 'speed', adm.meanSpeed(end));
        end
        if branchId == "C2_BG" && ~isempty(c2.BG2_pullingTop)
            pullingColumns = find(~adm.push);
            assert(~isempty(pullingColumns) && pullingColumns(end) == numel(pullingColumns), ...
                'V10.4: %s needs one pulling stretch starting at column 1.', branchName);
            topSpeed = max(adm.meanSpeed(pullingColumns));
            assert(abs(topSpeed - c2.BG2_pullingTop) <= junctionTolerance, ...
                'V10.4: %s has maximum pulling mean speed %.6f, expected %.3f within %g.', ...
                branchName, topSpeed, c2.BG2_pullingTop, junctionTolerance);
            fprintf('V10.4: %s has %d pulling columns.\n', branchName, numel(pullingColumns));
        else
            assert(all(adm.push), 'V10.4: %s fails the push check in columns %s.', ...
                branchName, mat2str(find(~adm.push)));
        end
        forward = adm.meanSpeed >= cfg.minimumSpeed;
        assert(all(forward), 'V10.4: %s needs mean speed at least %g in columns %s.', ...
            branchName, cfg.minimumSpeed, mat2str(find(~forward)));
        nonRetracting = ~adm.retract;
        switch branchId
            case "C2_BG"
                limit = c2.BG2_retractionLimit;
                violatingSpeeds = adm.meanSpeed(nonRetracting & adm.meanSpeed >= limit);
                assert(isempty(violatingSpeeds), ...
                    'V10.4: %s has non-retracting mean speeds %s at or above the limit of %g.', ...
                    branchName, mat2str(violatingSpeeds, 8), limit);
            case {c2.HG2_lowId, c2.HG2_highId}
                if branchId == c2.HG2_lowId
                    % The two stretches of the low half-bound can overlap in speed.
                    CheckHalfBound(adm, branchName, c2.HG2_lowRetractionLimit, ...
                        c2.HG2_lowPushSpeed, junctionTolerance, false);
                else
                    CheckHalfBound(adm, branchName, c2.HG2_highRetractionLimit, ...
                        c2.HG2_highPushSpeed, junctionTolerance, true);
                end
            case "C2_FG_H"
                CheckHalfBound(adm, branchName, c2.FG2_H_retractionLimit, [], junctionTolerance, false);
            case {"C2_FG_L", "C2_GG", "C2_GG_H"}
                if branchId == "C2_FG_L" && ~isempty(c2.FG2_L_retractionSpeeds)
                    CheckRetractionStretch(adm, c2.FG2_L_retractionSpeeds, false, ...
                        junctionTolerance, branchCheck, branchName);
                    CheckOpenEnds(adm, cfg.slowSpeedLimit, branchCheck, branchName);
                else
                    assert(~any(nonRetracting), ...
                        'V10.4: %s must retract in every column.', branchName);
                end
                if branchId == "C2_GG_H"
                    topSpeed = max(adm.meanSpeed);
                    assert(abs(topSpeed - c2.GG2_H_top) <= junctionTolerance, ...
                        'V10.4: %s has maximum mean speed %.6f, expected %.3f within %g.', ...
                        branchName, topSpeed, c2.GG2_H_top, junctionTolerance);
                end
        end
        fprintf('V10.4: %s passed branch checks (%d columns, %d without retraction).\n', ...
            branchName, numel(adm.push), nnz(nonRetracting));
    end

    for branchId = ["C0_BIP", "C1_BG"]
        branchFile = FindBranch(branchId, setInfo);
        assert(branchFile ~= "", 'Missing %s branch for %s.', branchId, setInfo.name);
        branchNames.(branchId) = extractBefore(branchId, '_') + "/" + FileLeaf(branchFile);
    end
    edges = ReadEdgeTable(setInfo.folder, branchCheck);
    bipEdges = edges(edges.parent == branchNames.C0_BIP & edges.daughter == branchNames.C2_BG, :);
    assert(height(bipEdges) == 1 && bipEdges.status == "certified", ...
        'V10.4: Expected one certified BIP to BG2 row.');
    assert(abs(bipEdges.energy - c2.BG2_energy) <= energyTolerance, ...
        'V10.4: BIP to BG2 energy is %.6f; expected %.4f.', ...
        bipEdges.energy, c2.BG2_energy);
    assert(abs(bipEdges.period - c2.BG2_period) <= periodTolerance, ...
        'V10.4: BIP to BG2 period is %.6f; expected %.4f.', ...
        bipEdges.period, c2.BG2_period);
    fprintf('V10.4: BIP to BG2 certified at energy %.6f, period %.6f.\n', ...
        bipEdges.energy, bipEdges.period);

    junctionEdges = {
        'HG2',       'C2_BG',   c2.HG2_lowId;
        'FG2_H',     'C2_BG',   'C2_FG_H';
        'HG2_end',   'C1_BG',   c2.HG2_highId;
        'GG2',       c2.HG2_highId, 'C2_GG';
        'FG2_L',     c2.FG2_L_parent, 'C2_GG';
        'BG2_H',     'C2_BG',   'C2_BG_H';
        'FG2_H_end', 'C2_BG_H', 'C2_FG_H'};
    if hasFastGallop
        junctionEdges(end+1, :) = {'GG2_H', 'C2_FG_L', 'C2_GG_H'};
    end
    foundSpeeds = struct();
    for k = 1:size(junctionEdges, 1)
        junctionName = junctionEdges{k, 1};
        expectedSpeed = c2.(junctionName);
        if ~isfinite(expectedSpeed)
            continue;
        end
        parentName = branchNames.(junctionEdges{k, 2});
        daughterName = branchNames.(junctionEdges{k, 3});
        [pairEdges, speeds] = MeasureEdges(edges, setInfo.folder, parentName, daughterName, junctionCheck);
        atJunction = abs(speeds - expectedSpeed) <= junctionTolerance;
        assert(nnz(atJunction) == 1, ...
            'V10.5: %s to %s needs one row near speed %.3f; found speeds %s.', ...
            parentName, daughterName, expectedSpeed, mat2str(speeds.', 6));
        assert(pairEdges.status(atJunction) == "certified", ...
            'V10.5: %s to %s has status %s at speed %.6f.', ...
            parentName, daughterName, pairEdges.status(atJunction), speeds(atJunction));
        foundSpeeds.(junctionName) = speeds(atJunction);
        fprintf('V10.5: %s to %s, expected speed %.3f, found %.6f.\n', ...
            parentName, daughterName, expectedSpeed, speeds(atJunction));
    end
    assert(foundSpeeds.HG2 < foundSpeeds.FG2_H, ...
        'V10.5: On BG2, HG2 (%.6f) must precede FG2_H (%.6f).', ...
        foundSpeeds.HG2, foundSpeeds.FG2_H);
    fprintf('V10.5: HG2 (%.6f) precedes FG2_H (%.6f) on BG2.\n', ...
        foundSpeeds.HG2, foundSpeeds.FG2_H);

    for k = 1:numel(returnIds)
        branchId = returnIds(k);
        daughterFile = FileLeaf(branchNames.(branchId));
        bg2File = FileLeaf(branchNames.C2_BG);
        endpoint = returnEnds.(branchId);
        expectedSpeed = returnSpeeds(k);
        assert(abs(endpoint.speed - expectedSpeed) <= junctionTolerance, ...
            'V10.5: %s returns at mean speed %.6f, expected %.3f within %g.', ...
            daughterFile, endpoint.speed, expectedSpeed, junctionTolerance);
        [distance, column] = min(vecnorm(bg2States - endpoint.state, 2, 1));
        assert(distance <= cfg.returnDistance, ...
            'V10.5: %s returns %.6g from %s column %d, expected at most %g.', ...
            daughterFile, distance, bg2File, column, cfg.returnDistance);
        fprintf('V10.5: %s returns to %s at speed %.6f (expected %.3f), %.3g from BG2 column %d.\n', ...
            daughterFile, bg2File, endpoint.speed, expectedSpeed, distance, column);
    end

    for branch = setInfo.separate
        CheckSeparateBranch(setInfo, branch, edges, junctionTolerance, cfg);
    end
    if isempty(setInfo.separate)
        fprintf('%s: V10.4 and V10.5 passed.\n', setInfo.name);
    else
        fprintf('%s: V10.4, V10.5 and V10.7 passed.\n', setInfo.name);
    end
end

function CheckHalfBound(adm, branchName, limit, pushSpeed, speedTolerance, checkLowerLimit)
    nonRetracting = ~adm.retract;
    if isempty(limit)
        assert(~any(nonRetracting), 'V10.4: %s must retract in every column.', branchName);
    else
        assert(any(nonRetracting) && all(adm.meanSpeed(nonRetracting) < limit), ...
            'V10.4: %s needs non-retracting columns confined to speeds below %g.', ...
            branchName, limit);
        if checkLowerLimit
            assert(any(adm.retract) && all(adm.meanSpeed(adm.retract) >= limit), ...
                'V10.4: %s needs retracting columns confined to speeds at or above %g.', ...
                branchName, limit);
        end
    end
    if ~isempty(pushSpeed)
        endSpeed = adm.meanSpeed(end);
        assert(abs(endSpeed - pushSpeed) <= speedTolerance, ...
            'V10.4: %s ends at mean speed %.6f, expected %.3f within %g.', ...
            branchName, endSpeed, pushSpeed, speedTolerance);
    end
end

function CheckSeparateBranch(setInfo, branch, edges, speedTolerance, cfg)
    rowId = 'V10.7';
    if ~isempty(branch.source)
        branchFolder = BranchLocation(branch.id, setInfo);
        leaf = FileLeaf(branch.source);
        assert(isfile(fullfile(branchFolder, leaf)), ...
            '%s: Missing %s/%s. Run BuildC2(''%s'', ''FG3'') first.', ...
            rowId, FileLeaf(branchFolder), leaf, setInfo.name);
    end
    [branchName, orbits, adm] = ReadBranch(setInfo, branch.id, rowId);
    isJoined = edges.status == "certified" & ...
        (edges.parent == branchName | edges.daughter == branchName);
    assert(~any(isJoined), ...
        '%s: %s is now joined to the tree and has to leave separate.', rowId, branchName);
    assert(all(adm.push), '%s: %s fails the push check in columns %s.', ...
        rowId, branchName, mat2str(find(~adm.push)));
    forward = adm.meanSpeed >= 0;
    assert(all(forward), '%s: %s needs nonnegative mean speed in columns %s.', ...
        rowId, branchName, mat2str(find(~forward)));

    isLoop = ~isempty(branch.branchSpeeds);
    retractionSpeeds = CheckRetractionStretch(adm, branch.retractionSpeeds, ...
        isLoop, speedTolerance, rowId, branchName);

    if isLoop
        CheckSpeedRange(adm.meanSpeed, branch.branchSpeeds, speedTolerance, ...
            rowId, branchName, 'whole branch');
        endpoints = OrbitSignature(orbits(:, [1 end]));
        distance = norm(endpoints(:, end) - endpoints(:, 1), 2);
        assert(distance < cfg.loopDistance, ...
            '%s: %s loop endpoints have signature distance %.6g (limit %.6g).', ...
            rowId, branchName, distance, cfg.loopDistance);
    elseif isempty(branch.source)
        CheckOpenEnds(adm, cfg.slowSpeedLimit, rowId, branchName);
    end
    fprintf('%s: %s passed (%d retracting columns, mean speeds %.6f to %.6f).\n', ...
        rowId, branchName, nnz(adm.retract), min(retractionSpeeds), max(retractionSpeeds));
end

function speeds = CheckRetractionStretch(adm, expected, isLoop, tolerance, rowId, branchName)
    if isempty(expected)
        assert(all(adm.retract), '%s: %s must retract in every column.', rowId, branchName);
        speeds = adm.meanSpeed;
        return;
    end
    % A loop can have one retracting piece that straddles the stored seam.
    previous = [isLoop && adm.retract(end), adm.retract(1:end-1)];
    assert(any(adm.retract) && nnz(adm.retract & ~previous) <= 1, ...
        '%s: %s needs one contiguous retracting piece.', rowId, branchName);
    speeds = adm.meanSpeed(adm.retract);
    CheckSpeedRange(speeds, expected, tolerance, rowId, branchName, 'retracting piece');
end

function CheckOpenEnds(adm, speedLimit, rowId, branchName)
    assert(all(adm.meanSpeed([1 end]) > speedLimit) && ~any(adm.retract([1 end])), ...
        '%s: %s needs two non-retracting ends above mean speed %g.', ...
        rowId, branchName, speedLimit);
end

function CheckSpeedRange(speeds, expected, tolerance, rowId, branchName, extent)
    bounds = [min(speeds), max(speeds)];
    assert(all(abs(bounds - expected) <= tolerance), ...
        '%s: %s %s spans mean speeds %s, expected %s within %g.', ...
        rowId, branchName, extent, mat2str(bounds, 8), mat2str(expected, 8), tolerance);
end
