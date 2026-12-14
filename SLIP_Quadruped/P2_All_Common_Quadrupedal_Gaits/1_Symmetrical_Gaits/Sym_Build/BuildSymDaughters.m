function report = BuildSymDaughters(setName, parents, overrides)
%BUILDSYMDAUGHTERS Find Phase 5a daughters of computed symmetrical branches.
%   REPORT = BuildSymDaughters(SETNAME) runs all computed parents in the
%   set, in S1 then S0 order, sorted by name within each folder. PARENTS
%   selects set-relative branch files, or "list" prints the available
%   parents and search options without running the search.
%   OVERRIDES supplies BranchDaughters_Quadruped_v2 options for this call.
%   Root is the P2 folder, shown as "." in the log and the saved options.
%   Run from SLIP_Quadruped with Sym_Build and the four shared tool folders
%   on the path. Per-parent outcomes go in _logs/daughters and the edge
%   CSV includes all completed parents in the set.

    root = CanonicalPath(fileparts(fileparts(fileparts(mfilename('fullpath')))));
    setName = string(setName);
    assert(isscalar(setName), 'BuildSymDaughters:UnknownSet', ...
        'Expected one symmetrical set name from SymSets.');
    sets = SymSets();
    set = sets(strcmp({sets.name}, setName));
    assert(isscalar(set), 'BuildSymDaughters:UnknownSet', ...
        'Expected one symmetrical set name from SymSets.');
    set.folder = CanonicalPath(set.folder);
    if nargin < 3 || isempty(overrides)
        overrides = struct();
    end
    validateattributes(overrides, {'struct'}, {'scalar'}, mfilename, 'overrides');
    options = SearchOptions(root, overrides);

    [allParents, images] = DiscoverParents(set.folder);
    report = repmat(EmptyReport(), 0, 1);
    if nargin < 2 || isempty(parents)
        parents = allParents;
    else
        parents = string(parents);
        parents = replace(parents(:), '\', '/');
        if isscalar(parents) && parents == "list"
            fprintf('Computed parents for %s\n', set.name);
            for parent = allParents.'
                PrintParent(parent, RecordOptions(ParentOptions(parent, options, overrides), root));
            end
            return;
        elseif isscalar(parents) && parents == ""
            parents = allParents;
        end
        parents = regexprep(parents, '^(\./)+', '');
        for parent = parents.'
            assert(~any(parent == images), 'BuildSymDaughters:ImageParent', ...
                'Parent %s is a derived image.', parent);
            assert(any(parent == allParents), 'BuildSymDaughters:MissingParent', ...
                'No computed parent %s in set %s.', parent, set.name);
        end
    end

    GuardRayFolders(set.folder, root);
    knownFolders = KnownFolders(set, root);
    logFolder = fullfile(set.folder, '_logs');
    recordsFolder = fullfile(logFolder, 'daughters');
    MakeFolder(recordsFolder, root);
    diary(fullfile(logFolder, ['daughters_' set.name '.log']));
    diaryCleanup = onCleanup(@() diary('off'));

    report = repmat(EmptyReport(), numel(parents), 1);
    for k = 1:numel(parents)
        parent = parents(k);
        parentFile = fullfile(set.folder, parent);
        [folder, stem] = fileparts(char(parentFile));
        [~, continuum] = fileparts(folder);
        recordFile = fullfile(recordsFolder, [continuum '_' stem '_daughters.mat']);
        opts = ParentOptions(parent, options, overrides);
        savedOptions = RecordOptions(opts, root);
        PrintParent(RelativePath(parentFile, root), savedOptions);
        started = tic;
        try
            % Replay sanitized diagnostics in the diary. The Floquet log
            % still receives progress while the search runs.
            [progress, edges, info, searchError] = evalc( ...
                'RunSearch(parentFile, knownFolders, folder, opts)');
            fprintf('%s', PortableText(progress, root));
            if ~isempty(searchError)
                rethrow(searchError);
            end
            record = DaughterRecord(parentFile, set.name, continuum, savedOptions, root);
            record.edges = edges;
            record.edges.evidence = PortableText(edges.evidence, root);
            record.crossings = info.crossings;
            for j = 1:numel(record.crossings)
                record.crossings(j).switch_status = PortableText(record.crossings(j).switch_status, root);
            end
            record.rays = info.rays;
            for j = 1:numel(record.rays)
                ray = record.rays(j);
                ray.file = RelativePath(ray.file, root);
                ray.match = RelativePath(ray.match, root);
                ray.flags = PortableText(ray.flags, root);
                record.rays(j) = ray;
            end
            record.other = info.other;
            record.failures = info.failures;
            for j = 1:numel(record.failures)
                record.failures(j).message = PortableText(record.failures(j).message, root);
            end
            record.files = structfun(@(path) RelativePath(path, root), info.files, 'UniformOutput', false);
            record.seconds = info.seconds;
            record.status = 'done';
            SaveRecord(recordFile, record, root);
        catch ME
            record = DaughterRecord(parentFile, set.name, continuum, savedOptions, root);
            record.seconds = toc(started);
            record.status = 'error';
            record.message = PortableText(getReport(ME, 'basic', 'hyperlinks', 'off'), root);
            fprintf('Error in %s\n%s\n', record.parent, record.message);
            SaveRecord(recordFile, record, root);
        end
        report(k) = ParentSummary(record);
    end

    WriteEdgeTable(set, allParents, recordsFolder, root);
    disp(struct2table(report, 'AsArray', true));
end

function options = SearchOptions(root, overrides)
    options = struct('Radius', 0.02, 'RaySteps', 60, 'SwapPlaneTrials', 24, ...
        'AdmissibilityPreset', 'search', 'RequireRetraction', false, ...
        'MatchTolerance', 1e-3, 'Reuse', true, 'Verbose', true, 'Root', root, ...
        'SpeedRange', [-Inf Inf]);
    names = fieldnames(overrides);
    for k = 1:numel(names)
        name = names{k};
        assert(isfield(options, name) || strcmp(name, 'Indices'), ...
            'BuildSymDaughters:UnknownOption', 'Unknown option ''%s''.', name);
        options.(name) = overrides.(name);
    end
    % A different Root would change the parent identity saved in each ray.
    assert(strcmp(CanonicalPath(options.Root), root), 'BuildSymDaughters:InvalidRoot', ...
        'Root must resolve to the P2_All_Common_Quadrupedal_Gaits folder.');
    options.Root = root;
end

function opts = ParentOptions(parent, options, overrides)
    opts = options;
    if startsWith(parent, 'S1/') && ~isfield(overrides, 'SpeedRange')
        opts.SpeedRange = [0 9];
    end
end

function PrintParent(parent, options)
    fprintf('\n%s\n', parent);
    if ~isfield(options, 'Indices')
        options.Indices = '1:N';
    end
    disp(options);
end

function options = RecordOptions(options, root)
    options.Root = '.';
    names = fieldnames(options);
    for k = 1:numel(names)
        name = names{k};
        if ischar(options.(name)) || isstring(options.(name))
            options.(name) = PortableText(options.(name), root);
        end
    end
end

function [parents, images] = DiscoverParents(setFolder)
    parents = strings(0, 1);
    images = strings(0, 1);
    for continuum = ["S1", "S0"]
        listing = dir(fullfile(setFolder, continuum, '*.mat'));
        for name = sort(string({listing(~[listing.isdir]).name}))
            relative = continuum + "/" + name;
            file = fullfile(setFolder, relative);
            isImage = false;
            if ~isempty(whos('-file', file, 'derived_from'))
                data = load(file, 'derived_from');
                isImage = ~isempty(data.derived_from);
            end
            if isImage
                images(end + 1, 1) = relative; %#ok<AGROW>
            else
                parents(end + 1, 1) = relative; %#ok<AGROW>
            end
        end
    end
end

function folders = KnownFolders(set, root)
    folders = fullfile(set.folder, ["S0", "S1"]);
    asym = fullfile(root, '2_Asymmetrical_Gaits', set.name, ["C0", "C1", "C2"]);
    folders = [folders, asym(isfolder(asym))];
end

function GuardRayFolders(setFolder, root)
    for continuum = ["S0", "S1"]
        listing = dir(fullfile(setFolder, continuum, '_Rays', '*.mat'));
        for k = find(~[listing.isdir])
            file = fullfile(listing(k).folder, listing(k).name);
            if isempty(whos('-file', file, 'ray'))
                continue;
            end
            data = load(file, 'ray');
            ray = data.ray;
            valid = isstruct(ray) && isscalar(ray) && isfield(ray, 'parent') && ...
                (ischar(ray.parent) || isstring(ray.parent)) && ...
                isscalar(string(ray.parent)) && startsWith(string(ray.parent), '1_Symmetrical_Gaits/');
            assert(valid, 'BuildSymDaughters:ForeignRays', ...
                'Foreign ray %s. The asymmetrical copies belong in _Rays_Asym/.', ...
                RelativePath(file, root));
        end
    end
end

function [edges, info, failure] = RunSearch(parentFile, knownFolders, folder, opts)
    edges = [];
    info = [];
    failure = [];
    try
        [edges, info] = BranchDaughters_Quadruped_v2(parentFile, knownFolders, folder, opts);
    catch ME
        failure = ME;
    end
end

function record = DaughterRecord(parentFile, set, continuum, options, root)
    record = struct('parent', RelativePath(parentFile, root), 'set', set, ...
        'continuum', continuum, 'options', options, 'edges', EmptyEdges(), ...
        'crossings', [], 'rays', struct('status', {}), 'other', [], 'failures', [], ...
        'files', struct(), 'seconds', NaN, 'status', '', 'message', '');
end

function summary = EmptyReport()
    summary = struct('parent', '', 'status', '', 'seconds', NaN, 'n_crossings', 0, ...
        'n_rays', 0, 'n_certified', 0, 'n_new', 0, 'n_undecided', 0, 'n_parent', 0, ...
        'n_failed_rays', 0, 'n_failures', 0, 'message', '');
end

function summary = ParentSummary(record)
    statuses = {record.rays.status};
    summary = struct('parent', record.parent, 'status', record.status, ...
        'seconds', record.seconds, 'n_crossings', numel(record.crossings), ...
        'n_rays', numel(record.rays), 'n_certified', nnz(strcmp(statuses, 'certified')), ...
        'n_new', nnz(strcmp(statuses, 'new')), 'n_undecided', nnz(strcmp(statuses, 'undecided')), ...
        'n_parent', nnz(strcmp(statuses, 'parent')), 'n_failed_rays', nnz(strcmp(statuses, 'failed')), ...
        'n_failures', numel(record.failures), 'message', record.message);
end

function edges = EmptyEdges()
    % Same schema as BranchDaughters_Quadruped_v2, including for zero rows.
    edges = table('Size', [0 13], ...
        'VariableTypes', {'string', 'string', 'string', 'double', 'double', 'double', ...
            'double', 'string', 'double', 'string', 'string', 'string', 'string'}, ...
        'VariableNames', {'parent', 'parent_columns', 'daughter', 'daughter_columns', ...
            'dx', 'energy', 'period', 'multipliers', 'nullity', 'kernel_symmetry', ...
            'rules_broken', 'status', 'evidence'});
end

function WriteEdgeTable(set, parents, recordsFolder, root)
    edges = EmptyEdges();
    for parent = parents.'
        [continuum, stem] = fileparts(char(parent));
        file = fullfile(recordsFolder, [continuum '_' stem '_daughters.mat']);
        if isfile(file)
            data = load(file, 'status', 'edges');
            if isfield(data, 'status') && strcmp(data.status, 'done')
                edges = [edges; data.edges]; %#ok<AGROW>
            end
        end
    end
    edges = addvars(edges, repmat(string(set.name), height(edges), 1), ...
        'Before', 1, 'NewVariableNames', 'set');
    file = fullfile(set.folder, 'symmetrical_daughter_edges.csv');
    temporary = [tempname(set.folder) '.tmp'];
    cleanup = onCleanup(@() DeleteTemporaryFile(temporary));
    writetable(edges, temporary, 'FileType', 'text', 'Delimiter', ',');
    PublishFile(temporary, file, root);
end

function SaveRecord(file, record, root)
    record.created = datestr(now, 'yyyy-mm-dd HH:MM:SS');
    temporary = [tempname(fileparts(file)) '.tmp'];
    cleanup = onCleanup(@() DeleteTemporaryFile(temporary));
    save(temporary, '-struct', 'record');
    PublishFile(temporary, file, root);
end

function MakeFolder(folder, root)
    if ~isfolder(folder)
        [ok, message] = mkdir(folder);
        assert(ok, 'BuildSymDaughters:CreateFolder', 'Could not create %s. %s', ...
            RelativePath(folder, root), PortableText(message, root));
    end
end

function PublishFile(temporary, file, root)
    [ok, message] = movefile(temporary, file, 'f');
    assert(ok, 'BuildSymDaughters:PublishFailed', 'Could not publish %s. %s', ...
        RelativePath(file, root), PortableText(message, root));
end

function DeleteTemporaryFile(file)
    if isfile(file)
        delete(file);
    end
end

function path = CanonicalPath(path)
    file = java.io.File(char(path));
    if ~file.isAbsolute()
        file = java.io.File(fullfile(pwd, char(path)));
    end
    path = char(file.getCanonicalPath());
end

function path = RelativePath(path, root)
    path = strrep(char(path), '\', '/');
    if isempty(path)
        return;
    end
    prefix = [strrep(root, '\', '/') '/'];
    assert(startsWith(path, prefix), 'BuildSymDaughters:PathOutsideRoot', ...
        'Expected a path under the P2 folder.');
    path = path(numel(prefix) + 1:end);
end

function value = PortableText(value, root)
    % Keep diagnostics portable, including exception text from shared code.
    value = replace(value, [root filesep], '');
    value = replace(value, root, '.');
    value = regexprep(value, ...
        '(?<![\w./\\])(?:[A-Za-z]:[/\\]|[/\\]{2}|/)[^\s"''<>|()\[\]]+', ...
        '[external path]');
end
