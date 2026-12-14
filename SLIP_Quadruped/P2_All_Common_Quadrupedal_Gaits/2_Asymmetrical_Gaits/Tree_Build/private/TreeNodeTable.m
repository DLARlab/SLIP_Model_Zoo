function nodes = TreeNodeTable(dataFolder, branchFiles, rayFiles)
%TREENODETABLE Summarize the saved orbits for the tree node CSV.

    branch = [branchFiles; rayFiles];
    continuum = extractBefore(branch, "/");
    continuum(~ismember(continuum, ["C0", "C1", "C2"])) = "other";
    kind = [repmat("branch", size(branchFiles)); repmat("ray", size(rayFiles))];
    columns = zeros(size(branch));
    pulling = zeros(size(branch));
    backward = zeros(size(branch));
    no_retraction = zeros(size(branch));
    label = strings(size(branch));
    v_min = NaN(size(branch));
    v_max = NaN(size(branch));
    for k = 1:numel(branch)
        [results, adm] = LoadTreeBranch(fullfile(dataFolder, branch(k)));
        columns(k) = size(results, 2);
        pulling(k) = nnz(~adm.push);
        backward(k) = nnz(~adm.forward);
        no_retraction(k) = nnz(~adm.retract);
        [~, label(k)] = Gait_Identification(results);
        if any(adm.valid)
            v_min(k) = min(adm.meanSpeed(adm.valid));
            v_max(k) = max(adm.meanSpeed(adm.valid));
        end
    end
    nodes = table(branch, continuum, kind, columns, pulling, backward, no_retraction, label, v_min, v_max);
end
