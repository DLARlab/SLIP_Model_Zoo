function [pass, summary] = CheckDaughterBranches(setNames, outFile)
%CHECKDAUGHTERBRANCHES Verify the Phase 5b.2 daughter branches (VS5b.2).
%   [PASS, SUMMARY] = CheckDaughterBranches() checks all four sets.
%   CheckDaughterBranches(SETNAMES, OUTFILE) selects sets and optionally
%   saves the printed report. Paths are relative to the P2 root.
%   Run from SLIP_Quadruped with Sym_Build and the shared tools on the path.

    sets = SymSets();
    root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    if nargin >= 1 && ~isempty(setNames)
        setNames = string(setNames);
        [found, index] = ismember(setNames, string({sets.name}));
        assert(all(found(:)), 'CheckDaughterBranches:UnknownSet', ...
            'Unknown symmetrical set(s) %s.', strjoin(setNames(~found), ', '));
        sets = sets(unique(index(:).', 'stable'));
    end

    lines = "CheckDaughterBranches (VS5b.2)";
    for k = 1:numel(sets)
        [summary(k), setLines] = CheckSet(sets(k), root); %#ok<AGROW>
        lines = [lines; ""; setLines]; %#ok<AGROW>
    end
    pass = all([summary.pass]);
    lines(end+1, 1) = sprintf('All checks pass %d', pass);
    reportText = strjoin(lines, newline);
    fprintf('%s\n', reportText);
    if nargin >= 2 && ~isempty(outFile)
        outFile = string(outFile);
        assert(isscalar(outFile) && ~ismissing(outFile), 'CheckDaughterBranches:ReportFile', ...
            'The report destination must be one file name.');
        if strlength(outFile) > 0
            WriteReport(outFile, reportText, root);
        end
    end
end

function [summary, lines] = CheckSet(set, root)
    prefix = "1_Symmetrical_Gaits/" + string(set.name);
    csvFile = prefix + "/symmetrical_daughter_branches.csv";
    groupFile = prefix + "/_logs/ray_groups_" + string(set.name) + ".mat";
    buildFile = prefix + "/_logs/daughter_branches_" + string(set.name) + ".mat";
    failures = strings(0, 1);
    details = strings(0, 1);
    rows = table();
    loadedKnown = false;
    try
        rows = ReadRows(root, csvFile);
        output = load(fullfile(root, groupFile), 'groups', 'rays');
        build = load(fullfile(root, buildFile), 'processing_order');
        order = build.processing_order(:);
        assert(isnumeric(order) && isreal(order) && all(isfinite(order)) && ...
            numel(unique(order)) == numel(order), 'CheckDaughterBranches:ProcessingOrder', ...
            'Invalid processing_order in %s.', buildFile);

        groups = output.groups;
        active = ismember(string({groups.action}), ["continue", "extend"]);
        expected = [groups(active).id];
        unexpected = rows.group(~ismember(rows.group, expected));
        for id = reshape(unique(unexpected), 1, [])
            failures(end+1, 1) = sprintf('FAIL unexpected row for group %.9g', id); %#ok<AGROW>
        end
        for g = find(active)
            group = groups(g);
            matches = find(rows.group == group.id);
            if numel(matches) ~= 1
                failures(end+1, 1) = sprintf('FAIL group %d | expected one row, found %d', ...
                    group.id, numel(matches)); %#ok<AGROW>
                continue;
            end
            try
                row = rows(matches, :);
                assert(row.build_version == "5b2-r3", ...
                    'CheckDaughterBranches:StaleBuild', 'stale build');
                assert(row.set == string(set.name), 'CheckDaughterBranches:WrongSet', ...
                    'CSV row names a different parameter set.');
                seed = output.rays(group.seed);
                assert(row.seed_ray == string(seed.ray), ...
                    'CheckDaughterBranches:WrongSeed', 'CSV seed ray differs from 5b.1.');
                assert(row.status ~= "failed", 'CheckDaughterBranches:BuildFailed', ...
                    'Build failed. %s', row.message);
                position = find(order == group.id, 1);
                assert(~isempty(position), 'CheckDaughterBranches:MissingOrder', ...
                    'Successful group is missing from processing_order.');
                seedResults = ReadResults(root, seed.ray, set.P);
                assert(size(seedResults, 2) >= 2, 'CheckDaughterBranches:ShortSeed', ...
                    'Expected at least two columns in %s.', seed.ray);
                seedQueries = ImageSignatures(seedResults);
                switch row.status
                    case "contained"
                        CheckContained(root, set, row, order(1:position-1), seedQueries);
                    case "follows"
                        [groupFailures, groupDetails] = CheckFollows(root, set, prefix, row, seed, seedQueries);
                        failures = [failures; "FAIL group " + group.id + " | " + groupFailures]; %#ok<AGROW>
                        details = [details; groupDetails]; %#ok<AGROW>
                    case "built"
                        if ~loadedKnown
                            [known, curves] = LoadCheckKnown(root, set);
                            loadedKnown = true;
                        end
                        [groupFailures, groupDetails] = CheckBuilt( ...
                            root, set, row, seed, seedQueries, known, curves, order(1:position-1));
                        failures = [failures; "FAIL group " + group.id + " | " + groupFailures]; %#ok<AGROW>
                        details = [details; groupDetails]; %#ok<AGROW>
                    otherwise
                        error('CheckDaughterBranches:UnknownStatus', 'Unexpected status %s.', row.status);
                end
            catch ME
                failures(end+1, 1) = "FAIL group " + group.id + " | " + ...
                    PortableMessage(ME.message, root); %#ok<AGROW>
            end
        end
    catch ME
        failures(end+1, 1) = "FAIL " + PortableMessage(ME.message, root);
    end
    pass = isempty(failures);
    summary = struct('set', set.name, 'pass', pass, 'groups', rows, 'failures', failures);
    lines = ["Set " + set.name; ReportRows(rows, root); details; failures; ...
        string(sprintf('Set %s pass %d', set.name, pass))];
end

function T = ReadRows(root, file)
    path = fullfile(root, file);
    assert(isfile(path), 'CheckDaughterBranches:MissingCSV', 'Missing %s.', file);
    textFields = {'set', 'seed_ray', 'status', 'file', 'image_file', 'end_type', ...
        'landing_file', 'contained_in', 'label_runs', 'polish_rejected', 'message'};
    numberFields = {'group', 'columns', 'ray_columns', 'landing_column', 'landing_distance', ...
        'speed_min', 'speed_max', 'energy_min', 'energy_max', 'seconds'};
    options = detectImportOptions(path, 'Delimiter', ',', 'VariableNamingRule', 'preserve');
    assert(all(ismember([textFields, numberFields], options.VariableNames)), ...
        'CheckDaughterBranches:CSVFields', 'Missing required columns in %s.', file);
    options = setvartype(options, textFields, 'string');
    options = setvartype(options, numberFields, 'double');
    extraText = {'build_version', 'crossings_found', 'class_exits', 'junction', 'unconfirmed_closures'};
    present = ismember(extraText, options.VariableNames);
    if any(present)
        options = setvartype(options, extraText(present), 'string');
    end
    hasSeconds = ismember('continuation_seconds', options.VariableNames);
    if hasSeconds
        options = setvartype(options, 'continuation_seconds', 'double');
    end
    T = readtable(path, options);
    if ~hasSeconds
        T.continuation_seconds = NaN(height(T), 1);
    end
    for k = find(~present)
        T.(extraText{k}) = strings(height(T), 1);
    end
    textFields = [textFields, extraText];
    for k = 1:numel(textFields)
        name = textFields{k};
        values = T.(name);
        values(ismissing(values)) = "";
        T.(name) = values;
    end
end

function CheckContained(root, set, row, earlierGroups, seedQueries)
    record = ReadBranch(root, row.contained_in, set.P);
    assert(strcmp(record.build, 'BuildDaughterBranch') && strcmp(record.set, set.name) && ...
        isscalar(record.group) && ismember(record.group, earlierGroups), ...
        'CheckDaughterBranches:ContainedOrder', ...
        'Containing file %s does not belong to an earlier daughter group.', row.contained_in);
    distance = BestImage(seedQueries, BranchPolyline(SpeedSignature(record.results)));
    assert(distance <= 1e-3, 'CheckDaughterBranches:ContainedDistance', ...
        'Seed median distance to %s is %.9g (limit 1e-3).', row.contained_in, distance);
end

function [failures, details] = CheckFollows(root, set, prefix, row, seed, seedQueries)
    [~, seedStem] = fileparts(row.seed_ray);
    rawFile = prefix + "/_logs/daughters_5b/g" + row.group + "_" + seedStem + "_raw.mat";
    results = ReadResults(root, rawFile, set.P);
    assert(row.file == "" && row.image_file == "" && row.landing_column == size(results, 2), ...
        'CheckDaughterBranches:FollowsRecord', 'Invalid follows row for %s.', rawFile);
    assert(ismember(fileparts(row.landing_file), ComparisonFolders(set)), ...
        'CheckDaughterBranches:FollowsTarget', 'Followed file is outside the comparison branches.');
    target = ReadResults(root, row.landing_file, set.P);
    curve = BranchPolyline(SpeedSignature(target));
    [distances, seedDistances, startDistance] = EndDistances( ...
        results, seedQueries, size(seedQueries{1}, 2), curve, seed.critical_signature);
    maximum = max([distances, seedDistances]);
    assert(maximum <= 1e-3 && isfinite(startDistance) && startDistance >= 0.05, ...
        'CheckDaughterBranches:FollowsDistance', ...
        '%s | does not follow %s: maximum distance %.9g, end s %.9g', ...
        rawFile, row.landing_file, maximum, startDistance);
    failures = strings(0, 1);
    details = strings(0, 1);
    raw = load(InputPath(root, rawFile), 'seed_info');
    if isfield(raw, 'seed_info') && isfield(raw.seed_info, 'unconfirmed_closures') && ...
            ~isempty(raw.seed_info.unconfirmed_closures)
        trace = struct('results', results, 'end_type', row.end_type, ...
            'unconfirmed_closures', raw.seed_info.unconfirmed_closures);
        [failures, details] = CheckClosures(trace, rawFile, SpeedSignature(results));
    end
end

function [failures, details] = CheckBuilt(root, set, row, seed, seedQueries, known, curves, earlierGroups)
    computed = ReadBranch(root, row.file, set.P);
    assert(ValidProvenance(computed, set, row) && isempty(computed.derived_from), ...
        'CheckDaughterBranches:SourceIdentity', 'Invalid computed daughter provenance in %s.', row.file);
    [~, stem, extension] = fileparts(row.file);
    leaf = stem + extension;
    parts = BranchNameParts(leaf);
    folder = "1_Symmetrical_Gaits/" + string(set.name) + "/S" + string(double(~seed.in_place));
    assert(fileparts(row.file) == folder && parts.valid && ...
        ValidStem(stem, seed.label_end, set.name), 'CheckDaughterBranches:BranchName', ...
        'Unexpected computed branch name %s.', row.file);
    count = size(computed.results, 2);
    kept = row.ray_columns;
    assert(count == row.columns && kept >= 1 && kept == fix(kept) && ...
        kept <= min(count, size(seedQueries{1}, 2)) && kept == computed.ray_columns, ...
        'CheckDaughterBranches:ColumnCount', 'Invalid branch or seed column count in %s.', row.file);
    gaitClass = PolishClass(seed.label_end, seed.class);
    CheckCurrentRecord(computed, row.file);
    queries = ImageSignatures(computed.results);
    [failures, details] = CheckColumns(computed, row.file, set.P, gaitClass, queries{1});
    [closureFailures, closureDetails] = CheckClosures(computed, row.file, queries);
    failures = [failures; closureFailures];
    details = [details; closureDetails];
    rejections = "";
    if ~isempty(computed.polish_rejected)
        rejections = strjoin(string(computed.polish_rejected), " ");
        details(end+1, 1) = "  " + row.file + " | polish rejections " + ...
            string(mat2str(computed.polish_rejected));
    end
    if row.polish_rejected ~= rejections
        failures(end+1, 1) = row.file + " | polish rejection indices disagree with CSV";
    end

    curve = BranchPolyline(queries{1});
    seedDistance = BestImage(seedQueries, curve);
    if ~(seedDistance <= 1e-3)
        failures(end+1, 1) = sprintf('%s | seed median distance %.9g (limit 1e-3)', ...
            row.file, seedDistance);
    end

    pair = [row.file, row.image_file];
    failures = [failures; CheckEnd(root, set, row.file, computed, seed, seedQueries, kept, pair)];
    files = string([known.file]);
    earlier = ismember([known.owner], earlierGroups);
    if isfield(computed, 'reference_files')
        earlier = earlier & ismember(files, computed.reference_files);
    end
    reference = (isnan([known.owner]) | earlier) & ~ismember(files, pair);
    failures = [failures; CheckLandings(root, set, row.file, computed, seed, ...
        seedQueries, kept, queries, known(reference), curves(reference))];
    failures = [failures; CheckJunction(root, set, row.file, computed, seed, kept)];
    failures = [failures; CheckClassExits(root, set, row.file, computed, gaitClass)];
    if string(computed.end_type) ~= row.end_type
        failures(end+1, 1) = row.file + " | end type disagrees with CSV";
    end
    if ismember(row.end_type, ["landing", "follows known branch"])
        match = isstruct(computed.landing) && isscalar(computed.landing) && ...
            all(isfield(computed.landing, {'file', 'column', 'distance'})) && ...
            string(computed.landing.file) == row.landing_file && ...
            computed.landing.column == row.landing_column && ...
            abs(computed.landing.distance - row.landing_distance) <= 1e-12;
        if ~match
            failures(end+1, 1) = row.file + " | landing file, column or distance disagrees with CSV";
        end
    end

    imageClass = HindClass(gaitClass);
    expected = PrepareHindImage(computed.results, imageClass);
    if row.image_file == ""
        identityDistance = BestImage({SpeedSignature(expected)}, curve);
        if ~(identityDistance <= 1e-6) || strlength(row.message) == 0
            failures(end+1, 1) = sprintf('%s | skipped image distance %.9g (limit 1e-6) or missing reason', ...
                row.file, identityDistance);
        end
        details(end+1, 1) = "  " + row.file + " | image skipped | " + PortableMessage(row.message, root);
        return;
    end

    imageName = HindName(stem) + extension;
    parts = BranchNameParts(imageName);
    assert(row.image_file == folder + "/" + imageName && parts.valid, ...
        'CheckDaughterBranches:ImageName', 'Unexpected hind image name %s.', row.image_file);
    image = ReadBranch(root, row.image_file, set.P);
    assert(ValidProvenance(image, set, row) && strcmp(image.derived_from, leaf), ...
        'CheckDaughterBranches:ImageIdentity', 'Invalid derived_from or daughter provenance in %s.', ...
        row.image_file);
    CheckCurrentRecord(image, row.image_file);
    imageSignature = SpeedSignature(image.results);
    [imageFailures, imageDetails] = CheckColumns( ...
        image, row.image_file, set.P, imageClass, imageSignature);
    [imageClosureFailures, imageClosureDetails] = CheckClosures(image, row.image_file, imageSignature);
    failures = [failures; imageFailures];
    failures = [failures; imageClosureFailures];
    details = [details; imageDetails; imageClosureDetails];
    if ~isequaln(image.class_exits, computed.class_exits) || ...
            ~isequaln(image.crossings_found, computed.crossings_found) || ...
            ~isequaln(image.unconfirmed_closures, computed.unconfirmed_closures) || ...
            ~isequaln(image.junction, computed.junction) || ...
            ~isequaln(image.landing, computed.landing)
        failures(end+1, 1) = row.image_file + " | trace records disagree with computed branch";
    end
    [renamePass, renameLine] = CheckRename(row.image_file, image, expected);
    if ~renamePass
        failures(end+1, 1) = renameLine;
    end
    if ~isempty(image.polish_rejected)
        details(end+1, 1) = "  " + row.image_file + " | polish rejections " + ...
            string(mat2str(image.polish_rejected));
    end
    failures = [failures; CheckEnd(root, set, row.image_file, image, seed, seedQueries, kept, pair)];
    if ismember(row.end_type, ["landing", "follows known branch", "class exit", ...
            "branch switch", "junction", "closed", "unconfirmed closure"]) && ...
            ~strcmp(image.end_type, computed.end_type)
        failures(end+1, 1) = row.image_file + " | end type disagrees with computed branch";
    end
end

function [failures, details] = CheckColumns(record, file, P, gaitClass, signature)
    failures = strings(0, 1);
    details = strings(0, 1);
    R = record.results;
    residuals = Inf(1, size(R,2));
    for j = 1:size(R,2)
        residual = Quadrupedal_ZeroFun_v2(R(1:22,j), P(:), 'skipSolve');
        if numel(residual) == 22 && isreal(residual) && all(isfinite(residual(:)))
            residuals(j) = norm(residual(:), inf);
        end
    end
    [maximum, column] = max(residuals);
    if ~(maximum <= 1e-9)
        failures(end+1, 1) = sprintf('%s | residual %.9g at column %d (limit 1e-9)', ...
            file, maximum, column);
    end
    if ~strcmp(record.gait_class, gaitClass)
        failures(end+1, 1) = file + " | unexpected gait class";
    end
    rejected = reshape(record.polish_rejected, 1, []);
    assert(isnumeric(rejected) && isreal(rejected) && all(rejected == fix(rejected)) && ...
        all(rejected >= 1 & rejected <= size(R,2)), 'CheckDaughterBranches:PolishRejections', ...
        'Invalid polish rejection columns in %s.', file);
    if isempty(gaitClass)
        if ~isempty(rejected) || ~isempty(record.polish_info)
            failures(end+1, 1) = file + " | unexpected polish record for asymmetrical branch";
        end
    else
        actual = reshape(find(strcmp({record.polish_info.status}, 'rejected')), 1, []);
        if numel(record.polish_info) ~= size(R, 2) || ~isequal(rejected, actual)
            failures(end+1, 1) = file + " | polish rejection indices disagree with polish_info";
        end
        [~, info] = SymmetricPolish(R, gaitClass, struct('MaxIterations', 0));
        defects = [info.constraintAfter];
        limits = 1e-10 * ones(1, size(R, 2));
        defects(rejected) = [info(rejected).constraintBefore];
        limits(rejected) = 1e-6;
        column = find(~(defects <= limits), 1);
        if ~isempty(column)
            failures(end+1, 1) = sprintf('%s | class constraint %.9g at column %d (limit %.1g)', ...
                file, defects(column), column, limits(column));
        end
    end
    stateRatios = StepRatios(vecnorm(diff(R(1:13, :), 1, 2), inf, 1));
    signatureRatios = StepRatios(vecnorm(diff(signature, 1, 2), 2, 1));
    cosines = CornerCosines(signature);
    corners = cosines < 0.5;
    for column = find(corners)
        failures(end+1, 1) = sprintf('corner %s at column %d: cosine %.9g', ...
            file, column, cosines(column)); %#ok<AGROW>
    end
    for column = find(stateRatios > 20)
        if signatureRatios(column) <= 10
            details(end+1, 1) = sprintf( ...
                'chart break %s after column %d: state ratio %.9g, signature ratio %.9g', ...
                file, column, stateRatios(column), signatureRatios(column)); %#ok<AGROW>
        elseif signatureRatios(column) > 10 && ~any(corners(column:column+1))
            details(end+1, 1) = sprintf(['large step %s after column %d: state ratio %.9g, ' ...
                'signature ratio %.9g, cosines %.9g, %.9g'], file, column, ...
                stateRatios(column), signatureRatios(column), cosines(column:column+1)); %#ok<AGROW>
        end
    end
end

function [failures, details] = CheckClosures(record, file, queries)
    failures = strings(0, 1);
    details = strings(0, 1);
    count = size(record.results, 2);
    entries = record.unconfirmed_closures;
    endType = string(record.end_type);
    if endType == "unconfirmed closure" && ...
            (numel(entries) ~= 6 || entries(end).column ~= count)
        failures(end+1, 1) = file + " | unconfirmed closure end needs six entries with the last at the endpoint";
    end
    if isempty(entries) && endType ~= "closed", return; end
    if endType == "closed"
        closure = CheckClosureAt(record.results, queries, count);
        if ~(closure.distance <= 1e-3)
            failures(end+1, 1) = sprintf('unconfirmed closure %s: distance %.9g', ...
                file, closure.distance);
        end
    end
    for k = 1:numel(entries)
        column = entries(k).column;
        if ~(isfinite(column) && column >= 1 && column == fix(column))
            failures(end+1, 1) = sprintf('%s | invalid unconfirmed closure column %.9g', file, column); %#ok<AGROW>
            continue;
        end
        if column > count, continue; end
        closure = CheckClosureAt(record.results, queries, column);
        details(end+1, 1) = sprintf('unconfirmed closure %s at column %d: distance %.9g', ...
            file, column, closure.distance); %#ok<AGROW>
        if ~(closure.distance > 1e-3)
            failures(end+1, 1) = sprintf('%s | recorded unconfirmed closure at column %d has distance %.9g', ...
                file, column, closure.distance); %#ok<AGROW>
        end
    end
end

function closure = CheckClosureAt(results, queries, column)
    if ~iscell(queries)
        % For an image, reuse the identity signature and compute only the
        % additional signatures needed by this endpoint's closure test.
        queries = ClosureQueries(results, queries, column);
    end
    closure = ClosureDistance(queries, column);
end

function failures = CheckJunction(root, set, file, record, seed, kept)
    failures = strings(0, 1);
    count = size(record.results, 2);
    missed = FirstJunction(record.results, kept+1, count, seed.class, seed.in_place);
    if ~isempty(missed)
        failures(end+1, 1) = sprintf('%s | missed junction at column %d', file, missed.column);
    end
    if ~strcmp(record.end_type, 'junction'), return; end
    try
        junction = record.junction;
        assert(isstruct(junction) && isscalar(junction) && junction.column == count+1, ...
            'CheckDaughterBranches:JunctionCount', 'Expected to retain exactly the columns before the junction.');
        evidence = load(InputPath(root, junction.file), ...
            'results', 'junction_column', 'junction_index');
        j = evidence.junction_index;
        assert(evidence.junction_column == junction.column && ...
            isscalar(j) && j == fix(j) && j >= 1 && j <= size(evidence.results, 2), ...
            'CheckDaughterBranches:JunctionFile', 'Invalid junction metadata in %s.', junction.file);
        column = evidence.results(:, j);
        ValidateResults(column, junction.file, set.P);
        [isJunction, label] = JunctionColumn(column, seed.class, seed.in_place);
        assert(isJunction && strcmp(label, junction.label), ...
            'CheckDaughterBranches:JunctionEvidence', ...
            'Column %d in %s does not certify junction label %s.', ...
            junction.column, junction.file, junction.label);
    catch ME
        failures(end+1, 1) = file + " | " + PortableMessage(ME.message, root);
    end
end

function failures = CheckClassExits(root, set, file, record, gaitClass)
    failures = strings(0, 1);
    exits = record.class_exits;
    lastKind = "";
    for k = 1:numel(exits)
        exit = exits(k);
        kind = "class";
        if isfield(exit, 'kind'), kind = string(exit.kind); end
        lastKind = kind;
        try
            path = InputPath(root, exit.file);
            vars = whos('-file', path);
            required = {'results', 'exit_column', 'exit_index', 'gait_class'};
            assert(all(ismember(required, {vars.name})), ...
                'CheckDaughterBranches:ClassExitFile', 'Missing exit metadata in %s.', exit.file);
            fields = intersect([required, {'kind'}], {vars.name}, 'stable');
            evidence = load(path, fields{:});
            j = evidence.exit_index;
            assert(evidence.exit_column == exit.column && ...
                strcmp(evidence.gait_class, gaitClass) && isscalar(j) && j == fix(j) && ...
                j >= 1 && j <= size(evidence.results, 2), ...
                'CheckDaughterBranches:ClassExitFile', 'Invalid exit metadata in %s.', exit.file);
            if isfield(evidence, 'kind')
                assert(strcmp(evidence.kind, kind), 'CheckDaughterBranches:ExitKind', ...
                    'Exit kind disagrees with %s.', exit.file);
            end
            switch kind
                case "class"
                    assert(~isempty(gaitClass), 'CheckDaughterBranches:UnexpectedClassExit', ...
                        'Unexpected class exit for asymmetrical branch.');
                    column = evidence.results(:, j);
                    ValidateResults(column, exit.file, set.P);
                    defect = ClassDefect(column, gaitClass);
                    assert(defect > 1e-6, 'CheckDaughterBranches:ClassExitDefect', ...
                        'Class exit %s at column %d has defect %.9g (needs > 1e-6).', ...
                        exit.file, exit.column, defect);
                case "corner"
                    assert(j >= 3 && isfield(evidence, 'kind'), ...
                        'CheckDaughterBranches:CornerWitness', 'Missing corner witness in %s.', exit.file);
                    witness = evidence.results(:, j-2:j);
                    ValidateResults(witness, exit.file, set.P);
                    cosines = CornerCosines(SpeedSignature(witness));
                    assert(cosines(2) < 0.5, 'CheckDaughterBranches:CornerCosine', ...
                        'Corner %s at column %d has cosine %.9g (needs < 0.5).', ...
                        exit.file, exit.column-1, cosines(2));
                otherwise
                    error('CheckDaughterBranches:ExitKind', 'Invalid exit kind %s in %s.', kind, exit.file);
            end
        catch ME
            failures(end+1, 1) = file + " | " + PortableMessage(ME.message, root); %#ok<AGROW>
        end
    end
    if strcmp(record.end_type, 'class exit')
        defect = Inf;
        if ~isempty(gaitClass), defect = ClassDefect(record.results(:, end), gaitClass); end
        count = size(record.results, 2);
        timeStopped = startsWith(string(record.end_evidence), "Algorithm stopped by user.");
        if ~(defect <= 1e-6) || lastKind ~= "class" || ...
                (exits(end).column ~= count + 1 && ~timeStopped)
            failures(end+1, 1) = sprintf('%s | invalid class-exit endpoint, final defect %.9g', ...
                file, defect);
        end
    elseif strcmp(record.end_type, 'branch switch') && (lastKind ~= "corner" || exits(end).restarted)
        failures(end+1, 1) = file + " | branch switch needs a final corner with restarted false";
    end
end

function defect = ClassDefect(column, gaitClass)
    regulated = PoincareSectionRegulation(column);
    [~, info] = SymmetricPolish(regulated, gaitClass, struct('MaxIterations', 0));
    defect = info.constraintBefore;
end

function CheckCurrentRecord(record, file)
    assert(isfield(record, 'build_version') && strcmp(record.build_version, '5b2-r3'), ...
        'CheckDaughterBranches:StaleBuild', 'stale build | %s', file);
    assert(all(isfield(record, {'crossings_found', 'class_exits', 'junction', 'unconfirmed_closures'})), ...
        'CheckDaughterBranches:TraceFields', 'Missing continuation diagnostics in %s.', file);
end

function failures = CheckLandings(root, set, file, record, seed, seedQueries, kept, queries, known, curves)
    failures = strings(0, 1);
    count = size(record.results, 2);
    piece = record.results(:, kept:end);
    queries = cellfun(@(S) S(:, kept:end), queries, 'UniformOutput', false);
    expectsLanding = strcmp(record.end_type, 'landing');
    if expectsLanding
        landing = record.landing;
        assert(isstruct(landing) && isscalar(landing) && ...
            all(isfield(landing, {'segment', 'vertex_distance', 'column', 'right'})) && ...
            ismember(landing.segment, [count, count+1]) && landing.column == count, ...
            'CheckDaughterBranches:LandingSegment', 'Invalid saved landing segment in %s.', file);
        if landing.segment == count+1
            % The selected left endpoint is stored. The right endpoint is
            % saved as evidence so the last segment remains reproducible.
            ValidateResults(landing.right, file, set.P);
            assert(size(landing.right, 2) == 1, 'CheckDaughterBranches:LandingWitness', ...
                'Expected one right endpoint for %s.', file);
            piece(:, end+1) = landing.right;
            queries = cellfun(@(S, right) [S, right], queries, ImageSignatures(landing.right), ...
                'UniformOutput', false);
        end
    end
    signature = queries{1};
    start = StartDistance(queries, seed.critical_signature);
    seedPrefix = cellfun(@(S) S(:, 1:kept), seedQueries, 'UniformOutput', false);
    state = LandingState(seedPrefix, curves);
    options = struct('match_tolerance', 1e-3, 'departure_ratio', 0.1, ...
        'landing_travel', 0.01, 'follow_travel', Inf);
    loadTarget = @(target) ReadKnownResult(root, target, set.P);
    [type, first, state] = TestLanding(piece, queries, start, kept, known, curves, state, options, loadTarget);
    if expectsLanding
        if ~strcmp(type, 'landing')
            failures(end+1, 1) = file + " | recorded landing does not certify";
        elseif first.column ~= count || ~strcmp(first.file, record.landing.file)
            failures(end+1, 1) = sprintf('%s | first landing on %s at column %d, expected %s at %d', ...
                file, first.file, first.column, record.landing.file, count);
        end
    elseif strcmp(type, 'landing')
        failures(end+1, 1) = sprintf('%s | missed landing on %s at column %d', ...
            file, first.file, first.column);
    end

    for k = 1:numel(record.crossings_found)
        crossing = record.crossings_found(k);
        target = find(strcmp([known.file], crossing.file), 1);
        endpoint = crossing.column - kept + 1;
        verified = false;
        if ~isempty(target) && endpoint >= 1 && endpoint <= count - kept + 1 && endpoint == fix(endpoint)
            targetResults = state.targets{target};
            if isempty(targetResults)
                targetResults = loadTarget(crossing.file);
                state.targets{target} = targetResults;
            end
            [~, label] = Gait_Identification(piece(:, endpoint));
            % A crossing can retain either endpoint of its segment.
            for j = max(2, endpoint):min(size(piece, 2), endpoint+1)
                [distance, ~, ~, vertex] = SegmentEvidence(queries, j, curves{target}, 1e-3);
                if distance <= 1e-3
                    [~, targetLabel] = Gait_Identification(targetResults(:, vertex));
                    if Dominates(label, signature(24, endpoint), targetLabel, ...
                            curves{target}.signature(24, vertex))
                        verified = true;
                        break;
                    end
                end
            end
        end
        if ~verified
            failures(end+1, 1) = sprintf('%s | crossing on %s at column %d does not certify', ...
                file, crossing.file, crossing.column); %#ok<AGROW>
        end
    end
end

function distances = StartDistance(queries, critical)
    distances = NaN(1, size(queries{1}, 2));
    if any(~isfinite(critical), 'all'), return; end
    distances(:) = Inf;
    for image = 1:numel(queries)
        S = queries{image};
        valid = all(isfinite(S), 1);
        distances(valid) = min(distances(valid), vecnorm(S(:, valid) - critical(:), 2, 1));
    end
    distances(~isfinite(distances)) = NaN;
end

function [known, curves] = LoadCheckKnown(root, set)
    files = strings(0, 1);
    for folder = ComparisonFolders(set)
        listing = dir(fullfile(root, folder, '*.mat'));
        names = string({listing(~[listing.isdir]).name});
        files = [files; folder + "/" + names(:)]; %#ok<AGROW>
    end
    files = sort(files);
    known = repmat(struct('file', "", 'owner', NaN), 1, numel(files));
    curves = cell(1, numel(files));
    keep = false(1, numel(files));
    cacheFolder = fullfile(set.folder, '_logs', 'signatures');
    for k = 1:numel(files)
        path = fullfile(root, files(k));
        try
            variables = whos('-file', path);
            fields = intersect({'build', 'group', 'derived_from'}, {variables.name}, 'stable');
            if ismember('build', fields)
                metadata = load(path, fields{:});
                if strcmp(metadata.build, 'BuildDaughterBranch')
                    if ~isfield(metadata, 'group') || ~isnumeric(metadata.group) || ...
                            ~isscalar(metadata.group) || ~isfinite(metadata.group)
                        continue;
                    end
                    if isfield(metadata, 'derived_from')
                        derived = string(metadata.derived_from);
                        if strlength(derived) > 0 && ~isfile(fullfile(fileparts(path), derived))
                            continue;
                        end
                    end
                    known(k).owner = metadata.group;
                end
            end
            signature = ReadKnownSignature(cacheFolder, files(k), path);
            if isempty(signature)
                results = ReadKnownResult(root, files(k), set.P);
                if isempty(results), continue; end
                signature = SpeedSignature(results);
            end
        catch
            continue; % The builder also skips unreadable source results.
        end
        known(k).file = files(k);
        curves{k} = BranchPolyline(signature);
        keep(k) = true;
    end
    known = known(keep);
    curves = curves(keep);
end

function signature = ReadKnownSignature(cacheFolder, file, path)
    signature = [];
    cache = fullfile(cacheFolder, replace(file, "/", "__") + ".mat");
    if ~isfile(cache), return; end
    try
        listing = dir(path);
        data = load(cache, 'source', 'bytes', 'datenum', 'signature');
        if isscalar(listing) && all(isfield(data, {'source', 'bytes', 'datenum', 'signature'})) && ...
                strcmp(data.source, file) && isequal(data.bytes, listing.bytes) && ...
                isequal(data.datenum, listing.datenum) && isnumeric(data.signature) && ...
                isreal(data.signature) && ismatrix(data.signature) && size(data.signature, 1) == 24
            signature = data.signature;
        end
    catch
        % Recompute from the source when the cache cannot be read.
    end
end

function results = ReadKnownResult(root, file, P)
    results = [];
    path = InputPath(root, file);
    if isempty(whos('-file', path, 'results')), return; end
    data = load(path, 'results');
    R = data.results;
    if isnumeric(R) && isreal(R) && ismatrix(R) && size(R, 1) == 29 && ...
            ~isempty(R) && all(abs(R(23:29, :) - P(:)) <= 1e-12, 'all')
        results = R;
    end
end

function failures = CheckEnd(root, set, file, record, seed, seedQueries, kept, pair)
    failures = strings(0, 1);
    type = string(record.end_type);
    evidence = string(record.end_evidence);
    if ~isscalar(type) || ismissing(type) || strlength(type) == 0 || ...
            ~isscalar(evidence) || ismissing(evidence) || strlength(evidence) == 0
        failures(end+1, 1) = file + " | missing end type or evidence";
        return;
    end
    if ~ismember(type, ["landing", "follows known branch"]), return; end
    landing = record.landing;
    if ~isstruct(landing) || ~isscalar(landing) || ~isfield(landing, 'file') || ...
            ~isfield(landing, 'column') || landing.column ~= size(record.results, 2)
        failures(end+1, 1) = file + " | missing or malformed landing record";
        return;
    end
    folder = fileparts(string(landing.file));
    if ismember(string(landing.file), pair) || ~ismember(folder, ComparisonFolders(set))
        failures(end+1, 1) = file + " | endpoint target is outside the comparison branches";
        return;
    end
    % The computed branch's landing is replayed against all eligible targets.
    if type == "landing", return; end
    target = ReadResults(root, landing.file, set.P);
    curve = BranchPolyline(SpeedSignature(target));
    [distances, seedDistances, startDistance] = EndDistances( ...
        record.results, seedQueries, kept, curve, seed.critical_signature);
    if ~(max([seedDistances, distances]) <= 1e-3 && ...
            isfinite(startDistance) && startDistance >= 0.05)
        failures(end+1, 1) = sprintf( ...
            '%s | does not follow %s: maximum distance %.9g, end s %.9g', ...
            file, landing.file, max([seedDistances, distances]), startDistance);
    end
end

function folders = ComparisonFolders(set)
    folders = ["1_Symmetrical_Gaits/" + set.name + ["/S0", "/S1"], ...
        "2_Asymmetrical_Gaits/" + set.name + ["/C0", "/C1", "/C2"]];
end

function [distances, seedDistances, startDistance] = EndDistances(results, seedQueries, kept, curve, critical)
    distances = inf(1, size(results, 2));
    seedDistances = inf(1, kept);
    startDistance = Inf;
    for image = 1:8
        query = SpeedSignature(results, image);
        distances = min(distances, PolylineDistances(query, curve));
        seedDistances = min(seedDistances, PolylineDistances(seedQueries{image}(:,1:kept), curve));
        if all(isfinite(query(:,end))) && all(isfinite(critical))
            startDistance = min(startDistance, norm(query(:,end) - critical));
        end
    end
end

function valid = ValidProvenance(record, set, row)
    valid = strcmp(record.build, 'BuildDaughterBranch') && strcmp(record.set, set.name) && ...
        isequal(record.group, row.group) && strcmp(record.seed_ray, row.seed_ray);
end

function record = ReadBranch(root, file, P)
    path = InputPath(root, file);
    fields = {'results', 'build', 'set', 'group', 'seed_ray', 'gait_class', ...
        'polish_rejected', 'polish_info', 'end_type', 'end_evidence', 'landing', ...
        'ray_columns', 'derived_from', 'swap'};
    available = whos('-file', path);
    extra = intersect({'build_version', 'crossings_found', 'class_exits', 'reference_files', ...
        'junction', 'unconfirmed_closures'}, ...
        {available.name}, 'stable');
    record = load(path, fields{:}, extra{:});
    assert(all(isfield(record, fields)), 'CheckDaughterBranches:BranchFields', ...
        '%s is missing daughter branch fields.', file);
    ValidateResults(record.results, file, P);
end

function R = ReadResults(root, file, P)
    data = load(InputPath(root, file), 'results');
    assert(isfield(data, 'results'), 'CheckDaughterBranches:MissingResults', ...
        'Missing results in %s.', file);
    R = data.results;
    ValidateResults(R, file, P);
end

function path = InputPath(root, file)
    file = replace(string(file), "\", "/");
    assert(isscalar(file) && ~ismissing(file) && strlength(file) > 0 && ...
        isempty(regexp(char(file), '^(?:/|[A-Za-z]:)|(?:^|/)\.\.(?:/|$)', 'once')), ...
        'CheckDaughterBranches:InvalidPath', 'Expected a P2-relative input path.');
    path = fullfile(root, file);
    assert(isfile(path), 'CheckDaughterBranches:MissingFile', 'Missing %s.', file);
end

function ValidateResults(R, file, P)
    assert(isnumeric(R) && isreal(R) && ismatrix(R) && size(R, 1) == 29 && ...
        ~isempty(R) && all(isfinite(R), 'all') && all(R(22,:) > 0) && ...
        all(abs(R(23:29,:) - P(:)) <= 1e-12, 'all'), ...
        'CheckDaughterBranches:InvalidResults', 'Invalid results or parameters in %s.', file);
end

function queries = ImageSignatures(results)
    queries = cell(1, 8);
    for image = 1:8
        queries{image} = SpeedSignature(results, image);
    end
end

function gaitClass = PolishClass(label, seedClass)
    gaitClass = '';
    if strcmp(seedClass, 'asymmetrical'), return; end
    prefixes = {'APC', 'ATR', 'PC', 'TR', 'TL'};
    classes = {'APC', 'ATR', 'PC', 'TR', 'symmetric'};
    index = find(cellfun(@(prefix) startsWith(label, prefix), prefixes), 1);
    assert(~isempty(index), 'CheckDaughterBranches:PolishClass', ...
        'Unrecognized polish class for seed label %s.', label);
    gaitClass = classes{index};
end

function imageClass = HindClass(gaitClass)
    from = {'PC', 'TR', 'APC', 'ATR'};
    to = {'TR', 'PC', 'ATR', 'APC'};
    imageClass = gaitClass;
    index = find(strcmp(gaitClass, from), 1);
    if ~isempty(index), imageClass = to{index}; end
end

function valid = ValidStem(stem, label, setName)
    base = string(label) + "_" + string(setName);
    valid = stem == base || (startsWith(stem, base) && ...
        ~isempty(regexp(char(extractAfter(stem, strlength(base))), '^_dup(?:[2-9]|[1-9]\d+)$', 'once')));
end

function stem = HindName(stem)
    from = {'APC', 'ATR', 'PC', 'TR'};
    to = {'ATR', 'APC', 'TR', 'PC'};
    index = find(cellfun(@(prefix) startsWith(stem, prefix), from), 1);
    if ~isempty(index)
        stem = string(to{index}) + extractAfter(stem, strlength(from{index}));
    end
    if isempty(index) || index <= 2, stem = stem + "_hind"; end
end

function expected = PrepareHindImage(results, imageClass)
    [expected, info] = RenameLegs(results, 'hind');
    unanchored = find(strcmp({info.poincareStatus}, 'polish-failed'));
    expected = TrackApex(expected, unanchored);
    anchored = true(1, size(expected, 2));
    anchored(unanchored) = false;
    [expected, ~, bad] = PolishAnchoredColumns(expected, imageClass, unanchored);
    assert(isempty(bad), 'CheckDaughterBranches:ImageClassDefect', ...
        'Expected hind image is out of class at column %d before polish.', bad);
    for j = find(anchored)
        expected(1:22,j) = EventTimingRegulation(expected(1:22,j));
    end
end

function [pass, line] = CheckRename(name, image, expected)
    % Compare to the hind rename after the same apex tracking, polish and
    % wrapping used to store it. Retain CheckCouplets' transverse diagnostic.
    assert(strcmp(image.swap, 'hind'), 'CheckDaughterBranches:RenameSwap', ...
        'Expected swap = ''hind'' in %s.', name);
    assert(size(expected, 2) == size(image.results, 2), ...
        'CheckDaughterBranches:RenameSize', 'Image and source column counts differ in %s.', name);
    maxError = max(abs(image.results - expected), [], 'all');
    pass = maxError <= 1e-8;
    line = sprintf('%s | re-prepared hind image maximum error %.9g (limit 1e-8)', name, maxError);
    if size(expected, 2) < 2, return; end
    reference = expected(1:22, :);
    tangent = [reference(:, 2) - reference(:, 1), ...
        reference(:, 3:end) - reference(:, 1:end-2), reference(:, end) - reference(:, end-1)];
    lengths = vecnorm(tangent, 2, 1);
    valid = isfinite(lengths) & lengths > 0;
    tangent = tangent(:,valid) ./ lengths(valid);
    difference = image.results(1:22,valid) - reference(:,valid);
    slide = sum(tangent .* difference, 1);
    errors = vecnorm(difference - tangent .* slide, inf, 1);
    if any(valid)
        line = sprintf('%s | max transverse error %.9g | max slide %.9g', ...
            line, max(errors), max(abs(slide)));
    end
end

function lines = ReportRows(rows, root)
    lines = "Group | Build version | Status | File | Columns | End type | Landing file, column, distance | " + ...
        "Label runs | Speed range | Energy range | Polish rejections | Crossings found | Class exits | " + ...
        "Junction | Unconfirmed closures | Continuation seconds | Seconds";
    if isempty(rows)
        lines(end+1, 1) = "  (none)";
        return;
    end
    for k = 1:height(rows)
        row = rows(k, :);
        file = row.file;
        if row.status == "contained"
            file = row.contained_in;
        elseif row.status == "follows"
            file = row.landing_file;
        end
        lines(end+1, 1) = sprintf(['%g | %s | %s | %s | %g | %s | %s, %g, %.9g | %s | ' ...
            '[%.9g, %.9g] | [%.9g, %.9g] | %s | %s | %s | %s | %s | %.6g | %.6g'], ...
            row.group, row.build_version, row.status, PortableMessage(file, root), row.columns, ...
            row.end_type, PortableMessage(row.landing_file, root), row.landing_column, ...
            row.landing_distance, row.label_runs, row.speed_min, row.speed_max, ...
            row.energy_min, row.energy_max, row.polish_rejected, ...
            PortableMessage(row.crossings_found, root), PortableMessage(row.class_exits, root), ...
            PortableMessage(row.junction, root), row.unconfirmed_closures, ...
            row.continuation_seconds, row.seconds); %#ok<AGROW>
    end
end

function message = PortableMessage(message, root)
    message = strrep(char(message), [root filesep], '');
    message = strrep(message, root, '.');
    message = string(regexprep(message, ...
        '(?<![\w./\\-])(?:[A-Za-z]:[\\/]|[/\\]{2}|/(?![/\\]))[^\s''"<>|;,()\[\]]+', ...
        '<external path>'));
end

function WriteReport(file, contents, root)
    % Use the same protection of study inputs as CheckRayGroups.
    destination = java.io.File(char(file));
    p2 = java.io.File(root);
    path = string(strrep(char(destination.getCanonicalPath()), '\', '/'));
    prefix = string(strrep(char(p2.getCanonicalPath()), '\', '/')) + "/";
    if startsWith(path, prefix)
        relative = extractAfter(path, strlength(prefix));
        protected = ['^1_Symmetrical_Gaits/[^/]+/(?:(?:S[01]/|_logs/).*\.mat$|' ...
            'symmetrical_(?:ray_groups|daughter_edges|daughter_branches)\.csv$)'];
        assert(~startsWith(relative, "2_Asymmetrical_Gaits/") && ...
            isempty(regexpi(char(relative), protected, 'once')), ...
            'CheckDaughterBranches:ReportPath', 'Report destination is reserved for study data.');
    end
    [~, ~, extension] = fileparts(path);
    assert(lower(extension) ~= ".m", 'CheckDaughterBranches:ReportPath', ...
        'Report destination is reserved for source.');

    folder = fileparts(file);
    if strlength(folder) == 0, folder = pwd; end
    temporary = [tempname(folder) '.tmp'];
    removeTemporary = onCleanup(@() DeleteTemporaryFile(temporary));
    [fid, message] = fopen(temporary, 'wt');
    assert(fid ~= -1, 'CheckDaughterBranches:OpenReport', ...
        'Could not open report. %s', PortableMessage(message, root));
    closeFile = onCleanup(@() fclose(fid));
    fprintf(fid, '%s\n', contents);
    clear closeFile
    [ok, message] = movefile(temporary, file, 'f');
    assert(ok, 'CheckDaughterBranches:PublishReport', ...
        'Could not publish report. %s', PortableMessage(message, root));
end

function DeleteTemporaryFile(file)
    if isfile(file), delete(file); end
end

function ratios = StepRatios(steps)
    count = numel(steps);
    ratios = NaN(1, count);
    if count < 2
        % There is no neighbouring step against which to compare.
        return;
    end
    for j = 1:count
        neighbours = steps([max(1, j-3):j-1, j+1:min(count, j+3)]);
        if ~isfinite(steps(j)) || ~all(isfinite(neighbours)), continue; end
        if steps(j) == 0
            ratios(j) = 0;
        else
            % A positive step beside a zero median has an infinite ratio.
            ratios(j) = steps(j) / median(neighbours);
        end
    end
end

function [R, switched] = TrackApex(R, skip)
    switched = zeros(1, 0);
    count = size(R, 2);
    if count < 3
        return;
    end
    skipped = false(1, count);
    skipped(skip) = true;
    steps = vecnorm(diff(R(1:13, :), 1, 2), inf, 1);
    for j = 2:count
        step = steps(j-1);
        if j == 2
            baseline = steps(2);
        else
            baseline = median(steps(max(1, j-4):j-2));
        end
        if skipped(j) || step <= 10*baseline
            continue;
        end

        [~, info] = PoincareSectionRegulation(R(:, j));
        if ~isfield(info.apex, 'phase_to_BL_TD')
            continue;
        end
        phases = info.apex.phase_to_BL_TD;
        bestStep = Inf;
        for k = 1:numel(phases)
            options = struct('Rule', 'target', 'TargetPhaseBL', phases(k));
            [candidate, candidateInfo] = PoincareSectionRegulation(R(:, j), options);
            if ~ismember(string(candidateInfo.status), ["canonical", "shifted"])
                continue;
            end
            candidateStep = norm(candidate(1:13) - R(1:13, j-1), inf);
            if candidateStep < bestStep
                best = candidate;
                bestStep = candidateStep;
            end
        end
        if bestStep <= step/10
            R(:, j) = best;
            switched(end+1) = j; %#ok<AGROW>
            steps(j-1) = bestStep;
            if j < count
                steps(j) = norm(R(1:13, j+1) - R(1:13, j), inf);
            end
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
    if isempty(vertices), return; end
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

function labels = ImageLabels()
    labels = ["identity", "hind swap", "fore swap", "hind and fore swaps", ...
        "mirror", "mirror of hind swap", "mirror of fore swap", "mirror of hind and fore swaps"];
end

function state = LandingState(seedQueries, curves)
    state.upper = BranchDistances(seedQueries, curves);
    state.exact_max = max(state.upper, [], 2);
    state.vertex_max = state.exact_max;
    state.refined_through = repmat(size(state.upper, 2), numel(curves), 1);
    state.queries = seedQueries;
    state.targets = cell(numel(curves), 1);
    state.crossings = struct('file', {}, 'image', {}, 'distance', {}, 'column', {}, ...
        'target_vertex', {}, 'label', {}, 'target_label', {});
    state.crossing_at = zeros(numel(curves), 1);
    state.crossing_index = zeros(numel(curves), 1);
end

function [distances, images, individual] = BranchDistances(queries, curves)
    count = size(queries{1}, 2);
    distances = inf(numel(curves), count);
    images = zeros(numel(curves), count);
    if nargout > 2, individual = inf(numel(queries), count, numel(curves)); end
    for b = 1:numel(curves)
        curve = curves{b};
        if isempty(curve) || ~any(curve.valid), continue; end
        for image = 1:numel(queries)
            d = PolylineDistances(queries{image}, curve);
            if nargout > 2, individual(image, :, b) = d; end
            better = d < distances(b, :);
            distances(b, better) = d(better);
            images(b, better) = image;
        end
    end
end

function [type, landing, state] = TestLanding( ...
        pieceResults, queries, start, previousCount, known, curves, state, options, loadTarget)
    % Column 1 of each input piece repeats the last retained column.
    type = '';
    landing = [];
    if isempty(known) || size(pieceResults, 2) <= 1, return; end
    tol = options.match_tolerance;
    [distances, images, individual] = BranchDistances(queries, curves);
    [lower, upper] = SegmentBounds(queries, individual);
    state.queries = cellfun(@(old, piece) [old(:, 1:previousCount-1), piece], ...
        state.queries, queries, 'UniformOutput', false);
    state.upper = [state.upper(:, 1:previousCount), upper];
    [~, targetOrder] = sort(string({known.file}));
    imageLabels = ImageLabels();
    labels = strings(1, size(pieceResults, 2));
    for j = 2:size(pieceResults, 2)
        column = previousCount + j - 1;
        pending = cell(numel(known), 1);
        if start(j) >= options.landing_travel
            candidates = targetOrder(lower(targetOrder, j-1) <= tol);
            for b = reshape(candidates, 1, [])
                [distance, image, endpoint, vertex, vertexDistance] = ...
                    SegmentEvidence(queries, j, curves{b}, tol, individual(:, j-1:j, b));
                if distance > tol, continue; end
                previousUpper = max(state.upper(b, 1:column-1));
                if ~isfinite(previousUpper) || previousUpper <= 0 || ...
                        distance > options.departure_ratio * previousUpper
                    continue;
                end
                [previousMax, state] = PreviousMaximum(state, b, column, curves{b});
                if previousMax <= 0 || distance > options.departure_ratio * previousMax
                    continue;
                end
                if strlength(labels(endpoint)) == 0
                    [~, labels(endpoint)] = Gait_Identification(pieceResults(:, endpoint));
                end
                if isempty(state.targets{b})
                    state.targets{b} = loadTarget(known(b).file);
                end
                target = state.targets{b};
                assert(size(target, 2) >= vertex, 'DaughterBranches:TargetVertex', ...
                    'Cannot load target vertex %d in %s.', vertex, known(b).file);
                [~, targetLabel] = Gait_Identification(target(:, vertex));
                endpointColumn = previousCount + endpoint - 1;
                if Dominates(labels(endpoint), queries{1}(24, endpoint), ...
                        targetLabel, curves{b}.signature(24, vertex))
                    pending{b} = struct('file', known(b).file, 'image', imageLabels(image), ...
                        'distance', distance, 'column', endpointColumn, 'target_vertex', vertex, ...
                        'label', labels(endpoint), 'target_label', string(targetLabel));
                elseif isempty(landing) || distance < landing.distance
                    type = 'landing';
                    right = [];
                    if endpoint == j-1, right = pieceResults(:, j); end
                    landing = LandingRecord(known(b).file, imageLabels(image), distance, ...
                        vertex, endpointColumn, start(j), previousMax, vertexDistance, column, right);
                end
            end
        end

        if isempty(landing) && start(j) >= options.follow_travel
            staying = targetOrder(state.vertex_max(targetOrder) <= tol & distances(targetOrder, j) <= tol);
            if ~isempty(staying)
                [distance, best] = min(distances(staying, j));
                b = staying(best);
                image = images(b, j);
                vertices = find(curves{b}.valid);
                [~, near] = min(vecnorm(curves{b}.signature(:, vertices) - queries{image}(:, j)));
                type = 'follows known branch';
                landing = LandingRecord(known(b).file, imageLabels(image), distance, ...
                    vertices(near), column, start(j), state.vertex_max(b), distance, column, []);
            end
        end

        for b = 1:numel(pending)
            item = pending{b};
            if isempty(item) || (~isempty(landing) && item.column > landing.column), continue; end
            if state.crossing_at(b) == column-1 && state.crossing_index(b) ~= 0
                index = state.crossing_index(b);
                if item.distance < state.crossings(index).distance, state.crossings(index) = item; end
            else
                state.crossings(end+1) = item;
                state.crossing_index(b) = numel(state.crossings);
            end
            state.crossing_at(b) = column;
        end
        if ~isempty(landing), return; end
        state.vertex_max = max(state.vertex_max, distances(:, j));
    end
end

function landing = LandingRecord(file, image, distance, vertex, column, start, previousMax, vertexDistance, segment, right)
    landing = struct('file', file, 'image', image, 'distance', distance, 'vertex', vertex, ...
        'column', column, 'start_distance', start, 'previous_max', previousMax, ...
        'vertex_distance', vertexDistance, 'segment', segment, 'right', right);
end

function [lower, upper] = SegmentBounds(queries, individual)
    % Endpoint distances and the 1-Lipschitz distance-to-curve function
    % bound every segment distance. When the predecessor is invalid, the
    % right vertex provides both bounds.
    count = size(individual, 2);
    numTargets = size(individual, 3);
    lower = inf(numTargets, count-1);
    upper = lower;
    for image = 1:numel(queries)
        Q = queries{image};
        valid = all(isfinite(Q), 1);
        pairs = valid(1:end-1) & valid(2:end);
        length = vecnorm(diff(Q, 1, 2));
        vertex = reshape(individual(image, :, :), count, numTargets).';
        right = vertex(:, 2:end);
        lo = right;
        hi = right;
        left = vertex(:, 1:end-1);
        hi(:, pairs) = min(left(:, pairs), right(:, pairs));
        lo(:, pairs) = min(hi(:, pairs), ...
            max(0, (left(:, pairs) + right(:, pairs) - length(pairs))/2));
        lower = min(lower, lo);
        upper = min(upper, hi);
    end
end

function [value, state] = PreviousMaximum(state, b, column, curve)
    % Keep the departure rule exact. Refine only a history segment whose
    % upper bound could raise the maximum when a near landing is tested.
    history = state.refined_through(b)+1:column-1;
    [upper, order] = sort(state.upper(b, history), 'descend');
    value = state.exact_max(b);
    for k = 1:numel(upper)
        if upper(k) <= value, break; end
        value = max(value, SegmentEvidence(state.queries, history(order(k)), curve));
    end
    state.exact_max(b) = value;
    state.refined_through(b) = column-1;
end

function [distance, image, endpoint, vertex, vertexDistance] = SegmentEvidence( ...
        queries, j, curve, tolerance, individual)
    if nargin < 4, tolerance = Inf; end
    distance = Inf;
    image = 0;
    endpoint = j;
    vertex = [];
    vertexDistance = Inf;
    if isempty(curve) || ~any(curve.valid), return; end
    if nargin < 5
        individual = inf(numel(queries), 2);
        for k = 1:numel(queries)
            individual(k, :) = PolylineDistances(queries{k}(:, j-1:j), curve);
        end
    end
    validPair = false(1, numel(queries));
    for k = 1:numel(queries)
        pair = queries{k}(:, j-1:j);
        validPair(k) = all(isfinite(pair), 'all');
        d = individual(k, 2);
        if validPair(k)
            halfLength = norm(pair(:, 2) - pair(:, 1))/2;
            if min(individual(k, :)) > tolerance + halfLength, continue; end
            [d, near] = DistanceToCurveSegment(pair, curve, individual(k, :));
        elseif d < distance && d <= tolerance
            vertices = find(curve.valid);
            [~, index] = min(vecnorm(curve.signature(:, vertices) - pair(:, 2)));
            near = vertices(index);
        else
            continue;
        end
        if d < distance && d <= tolerance
            distance = d;
            image = k;
            vertex = near;
        end
    end
    if image == 0, return; end
    endpoints = min(individual, [], 1);
    if validPair(image) && endpoints(1) < endpoints(2), endpoint = j-1; end
    vertexDistance = endpoints(endpoint-j+2);
end

function [distance, nearest] = DistanceToCurveSegment(pair, curve, endpointDistances)
    % Minimize the squared distance on the parameter box [0,1]^2 for
    % each target segment. The four boundary minima are vertex projections,
    % computed in both directions. A nonparallel interior minimum comes
    % from the orthogonalized normal equations.
    first = pair(:, 1);
    u = pair(:, 2) - first;
    uSquared = sum(u.^2);
    vertices = find(curve.valid);
    offsets = curve.signature(:, vertices) - first;
    fractions = Clamp((u.' * offsets) / max(uSquared, realmin));
    [vertexDistance, near] = min(vecnorm(offsets - u*fractions));
    nearest = vertices(near);
    distance = min([vertexDistance, endpointDistances]);
    if uSquared == 0 || isempty(curve.start), return; end

    v = curve.step;
    w = first - curve.start;
    overlap = (u.' * v) / uSquared;
    normal = v - u*overlap;
    normalSquared = sum(normal.^2, 1);
    nonparallel = normalSquared > 0;
    t = zeros(1, size(v, 2));
    t(nonparallel) = sum(w(:, nonparallel) .* normal(:, nonparallel), 1) ./ normalSquared(nonparallel);
    s = overlap .* t - (u.' * w) / uSquared;
    inside = nonparallel & t >= 0 & t <= 1 & s >= 0 & s <= 1;
    if any(inside)
        interior = w(:, inside) + u*s(inside) - v(:, inside).*t(inside);
        distance = min(distance, min(vecnorm(interior)));
    end
end

function values = Clamp(values)
    values = min(max(values, 0), 1);
end

function dominates = Dominates(label, speed, targetLabel, targetSpeed)
    rank = SymmetryRank(GaitClass(label));
    targetRank = SymmetryRank(GaitClass(targetLabel));
    inPlace = abs(speed) <= 1e-6;
    targetInPlace = abs(targetSpeed) <= 1e-6;
    dominates = DominatesKey(rank, inPlace, targetRank, targetInPlace);
end

function dominates = DominatesKey(rank, inPlace, targetRank, targetInPlace)
    dominates = rank >= targetRank && inPlace >= targetInPlace && ...
        (rank > targetRank || inPlace > targetInPlace);
end

function rank = SymmetryRank(class)
    switch char(class)
        case 'pronking'
            rank = 4;
        case 'symmetrical'
            rank = 3;
        case 'couplet'
            rank = 2;
        otherwise
            rank = 1;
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

function queries = ClosureQueries(results, identity, n)
    if nargin < 3, n = size(results, 2); end
    queries = cell(1, 8);
    queries{1} = identity;
    if n < 31, return; end
    for image = 2:8
        queries{image} = SpeedSignature(results(:, n-1:n), image);
    end
end

function closure = ClosureDistance(queries, n)
    if nargin < 2, n = size(queries{1}, 2); end
    closure = struct('column', n, 'distance', Inf, 'nearest_column', NaN, 'image', "");
    lastEligible = n - 30;
    if lastEligible < 1, return; end

    identity = queries{1}(:, 1:n);
    steps = vecnorm(diff(identity, 1, 2), 2, 1);
    % Finite adjacent pairs provide a lower bound on travelled arc length.
    % Missing columns never add length or connect across a gap in the curve.
    steps(~isfinite(steps)) = 0;
    arc = fliplr(cumsum(fliplr(steps)));
    earlier = identity(:, 1:lastEligible);
    earlier(:, arc(1:lastEligible) < 0.05) = NaN;
    curve = BranchPolyline(earlier);
    % Nonidentity queries may contain just the last segment (ClosureQueries).
    pair = cell(size(queries));
    for image = 1:numel(queries)
        Q = queries{image};
        if size(Q, 2) == 2
            pair{image} = Q;
        else
            pair{image} = Q(:, n-1:n);
        end
    end
    [distance, image, ~, vertex] = SegmentEvidence(pair, 2, curve);
    if image ~= 0
        labels = ImageLabels();
        closure.distance = distance;
        closure.nearest_column = vertex;
        closure.image = labels(image);
    end
end

function cosines = CornerCosines(signature)
    count = size(signature, 2);
    cosines = NaN(1, count);
    if count < 3, return; end

    steps = diff(signature, 1, 2);
    lengths = vecnorm(steps, 2, 1);
    usable = isfinite(lengths) & lengths >= 1e-6;
    incoming = find(usable(1:end-1) & usable(2:end));
    u = steps(:, incoming) ./ lengths(incoming);
    v = steps(:, incoming+1) ./ lengths(incoming+1);
    cosines(incoming+1) = min(1, max(-1, sum(u .* v, 1)));
end

function junction = FirstJunction(results, first, last, seedClass, seedInPlace)
    junction = [];
    for column = first:last
        [atJunction, label, defect] = JunctionColumn(results(:, column), seedClass, seedInPlace);
        if atJunction
            junction = struct('column', column, 'label', label, 'defect', defect);
            return;
        end
    end
end

function [atJunction, label, defect] = JunctionColumn(result, seedClass, seedInPlace, measureDefect)
    if nargin < 4, measureDefect = false; end
    [~, label, ~, ~, gait] = Gait_Identification(result);
    class = GaitClass(label);
    rank = SymmetryRank(class);
    seedRank = SymmetryRank(seedClass);
    inPlace = abs(gait.meanSpeed) <= 1e-6;
    atJunction = DominatesKey(rank, inPlace, seedRank, seedInPlace);
    defect = NaN;
    if atJunction && rank == seedRank
        defect = abs(gait.meanSpeed);
    elseif (atJunction || measureDefect) && ismember(class, ["symmetrical", "couplet"])
        regulated = PoincareSectionRegulation(result);
        [~, info] = SymmetricPolish(regulated, PolishClass(label, class), struct('MaxIterations', 0));
        defect = info.constraintBefore;
        atJunction = atJunction && defect <= 1e-6;
    end
end

function [results, polish, bad] = PolishAnchoredColumns(results, gaitClass, unanchored)
    polish = [];
    bad = [];
    if isempty(gaitClass), return; end
    [zeroStep, polish] = SymmetricPolish(results, gaitClass, struct('MaxIterations', 0));
    bad = find(~([polish.constraintBefore] <= 1e-6), 1);
    if ~isempty(bad), return; end

    anchored = true(1, size(results, 2));
    anchored(unanchored) = false;
    unchanged = strcmp({polish.status}, 'unchanged');
    keep = anchored & unchanged;
    results(:, keep) = zeroStep(:, keep);
    improve = anchored & ~unchanged;
    if any(improve)
        [improved, diagnostics] = SymmetricPolish(results(:, improve), gaitClass, ...
            struct('Tolerance', 1e-11, 'MaxIterations', 3));
        results(:, improve) = improved;
        polish(improve) = diagnostics;
    end
end
