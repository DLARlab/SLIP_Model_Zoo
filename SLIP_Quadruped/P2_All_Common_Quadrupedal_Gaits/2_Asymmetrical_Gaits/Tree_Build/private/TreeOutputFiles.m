function [nodeFile, figureFiles] = TreeOutputFiles(dataFolder)
%TREEOUTPUTFILES Names of the node table and the figures without and with rays.

    nodeFile = fullfile(dataFolder, 'bifurcation_tree_nodes.csv');
    figureFiles = fullfile(dataFolder, '_Tree', ...
        ["bifurcation_tree.png", "bifurcation_tree_with_rays.png"]);
end
