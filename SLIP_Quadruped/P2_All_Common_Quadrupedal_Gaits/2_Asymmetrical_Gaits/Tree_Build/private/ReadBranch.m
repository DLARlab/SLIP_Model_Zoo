function [branchName, storedOrbits, adm] = ReadBranch(setInfo, branchId, rowId)
%READBRANCH Load a unique branch and verify its parameters and orbits.

    residualTolerance = 1e-8;
    [branchFolder, filePattern] = BranchLocation(branchId, setInfo);
    continuum = char(FileLeaf(branchFolder));
    entries = dir(fullfile(branchFolder, strrep(filePattern, '?', '*')));
    entries = entries(~[entries.isdir]);
    if contains(filePattern, '?')
        entries = entries(strlength({entries.name}) == strlength(filePattern));
    end
    assert(isscalar(entries), '%s: Expected one %s/%s file; found %d.', ...
        rowId, continuum, filePattern, numel(entries));
    branchName = [continuum '/' entries.name];
    storedOrbits = LoadTreeBranch(fullfile(entries.folder, entries.name), rowId);
    assert(all(storedOrbits(23:29, :) == setInfo.P, 'all'), ...
        '%s: %s has incorrect parameter rows.', rowId, branchName);
    for k = 1:size(storedOrbits, 2)
        orbitResidual = Quadrupedal_ZeroFun_v2(storedOrbits(1:22, k), setInfo.P, 'skipSolve');
        residualNorm = norm(orbitResidual(:), inf);
        assert(~isempty(orbitResidual) && residualNorm <= residualTolerance, ...
            '%s: %s column %d has residual %.3g (limit %.3g).', ...
            rowId, branchName, k, residualNorm, residualTolerance);
    end
    adm = ContactAdmissibility(storedOrbits);
end
