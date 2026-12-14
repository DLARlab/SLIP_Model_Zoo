function [branchFiles, rayFiles] = TreeFiles(dataFolder, edges)
%TREEFILES List stored branches and the other files named by the edges.
%   Names are relative to DATAFOLDER and use forward slashes.

    continua = ["C0", "C1", "C2"];
    branches = cell(size(continua));
    for k = 1:numel(continua)
        entries = dir(fullfile(dataFolder, continua(k), '*.mat'));
        names = string({entries(~[entries.isdir]).name});
        branches{k} = continua(k) + "/" + sort(names(:));
    end
    branchFiles = vertcat(branches{:});
    rayFiles = strings(0, 1);
    if nargin == 2
        edgeFiles = unique([edges.parent; edges.daughter], 'stable');
        assert(~any(ismissing(edgeFiles)), 'The edge table contains a missing file name.');
        folder = java.io.File(char(dataFolder));
        root = string(folder.getCanonicalPath()) + filesep;
        for edgeFile = edgeFiles.'
            % Generated edge paths are relative to the set without aliases.
            invalid = regexp(char(edgeFile), '(^/|[\\:]|//|(^|/)\.{1,2}(/|$))', 'once');
            assert(strlength(edgeFile) > 0 && isempty(invalid), ...
                'Invalid relative path in the edge table: "%s".', edgeFile);
            filePath = fullfile(dataFolder, edgeFile);
            assert(isfile(filePath), 'The edge table names a missing file: %s.', filePath);
            file = java.io.File(char(filePath));
            assert(startsWith(string(file.getCanonicalPath()), root), ...
                'The edge table names a file outside the set folder: %s.', edgeFile);
        end
        rayFiles = setdiff(edgeFiles, branchFiles, 'stable');
    end
end
