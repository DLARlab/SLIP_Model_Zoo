function [edges, edgeFile, branchFiles] = WriteEdgeTable(params, cfg)
%WRITEEDGETABLE Rematch all available parent rays and publish one edge table.
%   CFG.edgeParents identifies the parents required by the calling build.

    % Higher-symmetry parents come first so they represent repeated junctions.
    parents = cfg.allEdgeParents;
    required = ismember(parents, cfg.edgeParents);
    branchFiles = strings(size(parents));
    for j = 1:numel(parents)
        parent = parents(j);
        if required(j)
            branchFile = RequiredBranch(parent, params, cfg);
        else
            branchFile = FindBranch(parent, params);
            if branchFile == ""
                fprintf('edges | skipping %s | missing branch file.\n', parent);
                continue;
            end
        end
        floquetFiles = BranchFloquetFiles(fileparts(branchFile), FileLeaf(branchFile));
        if ~isfile(floquetFiles.analysis)
            if required(j)
                error([cfg.buildName ':MissingFloquet'], 'Missing %s for %s. Run stage %s first.', ...
                    floquetFiles.analysis, FileLeaf(branchFile), cfg.daughterStages.(parent));
            end
            fprintf('edges | skipping %s | missing %s.\n', parent, floquetFiles.analysis);
            continue;
        end
        branchFiles(j) = branchFile;
    end

    available = branchFiles ~= "";
    parents = parents(available);
    branchFiles = branchFiles(available);
    parts = cell(size(branchFiles));
    for j = 1:numel(branchFiles)
        parts{j} = FindDaughters(branchFiles(j), parents(j), params, cfg);
    end
    joined = vertcat(parts{:});
    [edges, ~, repeats] = DropRepeatedJunctions(joined);
    for j = 1:size(repeats, 1)
        repeated = joined(repeats(j, 1), :);
        original = joined(repeats(j, 2), :);
        fprintf('edges | dropping %s columns %s | repeats %s columns %s\n', ...
            repeated.parent, repeated.parent_columns, original.parent, original.parent_columns);
    end
    edgeFile = fullfile(params.folder, 'bifurcation_tree_edges.csv');
    temporary = [tempname(params.folder) '.tmp'];
    temporaryCleanup = onCleanup(@() DeleteTemporaryFile(temporary));
    writetable(edges, temporary, 'FileType', 'text', 'Delimiter', ',');
    PublishFile(temporary, edgeFile, true);
    clear temporaryCleanup
end
