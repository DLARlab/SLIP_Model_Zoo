function report = SortSymRays(setName, mode)
%SORTSYMRAYS Group Phase 5a rays by speed-aware orbital similarity.
%   REPORT = SortSymRays(SETNAME) matches the rays recorded for one
%   SymSets parameter set, groups symmetry-related rays, and selects seeds
%   for continuation or extension. SortSymRays(SETNAME,'Refresh')
%   rebuilds the identity-signature cache for the reference files.
%   Run from SLIP_Quadruped with Sym_Build and the four shared tool folders
%   on the path. The CSV is in the set folder; the MAT and signature cache
%   are under _logs. All stored paths are relative to P2.

    started = tic;
    setName = string(setName);
    sets = SymSets();
    assert(isscalar(setName) && ~ismissing(setName) && any(strcmp(setName, {sets.name})), ...
        'SortSymRays:UnknownSet', 'Expected one symmetrical set name from SymSets.');
    set = sets(strcmp(setName, {sets.name}));
    refresh = false;
    if nargin >= 2
        mode = string(mode);
        assert(isscalar(mode) && strcmp(mode, "Refresh"), ...
            'SortSymRays:UnknownMode', 'The optional mode is Refresh.');
        refresh = true;
    end

    root = fileparts(fileparts(set.folder));
    relSet = RelativePath(set.folder, root);
    logFolder = relSet + "/_logs";
    cacheFolder = logFolder + "/signatures";
    options = struct('parameter_tolerance', 1e-9, 'match_tolerance', 1e-3, ...
        'travel_tolerance', 0.01, 'min_valid_columns', 3, 'in_place_tolerance', 1e-6);
    [rays, criticalOrbits] = CollectRays(root, relSet, setName);
    [known, curves] = LoadKnown(root, relSet, cacheFolder, set, options, refresh);
    kinds = string([known.kind]);
    branches = find(kinds == "branch" & ~[known.skipped]);
    asymRays = find(kinds == "asym_ray" & ~[known.skipped]);
    for k = 1:numel(rays)
        rays(k) = MeasureRay(rays(k), criticalOrbits{k}, root, set.P, options, ...
            known, curves, branches, asymRays);
    end
    [rays, groups] = GroupRays(rays, known, options.match_tolerance);
    groupTable = GroupTable(rays, groups);
    counts = struct('row_status', CountValues([rays.status], 'status'), ...
        'group_status', CountValues([groups.status], 'status'), ...
        'action', CountValues([groups.action], 'action'), ...
        'row_action', CountValues([rays.action], 'action'));

    MakeFolder(root, logFolder);
    created = char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss'));
    matFile = logFolder + "/ray_groups_" + setName + ".mat";
    SaveMat(root, matFile, struct('rays', rays, 'groups', groups, ...
        'known', known, 'options', options, 'created', created));
    WriteCsv(root, relSet + "/symmetrical_ray_groups.csv", RayTable(rays));
    report = struct('set', setName, 'n_rays', numel(rays), 'n_groups', numel(groups), ...
        'counts', counts, 'groups', groupTable, 'seconds', toc(started));
    PrintSummary(report, rays, known);
end

