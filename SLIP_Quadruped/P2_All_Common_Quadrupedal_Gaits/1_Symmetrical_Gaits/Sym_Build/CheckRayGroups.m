function [pass, summary] = CheckRayGroups(setNames, outFile)
%CHECKRAYGROUPS Verify the Phase 5b.1 symmetrical ray groups (VS5b.1).
%   [PASS, SUMMARY] = CheckRayGroups() checks all four sets.
%   CheckRayGroups(SETNAMES, OUTFILE) selects a string array of set names
%   and optionally saves the printed report. Paths in the report are
%   relative to P2_All_Common_Quadrupedal_Gaits.
%   Run from SLIP_Quadruped with Sym_Build and the four shared tool folders
%   on the path, after running SortSymRays for the selected sets.

    sets = SymSets();
    p2Root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    if nargin >= 1 && ~isempty(setNames)
        setNames = string(setNames);
        [found, index] = ismember(setNames, string({sets.name}));
        assert(all(found(:)), 'CheckRayGroups:UnknownSet', ...
            'Unknown symmetrical set(s) %s.', strjoin(setNames(~found), ', '));
        sets = sets(unique(index(:).', 'stable'));
    end

    lines = "CheckRayGroups (VS5b.1)";
    for k = 1:numel(sets)
        [summary(k), setLines] = CheckSet(sets(k), p2Root); %#ok<AGROW>
        lines = [lines; ""; setLines]; %#ok<AGROW>
    end
    pass = all([summary.pass]);
    lines(end+1, 1) = sprintf('All checks pass %d', pass);
    reportText = strjoin(lines, newline);
    fprintf('%s\n', reportText);
    if nargin >= 2 && ~isempty(outFile)
        outFile = string(outFile);
        assert(isscalar(outFile) && ~ismissing(outFile), ...
            'CheckRayGroups:ReportFile', 'The report destination must be one file name.');
        if strlength(outFile) > 0
            WriteReport(char(outFile), reportText, p2Root);
        end
    end
end

function [summary, lines] = CheckSet(set, p2Root)
    lines = string(sprintf('Set %s', set.name));
    failures = strings(0, 1);
    groups = table();
    transitions = table();
    crossingLines = strings(0, 1);
    counts = StatusCounts(strings(0, 1), strings(0, 1), strings(0, 1), strings(0, 1));
    nRays = 0;
    nGroups = 0;
    prefix = "1_Symmetrical_Gaits/" + string(set.name);
    csvFile = prefix + "/symmetrical_ray_groups.csv";
    matFile = prefix + "/_logs/ray_groups_" + string(set.name) + ".mat";
    if ~isfile(fullfile(p2Root, csvFile))
        failures(end+1, 1) = "FAIL missing " + csvFile;
    end
    if ~isfile(fullfile(p2Root, matFile))
        failures(end+1, 1) = "FAIL missing " + matFile;
    else
        try
            output = load(fullfile(p2Root, matFile), 'rays', 'groups', 'known', 'options', 'created');
            assert(all(isfield(output, {'rays', 'groups', 'known', 'options', 'created'})), ...
                'Expected rays, groups, known, options and created in the MAT file.');
            rays = output.rays;
            nRays = numel(rays);
            nGroups = numel(output.groups);
            if isfile(fullfile(p2Root, csvFile))
                failures = [failures; CheckCSV(p2Root, csvFile, set.name, rays)];
            end
            families = containers.Map('KeyType', 'char', 'ValueType', 'char');
            [coverage, transitions, crossingLines] = CheckCoverage(set, p2Root, rays, output.groups, families);
            failures = [failures; coverage; CheckHandCases(prefix, set.name, rays)];
            [cacheFailures, signatures] = CheckCache(set, prefix, p2Root, output.known, families);
            failures = [failures; cacheFailures; CheckRules(output, signatures, p2Root, families)];
            counts = StatusCounts(string([rays.status]), string([output.groups.status]), ...
                string([output.groups.action]), string([rays.action]));
            groups = GroupTable(rays, output.groups);
        catch ME
            failures(end+1, 1) = "FAIL checking " + matFile + " | " + PortableMessage(ME.message, p2Root);
        end
    end
    pass = isempty(failures);
    summary = struct('set', set.name, 'pass', pass, 'n_rays', nRays, 'n_groups', nGroups, ...
        'counts', counts, 'groups', groups, 'transitions', transitions, 'failures', failures);
    if isempty(crossingLines), crossingLines = "  (none)"; end
    lines = [lines; ReportLines(summary); "Crossings"; crossingLines; failures; ...
        string(sprintf('Set %s pass %d', set.name, pass))];
end

function failures = CheckCSV(p2Root, csvFile, setName, rays)
    failures = strings(0, 1);
    try
        path = fullfile(p2Root, csvFile);
        opts = detectImportOptions(path, 'Delimiter', ',', 'VariableNamingRule', 'preserve');
        opts = setvartype(opts, {'set', 'ray', 'group_status', 'action'}, 'string');
        opts = setvartype(opts, 'group', 'double');
        csv = readtable(path, opts);
        assert(height(csv) == numel(rays), 'CSV and MAT row counts disagree.');
        csvFiles = csv.ray;
        csvFiles(ismissing(csvFiles)) = "";
        assert(all(csv.set == string(setName)) && ...
            isequal(csvFiles, reshape(string([rays.ray]), [], 1)), ...
            'CSV and MAT ray files or row order disagree.');
        assert(isequal(csv.group, reshape([rays.group], [], 1)) && ...
            isequal(csv.group_status, reshape(string([rays.group_status]), [], 1)) && ...
            isequal(csv.action, reshape(string([rays.action]), [], 1)), ...
            'CSV and MAT group IDs, statuses or actions disagree.');
    catch ME
        failures(end+1, 1) = "FAIL " + csvFile + " | " + PortableMessage(ME.message, p2Root);
    end
end

function [failures, transitions, crossingLines] = CheckCoverage(set, p2Root, rays, groups, families)
    failures = strings(0, 1);
    entries = strings(0, 2);
    crossingLines = strings(0, 1);
    folder = fullfile(set.folder, '_logs', 'daughters');
    rayFiles = string([rays.ray]);
    if numel(unique(rayFiles)) ~= numel(rays)
        failures(end+1, 1) = "FAIL duplicate ray files in the MAT rows.";
    end

    % Index every MAT reference by its record and Phase 5a ray index.
    byRecord = containers.Map('KeyType', 'char', 'ValueType', 'any');
    for k = 1:numel(rays)
        item = rays(k);
        file = rayFiles(k);
        exists = strlength(file) > 0 && isfile(fullfile(p2Root, file));
        if ~exists || strcmp(item.status, 'missing')
            failures(end+1, 1) = sprintf('FAIL ray %s | file exists %d, row status %s.', ...
                ShowFile(file), exists, item.status); %#ok<AGROW>
        end
        if isempty(item.references)
            failures(end+1, 1) = "FAIL no Phase 5a references for " + ShowFile(file); %#ok<AGROW>
            continue;
        end
        first = item.references(1);
        if ~strcmp(item.parent, first.parent) || ~strcmp(item.continuum, first.continuum)
            failures(end+1, 1) = "FAIL representative parent or continuum for " + ShowFile(file); %#ok<AGROW>
        end
        refs = item.references;
        crossingKeys = [refs.record] + "#" + string([refs.crossing]);
        shared = strlength(file) > 0 && numel(unique(crossingKeys)) > 1;
        if item.shared_file ~= shared
            failures(end+1, 1) = "FAIL shared_file flag for " + ShowFile(file); %#ok<AGROW>
        end
        for j = 1:numel(refs)
            key = char(refs(j).record);
            indices = zeros(0, 2);
            if isKey(byRecord, key), indices = byRecord(key); end
            byRecord(key) = [indices; k, j];
        end
    end

    files = dir(fullfile(folder, '*_daughters.mat'));
    for k = 1:numel(files)
        path = fullfile(files(k).folder, files(k).name);
        relative = RelativePath(path, p2Root);
        try
            record = load(path, 'status', 'parent', 'continuum', 'options', 'rays', 'crossings');
            [pairFailures, recordLines] = CheckPairs(record, relative, rays, rayFiles, groups, set.name);
            crossingLines = [crossingLines; recordLines]; %#ok<AGROW>
            if ~strcmp(record.status, 'done'), continue; end
            references = zeros(0, 2);
            if isKey(byRecord, relative)
                references = byRecord(relative);
                remove(byRecord, relative);
            end
            entryIndex = zeros(size(references, 1), 1);
            for j = 1:size(references, 1)
                row = references(j, 1);
                ref = rays(row).references(references(j, 2));
                index = ref.ray;
                validIndex = isscalar(index) && isfinite(index) && index == fix(index) && ...
                    index >= 1 && index <= numel(record.rays);
                if ~validIndex
                    failures(end+1, 1) = sprintf('FAIL invalid ray index in the reference to %s.', relative); %#ok<AGROW>
                    continue;
                end
                entryIndex(j) = index;
                old = record.rays(index);
                crossing = record.crossings(old.crossing);
                if ~strcmp(rays(row).ray, old.file) || ref.crossing ~= old.crossing || ...
                        ~strcmp(ref.status, old.status) || ~strcmp(ref.parent, record.parent) || ...
                        ~strcmp(ref.continuum, record.continuum) || ...
                        ~isequal(ref.columns, crossing.columns) || ...
                        ~isequaln(ref.kernel_dimension, crossing.kernel_dimension)
                    failures(end+1, 1) = sprintf('FAIL provenance differs for %s ray entry %d.', relative, index); %#ok<AGROW>
                end
            end
            for j = 1:numel(record.rays)
                indices = find(entryIndex == j);
                old = record.rays(j);
                if numel(indices) ~= 1
                    failures(end+1, 1) = sprintf('FAIL %s ray entry %d has %d references.', ...
                        relative, j, numel(indices)); %#ok<AGROW>
                    continue;
                end
                row = rays(references(indices, 1));
                entries(end+1, :) = [string(old.status), string(row.status)]; %#ok<AGROW>
                if strcmp(old.status, 'certified') && (~strcmp(row.status, 'certified') || ...
                        ~SameFamily(old.match, row.match, p2Root, families))
                    failures(end+1, 1) = sprintf( ...
                        'FAIL 5a certification %s ray entry %d | %s -> %s | %s -> %s.', ...
                        relative, j, old.status, row.status, ShowFile(old.match), ShowFile(row.match)); %#ok<AGROW>
                end
            end
            failures = [failures; pairFailures]; %#ok<AGROW>
        catch ME
            failures(end+1, 1) = "FAIL checking Phase 5a record " + string(relative) + ...
                " | " + PortableMessage(ME.message, p2Root); %#ok<AGROW>
        end
    end
    extra = keys(byRecord);
    for k = 1:numel(extra)
        failures(end+1, 1) = "FAIL references to absent or unfinished Phase 5a record " + string(extra{k}); %#ok<AGROW>
    end
    entryTable = table(entries(:, 1), entries(:, 2), 'VariableNames', {'status_5a', 'status_5b'});
    [transitions, ~, pairIndex] = unique(entryTable);
    transitions.count = zeros(height(transitions), 1);
    if ~isempty(pairIndex), transitions.count = accumarray(pairIndex, 1); end
end

function [failures, lines] = CheckPairs(record, recordFile, rays, rayFiles, groups, setName)
    failures = strings(0, 1);
    lines = strings(numel(record.crossings), 1);
    if isempty(lines), return; end
    tolerance = 1e-3;
    if isfield(record, 'options') && isstruct(record.options) && isfield(record.options, 'MatchTolerance')
        tolerance = record.options.MatchTolerance;
    end
    oldRays = record.rays;
    crossingIndices = zeros(1, 0);
    files = strings(1, 0);
    if ~isempty(oldRays)
        crossingIndices = [oldRays.crossing];
        files = string({oldRays.file});
    end
    [hasRow, row] = ismember(files, rayFiles);
    groupByEntry = zeros(size(row));
    exempt = false(size(row));
    groupByEntry(hasRow) = [rays(row(hasRow)).group];
    exempt(hasRow) = ismember(string([rays(row(hasRow)).status]), ["undecided", "missing"]);
    groupIds = [groups.id];
    parent = CrossingBranchLabel(record.parent, setName);
    done = strcmp(record.status, 'done');

    for crossing = 1:numel(record.crossings)
        indices = find(crossingIndices == crossing);
        ids = unique(groupByEntry(indices(hasRow(indices))));
        descriptions = strings(1, numel(ids));
        for k = 1:numel(ids)
            g = find(groupIds == ids(k), 1);
            if isempty(g)
                descriptions(k) = sprintf('%d (unavailable)', ids(k));
            else
                detail = groups(g).status;
                match = CrossingBranchLabel(groups(g).match, setName);
                if strlength(match) > 0, detail = detail + " " + match; end
                descriptions(k) = sprintf('%d (%s)', ids(k), detail);
            end
        end
        columns = strjoin(string(record.crossings(crossing).columns(:).'), "-");
        lines(crossing) = sprintf('  %s %s #%d | %d rays | groups %s', parent, columns, ...
            crossing, numel(indices), ShowFile(strjoin(descriptions, ", ")));
        if ~done, continue; end

        for k = 1:numel(indices)
            j = indices(k);
            old = oldRays(j);
            % A new ray records an in-tolerance distance only when it joined an earlier group.
            if ~strcmp(old.status, 'new') || strlength(string(old.match)) ~= 0 || ...
                    ~(old.median_distance <= tolerance) || ~hasRow(j) || exempt(j)
                continue;
            end
            earlier = indices(1:k-1);
            earlier = earlier(files(earlier) ~= "" & files(earlier) ~= files(j));
            sameGroup = any(hasRow(earlier) & groupByEntry(earlier) == groupByEntry(j));
            allExempt = ~isempty(earlier) && all(exempt(earlier));
            if ~(sameGroup || allExempt)
                failures(end+1, 1) = sprintf(['FAIL %s crossing %d | 5a grouped ray entry %d (%s) ' ...
                    'has no earlier distinct-file ray in 5b group %d.'], ...
                    recordFile, crossing, j, ShowFile(files(j)), groupByEntry(j)); %#ok<AGROW>
            end
        end
    end
end

function label = CrossingBranchLabel(file, setName)
    [~, stem] = fileparts(file);
    label = replace(string(stem), "_" + string(setName), "");
end

function failures = CheckHandCases(prefix, setName, rays)
    failures = strings(0, 1);
    suffix = string(setName) + ".mat";
    ray = prefix + "/S0/_Rays/PC-W_" + suffix;
    expected = [prefix + "/S1/PC_" + suffix, prefix + "/S1/TR_" + suffix];
    switch setName
        case {'10_20_0p85_ll0p65', '10_20_0p85_ll0p7'}
            duplicate = prefix + "/S0/_Rays/PC-W_" + string(setName) + "_dup2.mat";
            failures = [CheckHandRay(duplicate, "certified", expected, rays); ...
                CheckHandRay(ray, "new", strings(0, 1), rays)];
        case '10_20_1_ll0p8'
            failures = CheckHandRay(ray, "new", strings(0, 1), rays);
        case '10_20_2'
            failures = CheckHandRay(ray, "certified", expected, rays);
    end
end

function failures = CheckHandRay(file, status, matches, rays)
    failures = strings(0, 1);
    row = find(file == string([rays.ray]));
    if numel(row) ~= 1
        failures(end+1, 1) = "FAIL hand check expected exactly one row for " + file;
    elseif ~strcmp(rays(row).status, status) || ...
            (~isempty(matches) && ~ismember(string(rays(row).match), matches))
        expected = status;
        if ~isempty(matches), expected = expected + " on " + strjoin(matches, " or "); end
        failures(end+1, 1) = sprintf('FAIL hand check %s | expected %s, found %s on %s.', ...
            file, expected, rays(row).status, ShowFile(rays(row).match));
    end
end

function [failures, signatures] = CheckCache(set, prefix, p2Root, known, families)
    failures = strings(0, 1);
    signatures = containers.Map('KeyType', 'char', 'ValueType', 'any');
    folder = fullfile(set.folder, '_logs', 'signatures');
    files = dir(fullfile(folder, '*.mat'));
    for k = 1:numel(files)
        path = fullfile(files(k).folder, files(k).name);
        relative = RelativePath(path, p2Root);
        try
            cached = load(path, 'source', 'bytes', 'datenum', 'signature', 'created');
            assert(all(isfield(cached, {'source', 'bytes', 'datenum', 'signature', 'created'})), ...
                'Expected source, bytes, datenum, signature and created.');
            source = char(cached.source);
            assert(~isempty(source) && strcmp(relative, CachePath(prefix, source)), ...
                'The source path and cache file name disagree.');
            sourceFile = fullfile(p2Root, source);
            stamp = dir(sourceFile);
            assert(isscalar(stamp) && ~stamp.isdir && stamp.bytes == cached.bytes && ...
                stamp.datenum == cached.datenum, 'The source is missing or its file stamp changed.');
            stored = load(sourceFile, 'results');
            assert(isfield(stored, 'results') && IsResults(stored.results, set.P), ...
                'Expected nonempty 29-row results for this parameter set.');
            n = size(stored.results, 2);
            assert(isequal(size(cached.signature), [24 n]), 'The cache signature dimensions disagree.');
            columns = unique([1 floor((n + 1)/2) n]);
            probe = SpeedSignature(stored.results(:, columns));
            actual = cached.signature(:, columns);
            equal = (isnan(actual) & isnan(probe)) | ...
                (isfinite(actual) & isfinite(probe) & abs(actual - probe) <= 1e-12);
            assert(all(equal(:)), 'First, middle or last signature column differs by more than 1e-12.');
            assert(~isKey(signatures, source), 'More than one cache file names this source.');
            signatures(source) = cached.signature;
        catch ME
            failures(end+1, 1) = "FAIL cache " + string(relative) + ...
                " | " + PortableMessage(ME.message, p2Root); %#ok<AGROW>
        end
    end
    for k = 1:numel(known)
        item = known(k);
        if item.skipped, continue; end
        if ~isKey(signatures, char(item.file)) || ~strcmp(item.cache, CachePath(prefix, item.file))
            failures(end+1, 1) = "FAIL missing or invalid registered cache for " + string(item.file); %#ok<AGROW>
        end
        stamp = dir(fullfile(p2Root, item.file));
        if ~isscalar(stamp) || stamp.isdir || stamp.bytes ~= item.bytes || stamp.datenum ~= item.datenum
            failures(end+1, 1) = "FAIL source file stamp for " + string(item.file); %#ok<AGROW>
        end
        if strcmp(item.kind, 'branch') && ...
                ~strcmp(item.family, BranchFamily(item.file, p2Root, families))
            failures(end+1, 1) = "FAIL branch family recorded for " + string(item.file); %#ok<AGROW>
        end
    end
end

function yes = IsResults(results, parameters)
    yes = isnumeric(results) && isreal(results) && ismatrix(results) && ...
        size(results, 1) == 29 && size(results, 2) > 0 && ...
        all(abs(results(23:29, :) - parameters(:)) <= 1e-9, 'all');
end

function path = CachePath(prefix, source)
    path = prefix + "/_logs/signatures/" + replace(string(source), "/", "__") + ".mat";
end

function failures = CheckRules(output, signatures, p2Root, families)
    failures = strings(0, 1);
    options = output.options;
    thresholds = {'parameter_tolerance', 'match_tolerance', 'travel_tolerance', ...
        'min_valid_columns', 'in_place_tolerance'};
    values = {1e-9, 1e-3, 0.01, 3, 1e-6};
    if ~all(isfield(options, thresholds)) || ...
            ~all(cellfun(@(key, value) isequal(options.(key), value), thresholds, values))
        failures(end+1, 1) = "FAIL stored thresholds disagree with the Phase 5b.1 rules.";
    end
    rays = output.rays;
    expectedStatuses = strings(1, numel(rays));
    for k = 1:numel(rays)
        ray = rays(k);
        file = string(ray.ray);
        if strlength(file) == 0 || ~isfile(fullfile(p2Root, file))
            expectedStatuses(k) = "missing";
        elseif ~(ray.travel >= 0.01) || ray.valid_columns < 3
            expectedStatuses(k) = "undecided";
        elseif ray.median_distance > 1e-3
            expectedStatuses(k) = "new";
        elseif SameFamily(ray.parent, ray.match, p2Root, families)
            expectedStatuses(k) = "parent";
        else
            expectedStatuses(k) = "certified";
        end
        if ~strcmp(ray.status, expectedStatuses(k))
            failures(end+1, 1) = sprintf('FAIL ray status %s | stored %s, expected %s.', ...
                ShowFile(file), ray.status, expectedStatuses(k)); %#ok<AGROW>
        end
        if ~isempty(ray.signatures)
            original = ray.signatures{1};
            count = nnz(all(isfinite(original), 1));
            if count ~= ray.valid_columns
                failures(end+1, 1) = "FAIL valid signature column count for " + ShowFile(file); %#ok<AGROW>
            end
            if ~isempty(original)
                travel = norm(original(:, end) - ray.critical_signature);
                if ~EqualNumber(travel, ray.travel)
                    failures(end+1, 1) = "FAIL endpoint-to-critical travel for " + ShowFile(file); %#ok<AGROW>
                end
            end
        end
    end

    ids = [output.groups.id];
    if any(ids < 1 | ~isfinite(ids) | ids ~= fix(ids)) || numel(unique(ids)) ~= numel(ids)
        failures(end+1, 1) = "FAIL group IDs must be unique positive integers.";
    end
    assignments = zeros(1, numel(rays));
    for k = 1:numel(output.groups)
        group = output.groups(k);
        indices = group.members;
        if isempty(indices) || any(indices < 1 | indices > numel(rays) | ...
                ~isfinite(indices) | indices ~= fix(indices)) || numel(unique(indices)) ~= numel(indices)
            failures(end+1, 1) = sprintf('FAIL invalid member indices for group %g.', group.id); %#ok<AGROW>
            continue;
        end
        assignments(indices) = assignments(indices) + 1;
        [~, order] = sort([rays(indices).ray]);
        indices = indices(order);
        members = rays(indices);
        statuses = expectedStatuses(indices);
        if numel(indices) > 1 && any(ismember(statuses, ["undecided", "missing"]))
            failures(end+1, 1) = sprintf('FAIL group %d includes an undecided or missing ray that must stand alone.', ...
                group.id); %#ok<AGROW>
        end
        [status, class, action, seed, best] = GroupRules(members, statuses, p2Root, families);
        if seed ~= 0, seed = indices(seed); end
        if best ~= 0
            nearest = rays(indices(best));
            match = BranchFamily(nearest.match, p2Root, families);
            if ~strcmp(group.match, match) || ~strcmp(group.match_file, nearest.match) || ...
                    ~strcmp(group.image, nearest.image) || ...
                    ~EqualNumber(group.median_distance, nearest.median_distance)
                failures(end+1, 1) = sprintf('FAIL representative match of group %d.', group.id); %#ok<AGROW>
            end
            best = indices(best);
        elseif strlength(string(group.match)) > 0 || strlength(string(group.match_file)) > 0 || ...
                strlength(string(group.image)) > 0 || ~EqualNumber(group.median_distance, Inf)
            failures(end+1, 1) = sprintf('FAIL group %d records a match with no finite member match.', group.id); %#ok<AGROW>
        end
        if ~strcmp(group.status, status) || ~strcmp(group.class, class) || ...
                ~strcmp(group.action, action) || group.seed ~= seed || group.best_member ~= best
            failures(end+1, 1) = sprintf( ...
                'FAIL group %d rules | expected %s, %s, %s, seed row %d, representative row %d.', ...
                group.id, status, class, action, seed, best); %#ok<AGROW>
        end
        if any([members.group] ~= group.id) || any([members.group_status] ~= group.status) || ...
                any([members.action] ~= group.action) || ...
                any([members.reason] ~= group.reason) || strlength(group.reason) == 0 || ...
                any([members.seed] ~= (reshape(indices, 1, []) == group.seed))
            failures(end+1, 1) = sprintf('FAIL group %d and the ray rows disagree.', group.id); %#ok<AGROW>
        end
        % Audit the selected seed against its own best branch, or its own
        % nearest branch when the action is continue or extend.
        if group.seed ~= 0 && ismember(group.seed, indices)
            failures = [failures; CheckSeed(group.id, rays(group.seed), signatures)]; %#ok<AGROW>
        end
    end
    if any(assignments ~= 1)
        failures(end+1, 1) = "FAIL each ray row must belong to exactly one MAT group.";
    end
end

function [status, class, action, seed, best] = GroupRules(members, statuses, p2Root, families)
    status = "conflict";
    if all(statuses == "certified")
        names = strings(1, numel(members));
        for k = 1:numel(members)
            names(k) = BranchFamily(members(k).match, p2Root, families);
        end
        if strlength(names(1)) > 0 && all(names == names(1)), status = "certified"; end
    elseif all(statuses == "parent")
        status = "parent";
    elseif all(statuses == "new")
        status = "new";
    elseif isscalar(statuses) && ismember(statuses, ["undecided", "missing"])
        status = statuses(1);
    end
    classes = [members.class];
    class = classes(1);
    if ~all(classes == class), class = "mixed"; end

    action = "list";
    symOrCouplet = ismember(class, ["symmetrical", "couplet"]);
    if class == "mixed" || ismember(status, ["conflict", "missing"])
        action = "check";
    elseif ismember(status, ["certified", "parent"])
        action = "none";
    elseif status == "new"
        if symOrCouplet || (class == "asymmetrical" && AllS1(members))
            action = "continue";
        end
    elseif status == "undecided" && symOrCouplet
        action = "extend";
    end

    seed = 0;
    if ismember(action, ["continue", "extend"])
        travel = [members.travel];
        travel(isnan(travel)) = -Inf;
        [~, seed] = max(travel);
    end
    distances = [members.median_distance];
    distances(~isfinite(distances) | strlength([members.match]) == 0) = Inf;
    [distance, best] = min(distances);
    if isinf(distance), best = 0; end
end

function yes = AllS1(members)
    yes = true;
    for k = 1:numel(members)
        refs = members(k).references;
        if any([refs.continuum] ~= "S1")
            yes = false;
            return;
        end
    end
end

function failures = CheckSeed(id, seed, signatures)
    failures = strings(0, 1);
    file = char(seed.match);
    if isempty(file)
        if ~EqualNumber(seed.median_distance, Inf) || strlength(string(seed.image)) > 0
            failures(end+1, 1) = sprintf('FAIL group %d seed has a distance or image without a matching file.', id);
        end
        return;
    end
    if ~isKey(signatures, file)
        failures(end+1, 1) = sprintf('FAIL group %d seed cannot be compared to %s.', id, file);
        return;
    end
    labels = RayImageLabels();
    [distance, image] = MedianDistance(seed.signatures, BranchPolyline(signatures(file)));
    if ~EqualNumber(seed.median_distance, distance) || image == 0 || ~strcmp(seed.image, labels{image})
        failures(end+1, 1) = sprintf( ...
            'FAIL group %d seed distance or image on %s | stored %.17g, recomputed %.17g.', ...
            id, file, seed.median_distance, distance);
    end
end

function yes = SameFamily(first, second, p2Root, families)
    yes = strlength(string(first)) > 0 && strlength(string(second)) > 0 && ...
        strcmp(BranchFamily(first, p2Root, families), BranchFamily(second, p2Root, families));
end

function family = BranchFamily(file, p2Root, families)
    file = char(file);
    family = file;
    if isempty(file), return; end
    if isKey(families, file)
        family = families(file);
        return;
    end
    path = fullfile(p2Root, file);
    if isfile(path) && ~isempty(whos('-file', path, 'derived_from'))
        data = load(path, 'derived_from');
        leaf = replace(string(data.derived_from), "\", "/");
        if isscalar(leaf) && strlength(leaf) > 0 && ~contains(leaf, "/")
            family = strrep(fullfile(fileparts(file), char(leaf)), '\', '/');
        end
    end
    % Map assignments update the branch metadata cache shared by callers.
    families(file) = family; %#ok<NASGU>
end

function yes = EqualNumber(a, b)
    yes = isequaln(a, b) || (isfinite(a) && isfinite(b) && abs(a - b) <= 1e-12);
end

% These local functions mirror BranchDaughters_Quadruped_v2. SpeedSignature
% already converted its inputs to the metric, including the speed row.
function labels = RayImageLabels()
    labels = {'identity', 'hind swap', 'fore swap', 'hind and fore swaps', ...
        'mirror', 'mirror of hind swap', 'mirror of fore swap', 'mirror of hind and fore swaps'};
end

function curve = BranchPolyline(signature)
    valid = all(isfinite(signature), 1);
    segments = valid(1:end-1) & valid(2:end);
    a = find(segments);
    step = signature(:, a+1) - signature(:, a);
    curve = struct('vertices', signature(:, valid), 'start', signature(:, a), ...
        'step', step, 'length_squared', max(sum(step.^2, 1), realmin));
end

function [best, image] = MedianDistance(queries, curve)
    best = Inf;
    image = 0;
    if isempty(curve.vertices), return; end
    for k = 1:numel(queries)
        query = queries{k};
        query = query(:, all(isfinite(query), 1));
        if isempty(query), continue; end
        distance = median(PolylineDistances(query, curve));
        if distance < best
            best = distance;
            image = k;
        end
    end
end

function distances = PolylineDistances(queries, curve)
    distances = inf(1, size(queries, 2));
    for k = 1:numel(distances)
        distance = min(vecnorm(queries(:, k) - curve.vertices));
        if ~isempty(curve.start)
            offset = queries(:, k) - curve.start;
            t = min(max(sum(offset .* curve.step, 1) ./ curve.length_squared, 0), 1);
            distance = min(distance, min(vecnorm(offset - curve.step .* t)));
        end
        distances(k) = distance;
    end
end

function counts = StatusCounts(rowStatuses, groupStatuses, groupActions, rowActions)
    statuses = ["certified"; "parent"; "new"; "undecided"; "missing"];
    actions = ["none"; "continue"; "extend"; "list"; "check"];
    counts = struct('row_status', CountValues(statuses, rowStatuses, 'status'), ...
        'group_status', CountValues([statuses; "conflict"], groupStatuses, 'status'), ...
        'action', CountValues(actions, groupActions, 'action'), ...
        'row_action', CountValues(actions, rowActions, 'action'));
end

function output = CountValues(categories, values, name)
    count = sum(categories == reshape(values, 1, []), 2);
    output = table(categories, count, 'VariableNames', {name, 'count'});
end

function rows = GroupTable(rays, groups)
    rows = table('Size', [numel(groups) 17], ...
        'VariableTypes', {'double', 'string', 'string', 'string', 'string', ...
            'double', 'double', 'double', 'string', 'string', 'string', ...
            'string', 'string', 'double', 'string', 'double', 'string'}, ...
        'VariableNames', {'id', 'status', 'action', 'class', 'labels', 'speed_min', ...
            'speed_max', 'max_travel', 'members', 'seed', 'match', 'match_file', ...
            'image', 'median_distance', 'asym_ray', 'asym_ray_distance', 'reason'});
    for k = 1:numel(groups)
        g = groups(k);
        members = rays(g.members);
        labels = split(strjoin([members.labels], " / "), " / ");
        labels = strjoin(unique(labels(strlength(labels) > 0), 'stable'), " / ");
        seed = "";
        if g.seed ~= 0, seed = string(rays(g.seed).ray); end
        asymRay = "";
        asymDistance = Inf;
        candidates = find([members.asym_ray_match]);
        if ~isempty(candidates)
            [asymDistance, index] = min([members(candidates).asym_ray_distance]);
            asymRay = string(members(candidates(index)).asym_ray);
        end
        rows(k, :) = {g.id, string(g.status), string(g.action), string(g.class), labels, ...
            FiniteExtreme([members.speed_min], @min), FiniteExtreme([members.speed_max], @max), ...
            FiniteExtreme([members.travel], @max), strjoin([members.ray], '; '), ...
            seed, string(g.match), string(g.match_file), string(g.image), g.median_distance, ...
            asymRay, asymDistance, string(g.reason)};
    end
end

function value = FiniteExtreme(values, extreme)
    values = values(isfinite(values));
    value = NaN;
    if ~isempty(values), value = extreme(values); end
end

function lines = ReportLines(summary)
    counts = summary.counts;
    lines = [CountLine('Ray status', counts.row_status); CountLine('Group status', counts.group_status); ...
        CountLine('Group action', counts.action); CountLine('Ray action', counts.row_action); "Groups"];
    groups = summary.groups;
    if isempty(groups), lines(end+1, 1) = "  (none)"; end
    for k = 1:height(groups)
        g = groups(k, :);
        relation = "match";
        if ismember(g.status, ["new", "undecided", "missing", "conflict"]), relation = "nearest"; end
        lines(end+1, 1) = sprintf( ...
            '  %d | %s | %s | %s | %s | mean speed [%.9g, %.9g] | max travel %.9g', ...
            g.id, g.status, g.action, g.class, g.labels, g.speed_min, g.speed_max, g.max_travel); %#ok<AGROW>
        lines(end+1, 1) = sprintf( ...
            '    members %s | seed %s | %s %s | file %s | image %s | d %.12g | %s', ...
            ShowFile(g.members), ShowFile(g.seed), relation, ShowFile(g.match), ...
            ShowFile(g.match_file), g.image, g.median_distance, g.reason); %#ok<AGROW>
        if strlength(g.asym_ray) > 0
            lines(end+1, 1) = sprintf('    asymmetrical ray %s | d %.12g', ...
                g.asym_ray, g.asym_ray_distance); %#ok<AGROW>
        end
    end
    lines(end+1, 1) = "5a -> 5b status transitions";
    changes = summary.transitions;
    if isempty(changes), lines(end+1, 1) = "  (none)"; end
    for k = 1:height(changes)
        lines(end+1, 1) = sprintf('  %s -> %s | %d', ...
            changes.status_5a(k), changes.status_5b(k), changes.count(k)); %#ok<AGROW>
    end
    lines(end+1, 1) = "Groups with action check";
    if height(groups) == 0, lines(end+1, 1) = "  (none)"; return; end
    check = find(groups.action == "check");
    if isempty(check), lines(end+1, 1) = "  (none)"; end
    for k = reshape(check, 1, [])
        lines(end+1, 1) = sprintf('  %d | %s | %s', ...
            groups.id(k), groups.reason(k), ShowFile(groups.members(k))); %#ok<AGROW>
    end
end

function line = CountLine(label, counts)
    categories = counts{:, 1};
    line = string(label) + " | " + strjoin(categories + "=" + string(counts.count), ", ");
end

function file = ShowFile(file)
    file = string(file);
    if strlength(file) == 0, file = "(none)"; end
end

function path = RelativePath(path, p2Root)
    path = strrep(char(path), '\', '/');
    prefix = [strrep(p2Root, '\', '/') '/'];
    if startsWith(path, prefix), path = path(numel(prefix)+1:end); end
end

function message = PortableMessage(message, p2Root)
    message = strrep(char(message), [p2Root filesep], '');
    message = strrep(message, p2Root, '.');
    message = string(regexprep(message, ...
        '(?<![\w./\\-])(?:[A-Za-z]:[\\/]|[/\\]{2}|/(?![/\\]))[^\s''"<>|;,()\[\]]+', ...
        '<external path>'));
end

function WriteReport(file, reportText, p2Root)
    destination = java.io.File(file);
    root = java.io.File(p2Root);
    path = RelativePath(destination.getCanonicalPath(), char(root.getCanonicalPath()));
    protected = ['^1_Symmetrical_Gaits/[^/]+/(?:(?:S[01]/|_logs/).*\.mat$|' ...
        'symmetrical_(?:ray_groups|daughter_edges)\.csv$)'];
    assert(~startsWith(path, '2_Asymmetrical_Gaits/') && isempty(regexpi(path, protected, 'once')), ...
        'CheckRayGroups:ReadOnlyData', 'The report destination is reserved for study data.');
    folder = fileparts(file);
    if isempty(folder), folder = pwd; end
    temporary = [tempname(folder) '.tmp'];
    removeTemporary = onCleanup(@() DeleteTemporaryFile(temporary));
    [fid, message] = fopen(temporary, 'wt');
    assert(fid ~= -1, 'CheckRayGroups:OpenReport', ...
        'Could not open report. %s', PortableMessage(message, p2Root));
    closeFile = onCleanup(@() fclose(fid));
    fprintf(fid, '%s\n', reportText);
    clear closeFile
    [ok, message] = movefile(temporary, file, 'f');
    assert(ok, 'CheckRayGroups:PublishReport', ...
        'Could not publish report. %s', PortableMessage(message, p2Root));
end

function DeleteTemporaryFile(file)
    if isfile(file), delete(file); end
end
