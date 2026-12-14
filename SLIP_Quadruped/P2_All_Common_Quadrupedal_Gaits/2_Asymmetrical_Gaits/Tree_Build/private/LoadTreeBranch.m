function [results, adm] = LoadTreeBranch(fileName, checkId)
%LOADTREEBRANCH Load saved orbits and optionally measure their contact rules.

    if nargin < 2
        checkId = 'Tree build';
    end
    saved = load(fileName, 'results');
    assert(isfield(saved, 'results') && isnumeric(saved.results) && ...
        isreal(saved.results) && ismatrix(saved.results) && ...
        size(saved.results, 1) == 29 && ~isempty(saved.results), ...
        '%s: %s needs a nonempty 29-by-N results matrix.', checkId, fileName);
    results = saved.results;
    if nargout > 1
        adm = ContactAdmissibility(results);
    end
end