function [rays, criticalOrbits] = CollectRays(root, relSet, setName)
    recordFiles = ListFiles(root, relSet + "/_logs/daughters", '*_daughters.mat');
    rays = repmat(EmptyRay(), 0, 1);
    criticalOrbits = cell(0, 1);
    rows = containers.Map('KeyType', 'char', 'ValueType', 'double');
    for k = 1:numel(recordFiles)
        file = recordFiles(k);
        data = load(fullfile(root, file), 'status', 'parent', 'continuum', 'rays', 'crossings');
        if ~isfield(data, 'status') || ~strcmp(data.status, 'done'), continue; end
        parent = PortablePath(data.parent);
        continuum = string(data.continuum);
        [folder, stem] = fileparts(parent);
        criticalFile = folder + "/_Floquet/" + stem + "_critical.mat";
        critical = [];
        loadedCritical = false;
        for j = 1:numel(data.rays)
            stored = data.rays(j);
            rayFile = PortablePath(stored.file);
            crossing = data.crossings(stored.crossing);
            ref = struct('record', file, 'crossing', stored.crossing, 'ray', j, ...
                'status', string(stored.status), 'parent', parent, 'continuum', continuum, ...
                'columns', crossing.columns, 'kernel_dimension', crossing.kernel_dimension);
            key = ['ray:' char(rayFile)];
            if isKey(rows, key)
                row = rows(key);
                prior = rays(row).references;
                otherCrossing = any([prior.record] ~= file | ...
                    [prior.crossing] ~= stored.crossing);
                rays(row).shared_file = rayFile ~= "" && (rays(row).shared_file || otherCrossing);
                rays(row).references(end+1) = ref;
            else
                row = numel(rays) + 1;
                rows(key) = row;
                rays(row) = EmptyRay();
                rays(row).set = setName;
                rays(row).ray = rayFile;
                rays(row).parent = parent;
                rays(row).continuum = continuum;
                rays(row).references = ref;
                if ~loadedCritical
                    critical = ReadCritical(fullfile(root, criticalFile));
                    loadedCritical = true;
                end
                criticalOrbits{row,1} = FindCritical(critical, crossing);
            end
        end
    end
    if isempty(rays), return; end
    [~, order] = sort([rays.ray]);
    rays = rays(order);
    criticalOrbits = criticalOrbits(order);
    for k = 1:numel(rays)
        refs = rays(k).references;
        descriptions = strings(1, numel(refs));
        for j = 1:numel(refs)
            columns = strjoin(string(refs(j).columns), "-");
            descriptions(j) = sprintf('%s #%d', columns, refs(j).crossing);
        end
        rays(k).crossings = strjoin(descriptions, "; ");
        rays(k).kernel_dimension = strjoin(string([refs.kernel_dimension]), "/");
        rays(k).status_5a = strjoin([refs.status], "/");
    end
end

function critical = ReadCritical(file)
    critical = [];
    if ~isfile(file), return; end
    try
        data = load(file, 'critical');
        if isfield(data, 'critical') && isstruct(data.critical)
            critical = data.critical;
        end
    catch
        % FindCritical will use the documented fallback.
    end
end

function orbit = FindCritical(critical, crossing)
    orbit = [];
    for k = 1:numel(critical)
        entry = critical(k);
        if all(isfield(entry, {'record', 'Zc', 'Para'})) && isfield(entry.record, 'columns') && ...
                isequal(entry.record.columns, crossing.columns) && numel(entry.Zc) == 22 && ...
                entry.Zc(1) == crossing.dx && numel(entry.Para) == 7
            orbit = [entry.Zc(:); entry.Para(:)];
            return;
        end
    end
end

function ray = EmptyRay()
    ray = struct('set', "", 'group', 0, 'group_status', "", 'action', "", 'seed', false, ...
        'ray', "", 'parent', "", 'continuum', "", 'crossings', "", 'kernel_dimension', "", ...
        'status_5a', "", 'status', "", 'label_end', "", 'labels', "", 'class', "", ...
        'in_place', false, 'speed_end', NaN, 'speed_min', NaN, 'speed_max', NaN, ...
        'energy_end', NaN, 'travel', NaN, 'match', "", 'image', "", 'median_distance', Inf, ...
        'max_distance', Inf, 'asym_ray', "", 'asym_ray_distance', Inf, 'shared_file', false, ...
        'critical_from_column1', false, 'reason', "", 'references', [], ...
        'signatures', {repmat({zeros(24,0)}, 1, 8)}, 'critical_signature', NaN(24,1), ...
        'valid_columns', 0, 'asym_ray_match', false, 'source_issue', "");
end

