function branchFile = FindBranch(branchId, params)
%FINDBRANCH Find the unique stored branch, or return "" when it is missing.

    [branchFolder, pattern] = BranchLocation(branchId, params);
    entries = dir(fullfile(branchFolder, strrep(pattern, '?', '*')));
    entries = entries(~[entries.isdir]);
    if contains(pattern, '?')
        entries = entries(strlength({entries.name}) == strlength(pattern));
    end
    if numel(entries) > 1
        error('BuildC0C1:AmbiguousBranch', 'Expected one %s in %s, found %d.', ...
            pattern, branchFolder, numel(entries));
    end
    branchFile = "";
    if ~isempty(entries)
        branchFile = string(fullfile(entries.folder, entries.name));
    end
end
