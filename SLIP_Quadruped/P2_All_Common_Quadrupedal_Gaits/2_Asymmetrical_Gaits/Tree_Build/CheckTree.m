function CheckTree(setName)
%CHECKTREE Verify the built tree for one parameter set against V10.6.
%   CheckTree(SETNAME) reads the edge table, node table and two PNGs after
%   BuildTree. It checks edge evidence, junction uniqueness and connectivity,
%   recalculates branch counts and labels, and checks the age of each PNG.
%   TreeParameterSet gives the expected number of connected parts, each of
%   which must contain a gait in place. The listed slow branches stay separate.
%
%   See also TreeParameterSet, BuildTree.

    params = TreeParameterSet(setName);
    [edges, edgeFile] = ReadEdgeTable(params.folder, 'V10.6');
    [branchFiles, rayFiles] = TreeFiles(params.folder, edges);
    separateFiles = strings(size(params.separate));
    for k = 1:numel(params.separate)
        branchId = params.separate(k).id;
        branchFile = FindBranch(branchId, params);
        if branchFile ~= ""
            separateFiles(k) = extractBefore(branchId, '_') + "/" + FileLeaf(branchFile);
        end
    end
    separateFiles = separateFiles(separateFiles ~= "");
    [certified, partCount] = CheckEdges(edges, branchFiles, separateFiles, params.componentCount);
    [nodeFile, figureFiles] = TreeOutputFiles(params.folder);
    CheckNodes(params.folder, nodeFile, branchFiles, rayFiles);
    CheckFigures(figureFiles, edgeFile);
    fprintf(['V10.6: %d branches (%d separate), %d connected parts, ' ...
        '%d certified, %d new, %d undecided edges.\n'], ...
        numel(branchFiles), numel(separateFiles), partCount, nnz(certified), ...
        nnz(edges.status == "new"), nnz(edges.status == "undecided"));
    fprintf('%s: V10.6 passed.\n', params.name);
end

function [certified, partCount] = CheckEdges(edges, branchFiles, separateFiles, expectedCount)
    validStatuses = ["certified", "new", "undecided"];
    badStatus = find(~ismember(edges.status, validStatuses), 1);
    assert(isempty(badStatus), 'V10.6: Edge row %d has an invalid status.', badStatus);
    assert(ismember('evidence', edges.Properties.VariableNames), ...
        'V10.6: The edge table has no evidence column.');
    emptyEvidence = find(ismissing(edges.evidence) | strlength(strtrim(edges.evidence)) == 0, 1);
    assert(isempty(emptyEvidence), 'V10.6: Edge row %d has no evidence.', emptyEvidence);

    [~, dropped] = DropRepeatedJunctions(edges);
    if ~isempty(dropped)
        error('CheckTree:RepeatedJunction', 'V10.6: Junction %s columns %s repeats an earlier junction.', ...
            dropped.parent(1), dropped.parent_columns(1));
    end

    certified = edges.status == "certified";
    joined = find(certified & ...
        (ismember(edges.parent, separateFiles) | ismember(edges.daughter, separateFiles)), 1);
    if ~isempty(joined)
        error('CheckTree:SeparateBranchJoined', ...
            'V10.6: Certified edge %s to %s joins a branch listed in separate.', ...
            edges.parent(joined), edges.daughter(joined));
    end
    assert(~isempty(branchFiles), 'V10.6: There are no stored branches.');
    treeBranches = setdiff(branchFiles, separateFiles, 'stable');
    [storedDaughter, daughters] = ismember(edges.daughter(certified), treeBranches);
    assert(all(storedDaughter), 'V10.6: Certified daughters must be stored branches: %s.', ...
        strjoin(edges.daughter(certified & ~ismember(edges.daughter, branchFiles)), ', '));
    [storedParent, parents] = ismember(edges.parent(certified), treeBranches);
    % Include all branches expected in the tree, even if no edge reaches them.
    links = graph(parents(storedParent), daughters(storedParent), [], numel(treeBranches));
    [components, partSizes] = conncomp(links);
    partCount = numel(partSizes);
    hasInPlace = ismember(1:partCount, components(startsWith(treeBranches, "C0/")));
    if partCount ~= expectedCount || ~all(hasInPlace)
        groups = strings(1, partCount);
        for k = 1:partCount
            groups(k) = "[" + strjoin(treeBranches(components == k), ', ') + "]";
            if ~hasInPlace(k)
                groups(k) = groups(k) + " (no C0 branch)";
            end
        end
        error('CheckTree:Components', ...
            'V10.6: Expected %d connected parts, each with a C0 branch. Found %d: %s.', ...
            expectedCount, partCount, strjoin(groups, '; '));
    end
end

function CheckNodes(dataFolder, nodeFile, branchFiles, rayFiles)
    assert(isfile(nodeFile), 'V10.6: Missing node table %s. Run BuildTree first.', nodeFile);
    expected = TreeNodeTable(dataFolder, branchFiles, strings(0, 1));
    textColumns = {'branch', 'continuum', 'kind', 'label'};
    options = detectImportOptions(nodeFile, 'Delimiter', ',');
    assert(isequal(options.VariableNames, expected.Properties.VariableNames), ...
        'V10.6: The node table has incorrect columns.');
    options = setvartype(options, textColumns, 'string');
    options = setvartype(options, setdiff(options.VariableNames, textColumns), 'double');
    nodes = readtable(nodeFile, options);
    files = [branchFiles; rayFiles];
    [present, rows] = ismember(files, nodes.branch);
    assert(all(present) && height(nodes) == numel(files), ...
        'V10.6: The node table must have exactly one row for each branch and ray.');
    kinds = [expected.kind; repmat("ray", size(rayFiles))];
    assert(all(nodes.kind(rows) == kinds), 'V10.6: The node table has an incorrect kind.');

    stored = nodes(rows(1:height(expected)), :);
    counts = {'columns', 'pulling', 'backward', 'no_retraction'};
    matches = all(stored{:, counts} == expected{:, counts}, 2) & stored.label == expected.label;
    assert(all(matches), 'V10.6: The node counts or label are incorrect for %s.', ...
        strjoin(branchFiles(~matches), ', '));
end

function CheckFigures(figureFiles, edgeFile)
    edgeInfo = dir(edgeFile);
    for figureFile = figureFiles
        assert(isfile(figureFile), 'V10.6: Missing %s. Run BuildTree first.', figureFile);
        figureInfo = dir(figureFile);
        assert(figureInfo.bytes > 0, 'V10.6: Empty PNG %s. Run BuildTree again.', figureFile);
        assert(figureInfo.datenum >= edgeInfo.datenum, ...
            'V10.6: %s is older than the edge table. Run BuildTree again.', figureFile);
    end
end