function [known, curves] = LoadKnown(root, relSet, cacheFolder, set, options, refresh)
    branchFiles = strings(0, 1);
    asymFiles = strings(0, 1);
    for continuum = ["S0", "S1"]
        branchFiles = [branchFiles; ListFiles(root, relSet + "/" + continuum, '*.mat')]; %#ok<AGROW>
    end
    for continuum = ["C0", "C1", "C2"]
        folder = "2_Asymmetrical_Gaits/" + set.name + "/" + continuum;
        branchFiles = [branchFiles; ListFiles(root, folder, '*.mat')]; %#ok<AGROW>
        asymFiles = [asymFiles; ListFiles(root, folder + "/_Rays", '*.mat')]; %#ok<AGROW>
    end
    files = [sort(branchFiles); sort(asymFiles)];
    kinds = [repmat("branch", numel(branchFiles), 1); repmat("asym_ray", numel(asymFiles), 1)];
    template = struct('file', "", 'kind', "", 'bytes', NaN, 'datenum', NaN, ...
        'cache', "", 'family', "", 'skipped', false, 'reason', "");
    known = repmat(template, numel(files), 1);
    curves = cell(numel(files), 1);
    MakeFolder(root, cacheFolder);
    for k = 1:numel(files)
        entry = template;
        entry.file = files(k);
        entry.kind = kinds(k);
        entry.family = files(k);
        fullSource = fullfile(root, files(k));
        listing = dir(fullSource);
        if isempty(listing)
            entry.skipped = true;
            entry.reason = "Source file is missing.";
            known(k) = entry;
            continue;
        end
        entry.bytes = listing.bytes;
        entry.datenum = listing.datenum;
        if entry.kind == "branch"
            entry.family = BranchFamily(fullSource, entry.file);
        end
        cache = cacheFolder + "/" + replace(entry.file, "/", "__") + ".mat";
        signature = [];
        if ~refresh
            signature = ReadCache(fullfile(root, cache), entry);
        end
        if isempty(signature)
            [results, entry.reason] = ReadResults(fullSource, set.P, options.parameter_tolerance);
            if isempty(results)
                entry.skipped = true;
                known(k) = entry;
                continue;
            end
            signature = SpeedSignature(results);
            created = char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss'));
            SaveMat(root, cache, struct('source', entry.file, 'bytes', entry.bytes, ...
                'datenum', entry.datenum, 'signature', signature, 'created', created));
        end
        entry.cache = cache;
        known(k) = entry;
        curves{k} = BranchPolyline(signature);
    end
end

function family = BranchFamily(fullSource, source)
    family = source;
    try
        if isempty(whos('-file', fullSource, 'derived_from')), return; end
        data = load(fullSource, 'derived_from');
    catch
        % ReadResults handles unreadable files.
        return;
    end
    leaf = PortablePath(data.derived_from);
    if leaf ~= "" && ~contains(leaf, "/")
        family = fileparts(source) + "/" + leaf;
    end
end

function signature = ReadCache(file, entry)
    signature = [];
    if ~isfile(file), return; end
    try
        data = load(file, 'source', 'bytes', 'datenum', 'signature');
        if all(isfield(data, {'source', 'bytes', 'datenum', 'signature'})) && ...
                strcmp(data.source, entry.file) && isequal(data.bytes, entry.bytes) && ...
                isequal(data.datenum, entry.datenum) && isnumeric(data.signature) && ...
                isreal(data.signature) && ismatrix(data.signature) && size(data.signature,1) == 24
            signature = data.signature;
        end
    catch
        % An unreadable cache is rebuilt from its source.
    end
end

function [results, reason] = ReadResults(file, parameters, tolerance)
    results = [];
    reason = "No nonempty real 29-row results matrix.";
    try
        if isempty(whos('-file', file, 'results')), return; end
        data = load(file, 'results');
    catch
        reason = "Source MAT file could not be read.";
        return;
    end
    R = data.results;
    if ~isnumeric(R) || ~isreal(R) || ~ismatrix(R) || size(R,1) ~= 29 || isempty(R), return; end
    if ~all(abs(R(23:29,:) - parameters(:)) <= tolerance, 'all')
        reason = "Parameter rows differ from the set.";
        return;
    end
    results = R;
    reason = "";
