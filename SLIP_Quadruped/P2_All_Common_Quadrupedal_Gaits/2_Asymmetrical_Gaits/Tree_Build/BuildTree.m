function BuildTree(setName)
%BUILDTREE Publish the tree node table and figures for one parameter set.
%   BuildTree(SETNAME) uses the stored branches and edge table from BuildC2
%   to write bifurcation_tree_nodes.csv and two PNGs in _Tree, one with
%   rays and one without. Running it again replaces those files.
%
%   See also TreeParameterSet, CheckTree, BifurcationTreePlot.

    params = TreeParameterSet(setName);
    edges = ReadEdgeTable(params.folder, 'BuildTree (run BuildC2 with stage edges first)');
    [branchFiles, rayFiles] = TreeFiles(params.folder, edges);
    nodes = TreeNodeTable(params.folder, branchFiles, rayFiles);

    [nodeFile, figureFiles] = TreeOutputFiles(params.folder);
    temporary = [tempname(params.folder) '.csv'];
    temporaryCleanup = onCleanup(@() DeleteTemporaryFile(temporary));
    writetable(nodes, temporary, 'Delimiter', ',');
    PublishFile(temporary, nodeFile, true);

    EnsureFolder(fileparts(figureFiles(1)));
    rayModes = ["hide", "show"];
    for k = 1:numel(figureFiles)
        ExportTree(params.folder, figureFiles(k), rayModes(k));
    end
end

function ExportTree(dataFolder, destination, rayMode)
    fig = BifurcationTreePlot(dataFolder, 'Visible', 'off', 'Rays', rayMode);
    figureCleanup = onCleanup(@() close(fig));
    temporary = [tempname(fileparts(destination)) '.png'];
    temporaryCleanup = onCleanup(@() DeleteTemporaryFile(temporary));
    exportgraphics(fig, temporary, 'Resolution', 150);
    PublishFile(temporary, destination, true);
end
