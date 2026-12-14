function CheckBranchDaughters()
%CHECKBRANCHDAUGHTERS Validate the certified BG2 daughters and cache reuse.
%   Run with the quadruped numerical and solution-management folders on the
%   MATLAB path. All generated outputs are removed when the check ends.

    here = fileparts(mfilename('fullpath'));
    data = fileparts(fileparts(here));
    dataFolders = fullfile(data, {'C0', 'C1', 'C2'});
    knownFolders = dataFolders(2:3);
    reference = readtable(fullfile(data, 'bifurcation_tree_edges.csv'), ...
        'TextType', 'string');
    before = FileListing(dataFolders);
    output = tempname;
    mkdir(output);
    cleanup = onCleanup(@() rmdir(output, 's'));

    CheckParent("C1/C1_BG2_10_20_2.mat", [30:75 235:250], ...
        ["C1/C1_HG1_10_20_2.mat"; "C1/C1_FG1_10_20_2.mat"; "C2/C2_HG2_H_10_20_2.mat"], ...
        data, knownFolders, fullfile(output, 'C1'), reference);
    CheckParent("C2/C2_BG2_10_20_2.mat", 80:110, ...
        ["C2/C2_HG2_L_10_20_2.mat"; "C2/C2_FG2_10_20_2.mat"], ...
        data, knownFolders, fullfile(output, 'C2'), reference);

    assert(isequal(before, FileListing(dataFolders)), ...
        'V10.1: The file listing for C0, C1 or C2 changed.');
    clear cleanup
    fprintf('V10.1 passed. Five certified daughters, stable cache results and unchanged data files.\n');
end

function CheckParent(parent, indices, expected, data, knownFolders, output, reference)
    branchFile = fullfile(data, parent);
    opts = struct('Indices', indices, 'Reuse', false, 'Verbose', false);
    start = tic;
    edges = BranchDaughters_Quadruped_v2(branchFile, knownFolders, output, opts);
    coldSeconds = toc(start);

    assert(isequal(edges.Properties.VariableNames, reference.Properties.VariableNames), ...
        'V10.1: %s returned an unexpected edge table schema.', parent);
    certified = edges(string(edges.status) == "certified", :);
    daughters = string(certified.daughter);
    assert(isequal(sort(daughters), sort(expected)), ...
        'V10.1: %s expected certified daughters [%s], found [%s].', parent, ...
        strjoin(expected, ', '), strjoin(daughters, ', '));
    assert(all(string(certified.parent) == parent), ...
        'V10.1: %s returned a certified edge with the wrong parent.', parent);
    for k = 1:height(certified)
        row = reference.parent == parent & reference.daughter == daughters(k) & ...
            reference.status == "certified";
        assert(nnz(row) == 1, ...
            'V10.1: Expected one CSV row for the certified edge %s to %s.', parent, daughters(k));
        referenceDx = reference.dx(row);
        if ~isnumeric(referenceDx)
            referenceDx = str2double(string(referenceDx));
        end
        assert(abs(certified.dx(k) - referenceDx) <= 1e-3, ...
            'V10.1: %s to %s gave dx %.9g, expected %.9g within 1e-3.', ...
            parent, daughters(k), certified.dx(k), referenceDx);
    end

    rays = fullfile(output, '_Rays');
    before = height(FileListing({rays}));
    assert(before > 0, 'V10.1: %s saved no rays.', parent);
    listing = dir(fullfile(rays, '*.mat'));
    for k = 1:numel(listing)
        saved = load(fullfile(rays, listing(k).name), 'ray');
        assert(isequal(saved.ray.parent, char(parent)), ...
            'V10.1: Ray %s has the wrong parent for %s.', listing(k).name, parent);
    end
    opts.Reuse = true;
    start = tic;
    repeated = BranchDaughters_Quadruped_v2(branchFile, knownFolders, output, opts);
    warmSeconds = toc(start);
    assert(isequaln(edges, repeated), 'V10.1: %s changed its edges on reuse.', parent);
    assert(warmSeconds < coldSeconds, ...
        'V10.1: %s reuse took %.2f s, with %.2f s for the original call.', ...
        parent, warmSeconds, coldSeconds);
    assert(height(FileListing({rays})) == before, ...
        'V10.1: %s changed its ray file count on reuse.', parent);
    fprintf('%s: %d certified daughters, %d ray files, %.2f s first call, %.2f s reused.\n', ...
        parent, height(certified), before, coldSeconds, warmSeconds);
end

function listing = FileListing(folders)
    paths = strings(0, 1);
    dates = zeros(0, 1);
    sizes = zeros(0, 1);
    while ~isempty(folders)
        entries = dir(folders{end});
        folders(end) = [];
        entries(ismember({entries.name}, {'.', '..'})) = [];
        if isempty(entries)
            continue
        end
        names = fullfile({entries.folder}, {entries.name});
        dirs = [entries.isdir];
        folders = [folders, names(dirs)]; %#ok<AGROW>
        files = entries(~dirs);
        paths = [paths; string(names(~dirs)).']; %#ok<AGROW>
        dates = [dates; [files.datenum].']; %#ok<AGROW>
        sizes = [sizes; [files.bytes].']; %#ok<AGROW>
    end
    listing = sortrows(table(paths, dates, sizes), 'paths');
end