end

function ray = MeasureRay(ray, critical, root, parameters, options, known, curves, branches, asymRays)
    if ray.ray == "" || ~isfile(fullfile(root, ray.ray))
        ray.status = "missing";
        ray.source_issue = "Ray file is missing.";
        return;
    end
    [results, ray.source_issue] = ReadResults(fullfile(root, ray.ray), parameters, ...
        options.parameter_tolerance);
    if isempty(results)
        ray.status = "undecided";
        return;
    end
    % Membership in the set and eligibility for the mirror have different tolerances.
    if ~all(abs(results(27:29,:) - [0; 0.5; 1]) <= 1e-12, 'all')
        ray.status = "undecided";
        ray.source_issue = "The body parameters do not support all eight images.";
        return;
    end
    [ray.signatures{1}, info] = SpeedSignature(results);
    for image = 2:8
        ray.signatures{image} = SpeedSignature(results, image);
    end
    labels = strings(1, size(results,2));
    for j = 1:numel(labels)
        [~, labels(j)] = Gait_Identification(results(:,j));
    end
    ray.label_end = labels(end);
    ray.labels = strjoin(unique(labels, 'stable'), " / ");
    ray.class = GaitClass(ray.label_end);
    ray.valid_columns = nnz(info.valid);
    ray.speed_end = info.meanSpeed(end);
    speeds = info.meanSpeed(isfinite(info.meanSpeed));
    if ~isempty(speeds)
        ray.speed_min = min(speeds);
        ray.speed_max = max(speeds);
    end
    ray.in_place = all(abs(info.meanSpeed(info.valid)) <= options.in_place_tolerance);
    adm = ContactAdmissibility(results(:,end));
    ray.energy_end = adm.energy;
    if isempty(critical)
        ray.critical_from_column1 = true;
        ray.critical_signature = ray.signatures{1}(:,1);
    else
        ray.critical_signature = SpeedSignature(critical);
    end
    ray.travel = norm(ray.signatures{1}(:,end) - ray.critical_signature);
    [ray.match, ray.image, ray.median_distance, ray.max_distance] = ...
        Nearest(ray.signatures, known, curves, branches);
    [ray.asym_ray, ~, ray.asym_ray_distance] = Nearest(ray.signatures, known, curves, asymRays);
    ray.asym_ray_match = ray.asym_ray_distance <= options.match_tolerance;

    if ~isfinite(ray.travel) || ray.travel < options.travel_tolerance || ...
            ray.valid_columns < options.min_valid_columns
        ray.status = "undecided";
    elseif ray.median_distance > options.match_tolerance
        ray.status = "new";
    elseif FamilyOf(ray.match, known) == FamilyOf(ray.parent, known)
        ray.status = "parent";
    else
        ray.status = "certified";
    end
end

function class = GaitClass(label)
    if ~isempty(regexp(char(label), '^(PC|TR|TL)(IP)?(-W|-A)?$', 'once'))
        class = "symmetrical";
    elseif ~isempty(regexp(char(label), '^(APC|ATR)(IP)?[EGN]?\d*$', 'once'))
        class = "couplet";
    elseif startsWith(label, "PK")
        class = "pronking";
    else
        class = "asymmetrical";
    end
end

function [file, image, best, worst] = Nearest(queries, known, curves, indices)
    file = "";
    image = "";
    best = Inf;
    worst = Inf;
    labels = ImageLabels();
    for k = indices(:).'
        [distance, index, maxDistance] = BestImage(queries, curves{k});
        if distance < best
            file = known(k).file;
            image = labels(index);
            best = distance;
            worst = maxDistance;
        end
    end
end

function [best, image, worst] = BestImage(queries, curve)
    best = Inf;
    worst = Inf;
    image = 0;
    if ~any(curve.valid), return; end
    for j = 1:numel(queries)
        valid = all(isfinite(queries{j}), 1);
        if ~any(valid), continue; end
        distances = PolylineDistances(queries{j}(:,valid), curve);
        distance = median(distances);
        if distance < best
            best = distance;
            image = j;
            worst = max(distances);
        end
    end
