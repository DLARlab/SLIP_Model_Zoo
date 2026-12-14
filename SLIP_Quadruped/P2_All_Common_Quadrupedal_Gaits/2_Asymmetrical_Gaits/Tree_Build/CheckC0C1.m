function CheckC0C1(setName)
%CHECKC0C1 Validate the gaits in place and first continuum for one set.
%   CHECKC0C1(SETNAME) checks the saved branches and their certified junctions
%   against V10.2 and V10.3 of the asymmetrical bifurcation tree build plan.
%   Run after BuildC0C1 with the quadruped folders on the MATLAB path.

    setInfo = TreeParameterSet(setName);
    junctionTolerance = 0.02;
    inPlaceTolerance = 1e-6;
    pipTolerance = 0.001;
    minimumBipDuty = 0.9;
    periodTolerance = 0.002;

    c1Check = 'V10.2';
    c0Check = 'V10.3';
    families = {'PK', 'BG', 'BE', 'FG', 'HG', 'FE', 'HE', 'GG', 'GE'};
    branchNames = struct();
    for k = 1:numel(families)
        familyName = families{k};
        [branchName, ~, adm] = ReadBranch(setInfo, ['C1_' familyName], c1Check);
        branchNames.(familyName) = branchName;
        assert(all(adm.push & adm.forward & adm.retract), ...
            'V10.2: %s breaks a contact rule in columns %s.', branchName, ...
            mat2str(find(~(adm.push & adm.forward & adm.retract))));
        fprintf('V10.2: %s passed branch checks (%d columns).\n', branchName, numel(adm.push));
    end

    edges = ReadEdgeTable(setInfo.folder, c1Check);
    junctionEdges = {
        'A', 'PK', 'BG';
        'A', 'PK', 'BE';
        'A', 'PK', 'FG';
        'A', 'PK', 'FE';
        'A', 'PK', 'HG';
        'A', 'PK', 'HE';
        'B', 'BG', 'HG';
        'C', 'BE', 'HE';
        'D', 'BG', 'FG';
        'E', 'BE', 'FE';
        'F', 'FG', 'GG';
        'G', 'HE', 'GE'};
    foundSpeeds = struct();
    for k = 1:size(junctionEdges, 1)
        junctionName = junctionEdges{k, 1};
        parentName = branchNames.(junctionEdges{k, 2});
        daughterName = branchNames.(junctionEdges{k, 3});
        [pairEdges, speeds] = MeasureEdges(edges, setInfo.folder, parentName, daughterName, c1Check);
        expectedSpeed = setInfo.junctions.(junctionName);
        atJunction = abs(speeds - expectedSpeed) <= junctionTolerance;
        assert(nnz(atJunction) == 1, ...
            'V10.2: Junction %s (%s to %s) needs one row near %.3f; found speeds %s.', ...
            junctionName, parentName, daughterName, expectedSpeed, mat2str(speeds.', 6));
        assert(pairEdges.status(atJunction) == "certified", ...
            'V10.2: Junction %s (%s to %s) has status %s.', ...
            junctionName, parentName, daughterName, pairEdges.status(atJunction));
        foundSpeeds.(junctionName) = speeds(atJunction);
        fprintf('V10.2: %s %s to %s, expected speed %.3f, found %.6f.\n', ...
            junctionName, junctionEdges{k, 2}, junctionEdges{k, 3}, expectedSpeed, speeds(atJunction));
    end
    assert(foundSpeeds.B < foundSpeeds.D, ...
        'V10.2: On BG, B (%.6f) must precede D (%.6f).', foundSpeeds.B, foundSpeeds.D);
    fprintf('V10.2: B (%.6f) precedes D (%.6f) on BG.\n', foundSpeeds.B, foundSpeeds.D);
    assert(foundSpeeds.E < foundSpeeds.C, ...
        'V10.2: On BE, E (%.6f) must precede C (%.6f).', foundSpeeds.E, foundSpeeds.C);
    fprintf('V10.2: E (%.6f) precedes C (%.6f) on BE.\n', foundSpeeds.E, foundSpeeds.C);

    [pipName, ~, pipAdm] = ReadBranch(setInfo, 'C0_PKIP', c0Check);
    CheckInPlace(pipName, pipAdm, inPlaceTolerance);
    [bipName, bipOrbits, bipAdm] = ReadBranch(setInfo, 'C0_BIP', c0Check);
    if setInfo.bip.preset == "search"
        inPlace = abs(bipAdm.meanSpeed) <= inPlaceTolerance;
        assert(all(inPlace), ...
            'V10.3: %s exceeds the in-place speed tolerance in columns %s.', ...
            bipName, mat2str(find(~inPlace)));
        assert(any(bipAdm.push), 'V10.3: %s needs at least one pushing column.', bipName);
        pulling = find(~bipAdm.push);
        assert(isempty(pulling) || (all(diff(pulling) == 1) && ...
            (pulling(1) == 1 || pulling(end) == numel(bipAdm.push))), ...
            'V10.3: %s pulling columns must form one stretch at a branch end: %s.', ...
            bipName, mat2str(pulling));
        fprintf('V10.3: %s passed branch checks (%d columns, %d pulling).\n', ...
            bipName, numel(bipAdm.push), numel(pulling));
    else
        CheckInPlace(bipName, bipAdm, inPlaceTolerance);
    end

    [pipEdges, ~, apexHeights] = MeasureEdges(edges, setInfo.folder, pipName, branchNames.PK, c0Check);
    assert(height(pipEdges) == 1 && pipEdges.status == "certified", ...
        'V10.3: Expected one certified PIP to PK row.');
    assert(abs(apexHeights - setInfo.pipHeight) <= pipTolerance, ...
        'V10.3: PIP to PK apex height is %.6f; expected %.3f.', apexHeights, setInfo.pipHeight);
    fprintf('V10.3: PIP to PK certified, expected apex height %.3f, found %.6f.\n', ...
        setInfo.pipHeight, apexHeights);

    bipPeriods = bipOrbits(22, :);
    hindDuty = mod(bipOrbits(15, :) - bipOrbits(14, :), bipPeriods) ./ bipPeriods;
    [maxDuty, dutyColumn] = max(hindDuty);
    if setInfo.bip.standingEnd
        assert(maxDuty >= minimumBipDuty, ...
            'V10.3: Largest BIP hind-leg duty factor is %.3f; expected at least %.3f.', ...
            maxDuty, minimumBipDuty);
        expectedPeriod = 2*pi/sqrt(4*setInfo.P(1)*setInfo.P(6)^2/setInfo.P(3));
        foundPeriod = bipPeriods(dutyColumn);
        assert(abs(foundPeriod - expectedPeriod) <= periodTolerance, ...
            'V10.3: BIP period at duty %.3f is %.6f; expected %.6f.', maxDuty, foundPeriod, expectedPeriod);
        fprintf('V10.3: BIP period at duty %.3f is %.6f, expected %.6f.\n', ...
            maxDuty, foundPeriod, expectedPeriod);
    else
        fprintf(['V10.3: Largest BIP hind-leg duty factor is %.3f. ' ...
            'The standing-end check does not apply to this set.\n'], maxDuty);
    end
    fprintf('%s: V10.2 and V10.3 passed.\n', setInfo.name);
end

function CheckInPlace(branchName, adm, inPlaceTolerance)
    assert(all(adm.push & abs(adm.meanSpeed) <= inPlaceTolerance), ...
        'V10.3: %s has columns that pull or exceed the in-place speed tolerance: %s.', ...
        branchName, mat2str(find(~(adm.push & abs(adm.meanSpeed) <= inPlaceTolerance))));
    fprintf('V10.3: %s passed branch checks (%d columns).\n', branchName, numel(adm.push));
end