end

% The image order and polyline geometry mirror BranchDaughters_Quadruped_v2.
function labels = ImageLabels()
    labels = ["identity", "hind swap", "fore swap", "hind and fore swaps", ...
        "mirror", "mirror of hind swap", "mirror of fore swap", "mirror of hind and fore swaps"];
end

function curve = BranchPolyline(signature)
    valid = all(isfinite(signature), 1);
    % Never bridge a column whose signature could not be evaluated.
    segments = valid(1:end-1) & valid(2:end);
    a = find(segments);
    step = signature(:,a+1) - signature(:,a);
    curve = struct('signature', signature, 'valid', valid, 'start', signature(:,a), ...
        'step', step, 'length_squared', max(sum(step.^2, 1), realmin));
end

function distances = PolylineDistances(queries, curve)
    vertices = curve.signature(:,curve.valid);
    distances = inf(1, size(queries,2));
    for j = 1:numel(distances)
        if ~all(isfinite(queries(:,j))), continue; end
        % The vertices also cover isolated valid points and singletons.
        d = min(vecnorm(queries(:,j) - vertices));
        if ~isempty(curve.start)
            offset = queries(:,j) - curve.start;
            t = min(max(sum(offset .* curve.step, 1) ./ curve.length_squared, 0), 1);
            d = min(d, min(vecnorm(offset - curve.step .* t)));
        end
        distances(j) = d;
    end
end

function [rays, groups] = GroupRays(rays, known, tolerance)
    n = numel(rays);
    leaders = 1:n;
    eligible = find(ismember(string([rays.status]), ["certified", "parent", "new"]));
    curves = cell(n, 1);
    for k = eligible(:).'
        curves{k} = BranchPolyline(rays(k).signatures{1});
    end
    for i = 1:numel(eligible)
        a = eligible(i);
        for j = i+1:numel(eligible)
            b = eligible(j);
            first = FindLeader(leaders, a);
            second = FindLeader(leaders, b);
            if first == second, continue; end
            if BestImage(rays(a).signatures, curves{b}) <= tolerance || ...
                    BestImage(rays(b).signatures, curves{a}) <= tolerance
                leaders(max(first,second)) = min(first,second);
            end
        end
    end
    for k = 1:n, leaders(k) = FindLeader(leaders, k); end
    roots = unique(leaders, 'stable');
    template = struct('id', 0, 'status', "", 'action', "", 'class', "", ...
        'members', [], 'seed', 0, 'match', "", 'match_file', "", 'image', "", ...
        'median_distance', Inf, 'reason', "", 'best_member', 0);
    groups = repmat(template, numel(roots), 1);
    for k = 1:numel(roots)
        members = find(leaders == roots(k));
        group = template;
        group.id = k;
        group.members = members;
        [group.median_distance, best] = min([rays(members).median_distance]);
        if isfinite(group.median_distance)
            group.best_member = members(best);
            ray = rays(group.best_member);
            group.match_file = ray.match;
            group.match = FamilyOf(ray.match, known);
            group.image = ray.image;
        end
        [group.status, group.class] = GroupStatus(rays(members), known);
        [group.action, group.reason] = GroupAction(group, rays(members));
        if any(group.action == ["continue", "extend"])
            travel = [rays(members).travel];
            travel(~isfinite(travel)) = -Inf;
            [~, seed] = max(travel);
            group.seed = members(seed);
            rays(group.seed).seed = true;
        end
        for j = members(:).'
            rays(j).group = k;
            rays(j).group_status = group.status;
            rays(j).action = group.action;
            rays(j).reason = group.reason;
        end
        groups(k) = group;
    end
end

function root = FindLeader(leaders, node)
    root = node;
    while leaders(root) ~= root, root = leaders(root); end
end

function family = FamilyOf(file, known)
    family = file;
    k = find(string([known.file]) == file, 1);
    if ~isempty(k), family = known(k).family; end
end

function [status, class] = GroupStatus(members, known)
    classes = unique([members.class]);
    class = "mixed";
    if isscalar(classes), class = classes; end
    statuses = unique([members.status]);
    status = "conflict";
    if ~isscalar(statuses), return; end
    if statuses == "certified"
        families = strings(size(members));
        for k = 1:numel(members), families(k) = FamilyOf(members(k).match, known); end
        if isscalar(unique(families)), status = "certified"; end
    elseif any(statuses == ["parent", "new"]) || isscalar(members)
        status = statuses;
    end
end

function [action, reason] = GroupAction(group, members)
    refs = [members.references];
    if group.status == "missing"
        action = "check";
        reason = "A referenced ray file is missing.";
    elseif group.status == "conflict"
        action = "check";
        reason = "Members disagree on status or certified branch family.";
    elseif group.class == "mixed"
        action = "check";
        reason = "Members have different gait classes.";
    elseif group.status == "certified"
        action = "none";
        reason = "All members match the same stored branch family.";
    elseif group.status == "parent"
        action = "none";
        reason = "Every member matches its parent branch family.";
    elseif group.status == "new" && any(group.class == ["symmetrical", "couplet"])
        action = "continue";
        reason = "New symmetrical or couplet daughter.";
    elseif group.status == "new" && group.class == "asymmetrical" && ...
            all([refs.continuum] == "S1")
        action = "continue";
        reason = "New asymmetrical daughter with only S1 parent records.";
    elseif group.status == "undecided" && any(group.class == ["symmetrical", "couplet"])
        action = "extend";
        reason = "More travel or valid columns are needed to classify the ray.";
    elseif group.status == "undecided"
        action = "list";
        reason = "Undecided ray outside the classes selected for extension.";
        if members.source_issue ~= "", reason = members.source_issue; end
    else
        action = "list";
        reason = "New daughter outside the groups selected for continuation.";
    end
end

function T = RayTable(rays)
    fields = fieldnames(EmptyRay());
    names = fields(1:find(strcmp(fields, 'reason'))).';
    types = repmat({'string'}, size(names));
    types(ismember(names, {'group', 'speed_end', 'speed_min', 'speed_max', 'energy_end', ...
        'travel', 'median_distance', 'max_distance', 'asym_ray_distance'})) = {'double'};
    types(ismember(names, {'seed', 'in_place', 'shared_file', 'critical_from_column1'})) = {'logical'};
    T = table('Size', [numel(rays), numel(names)], 'VariableTypes', types, 'VariableNames', names);
    for j = 1:numel(names)
        if ~isempty(rays), T.(names{j}) = reshape([rays.(names{j})], [], 1); end
    end
end

function T = GroupTable(rays, groups)
    names = {'id', 'status', 'action', 'class', 'labels', 'speed_min', 'speed_max', ...
        'max_travel', 'members', 'seed', 'match', 'match_file', 'image', 'median_distance', ...
        'asym_ray', 'asym_ray_distance', 'reason'};
    types = repmat({'string'}, size(names));
    types(ismember(names, {'id', 'speed_min', 'speed_max', 'max_travel', ...
        'median_distance', 'asym_ray_distance'})) = {'double'};
    T = table('Size', [numel(groups), numel(names)], 'VariableTypes', types, 'VariableNames', names);
    for k = 1:numel(groups)
        group = groups(k);
        members = rays(group.members);
        labels = split(strjoin([members.labels], " / "), " / ");
        labelList = strjoin(unique(labels(labels ~= ""), 'stable'), " / ");
        seed = "";
        if group.seed > 0, seed = rays(group.seed).ray; end
        asym = "";
        [asymDistance, nearest] = min([members.asym_ray_distance]);
        if members(nearest).asym_ray_match, asym = members(nearest).asym_ray; end
        if asym == "", asymDistance = Inf; end
        T(k,:) = {group.id, group.status, group.action, group.class, labelList, ...
            min([members.speed_min], [], 'omitnan'), max([members.speed_max], [], 'omitnan'), ...
            max([members.travel], [], 'omitnan'), strjoin([members.ray], "; "), seed, ...
            group.match, group.match_file, group.image, group.median_distance, asym, asymDistance, group.reason};
    end
end

function T = CountValues(values, name)
    [levels, ~, bin] = unique(string(values(:)));
    counts = zeros(numel(levels), 1);
    if ~isempty(bin), counts = accumarray(bin, 1); end
    T = table(levels, counts, 'VariableNames', {name, 'count'});
end

function PrintSummary(report, rays, known)
    fprintf('%s | %d ray rows | %d groups\n', report.set, report.n_rays, report.n_groups);
    fprintf('Ray status\n'); disp(report.counts.row_status);
    fprintf('Ray action\n'); disp(report.counts.row_action);
    fprintf('Group status\n'); disp(report.counts.group_status);
    fprintf('Group action\n'); disp(report.counts.action);
    for k = 1:height(report.groups)
        g = report.groups(k,:);
        relation = 'nearest';
        if any(g.status == ["certified", "parent"]), relation = 'match'; end
        fprintf(['  %d | %s | %s | %s | labels %s | speed [%.9g, %.9g] | max travel %.9g | ' ...
            'members %s | seed %s | %s %s | file %s | image %s | d %.9g\n'], ...
            g.id, g.status, g.action, g.class, g.labels, g.speed_min, g.speed_max, g.max_travel, ...
            g.members, g.seed, relation, g.match, g.match_file, g.image, g.median_distance);
    end
    for k = find([known.skipped])
        fprintf('  Skipped %s | %s\n', known(k).file, known(k).reason);
    end
    for k = find(string([rays.source_issue]) ~= "")
        fprintf('  Ray %s | %s\n', rays(k).ray, rays(k).source_issue);
    end
end

function files = ListFiles(root, folder, pattern)
    listing = dir(fullfile(root, folder, pattern));
    names = sort(string({listing(~[listing.isdir]).name}));
    files = folder + "/" + names(:);
end

function path = RelativePath(file, root)
    file = replace(string(file), "\", "/");
    prefix = replace(string(root), "\", "/") + "/";
    assert(startsWith(file, prefix), 'SortSymRays:PathOutsideRoot', 'Expected a path under P2.');
    path = extractAfter(file, strlength(prefix));
end

function path = PortablePath(value)
    path = replace(string(value), "\", "/");
    assert(isscalar(path) && ~ismissing(path) && ...
        isempty(regexp(char(path), '^(?:/|[A-Za-z]:)|(?:^|/)\.\.(?:/|$)', 'once')), ...
        'SortSymRays:InvalidPath', 'Expected a P2-relative path in the stored data.');
end

function MakeFolder(root, folder)
    full = fullfile(root, folder);
    if ~isfolder(full)
        ok = mkdir(full);
        assert(ok, 'SortSymRays:CreateFolder', 'Could not create %s.', folder);
    end
end

function SaveMat(root, file, contents)
    target = fullfile(root, file);
    temporary = [tempname(fileparts(target)) '.tmp'];
    cleanup = onCleanup(@() DeleteTemporaryFile(temporary));
    save(temporary, '-struct', 'contents');
    PublishFile(temporary, target, file);
end

function WriteCsv(root, file, T)
    target = fullfile(root, file);
    temporary = [tempname(fileparts(target)) '.tmp'];
    cleanup = onCleanup(@() DeleteTemporaryFile(temporary));
    writetable(T, temporary, 'FileType', 'text', 'Delimiter', ',');
    PublishFile(temporary, target, file);
end

function PublishFile(temporary, target, file)
    ok = movefile(temporary, target, 'f');
    assert(ok, 'SortSymRays:PublishFailed', 'Could not publish %s.', file);
end

function DeleteTemporaryFile(file)
    if isfile(file), delete(file); end
end
