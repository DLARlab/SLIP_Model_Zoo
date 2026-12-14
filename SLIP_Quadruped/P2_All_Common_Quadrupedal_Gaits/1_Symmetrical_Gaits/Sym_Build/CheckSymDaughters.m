function [pass, summary] = CheckSymDaughters(setNames, outFile)
%CHECKSYMDAUGHTERS Verify the Phase 5a symmetrical daughter searches (VS5).
%   [PASS, SUMMARY] = CheckSymDaughters() checks all four sets.
%   CheckSymDaughters(SETNAMES, OUTFILE) selects a string array of set names
%   and optionally saves the printed report. Paths in the report and
%   per-set summary are relative to P2_All_Common_Quadrupedal_Gaits.
%   Run from SLIP_Quadruped with Sym_Build and the four shared tool folders
%   on the path.

    sets = SymSets();
    p2Root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    if nargin >= 1 && ~isempty(setNames)
        setNames = string(setNames);
        [found, index] = ismember(setNames, string({sets.name}));
        assert(all(found(:)), 'CheckSymDaughters:UnknownSet', ...
            'Unknown symmetrical set(s) %s.', strjoin(setNames(~found), ', '));
        sets = sets(unique(index(:).', 'stable'));
    end

    lines = {'CheckSymDaughters (VS5)'};
    for k = 1:numel(sets)
        [summary(k), setLines] = CheckSet(sets(k), p2Root); %#ok<AGROW>
        lines = [lines; {''}; setLines]; %#ok<AGROW>
    end
    pass = all([summary.pass]);
    lines{end+1, 1} = sprintf('All checks pass %d (%d sets)', pass, numel(sets));
    reportText = strjoin(lines, newline);
    fprintf('%s\n', reportText);
    if nargin >= 2 && ~isempty(outFile) && strlength(string(outFile)) > 0
        WriteReport(char(outFile), reportText, p2Root);
    end
end

function [report, lines] = CheckSet(set, p2Root)
    [parents, images] = DiscoverBranches(set.folder, p2Root);
    knownFolders = KnownFolders(set, p2Root);
    reports = repmat(EmptyParentReport(), 1, numel(parents));
    manual = cell(0, 1);
    newDaughters = cell(0, 1);
    cache = [];
    lines = {sprintf('Set %s', set.name)};
    for k = 1:numel(parents)
        [reports(k), parentLines, parentManual, parentNew, cache] = ...
            CheckParent(parents{k}, set.folder, p2Root, knownFolders, cache);
        lines = [lines; parentLines]; %#ok<AGROW>
        manual = [manual; parentManual]; %#ok<AGROW>
        newDaughters = [newDaughters; parentNew]; %#ok<AGROW>
    end

    nEdges = sum([reports.nEdges]);
    [csvPass, csvRows, csvLine] = CheckCSV(set.folder, p2Root, nEdges);
    [expectedPass, expectedLines] = CheckExpected(set.name, reports);
    pass = all([reports.pass]) && csvPass && expectedPass;
    imageLines = cell(numel(images), 1);
    for k = 1:numel(images)
        imageLines{k} = sprintf('  %s <- %s', images(k).file, images(k).derivedFrom);
    end
    lines = [lines; {csvLine}; expectedLines;
        ListSection('Check by hand', manual);
        ListSection('New daughters', newDaughters);
        ListSection('Images', imageLines);
        {sprintf('Set %s pass %d', set.name, pass)}];

    report = struct('set', set.name, 'pass', pass, 'parents', reports, ...
        'nParents', numel(reports), 'nDone', nnz(strcmp({reports.status}, 'done')), ...
        'nFailedParents', nnz(~[reports.pass]), 'nAnalysed', sum([reports.nAnalysed]), ...
        'nRejectedRuns', sum([reports.nRejectedRuns]), 'nCrossings', sum([reports.nCrossings]), ...
        'nRays', sum([reports.nRays]), 'nCertified', sum([reports.nCertified]), ...
        'nNew', numel(newDaughters), 'nUndecided', sum([reports.nUndecided]), ...
        'nParentRays', sum([reports.nParentRays]), 'nFailedRays', sum([reports.nFailedRays]), ...
        'nFailures', sum([reports.nFailures]), 'nImages', numel(images), ...
        'nCheckByHand', numel(manual), 'nEdges', nEdges, ...
        'csvPass', csvPass, 'csvRows', csvRows, 'expectedPass', expectedPass, ...
        'checkByHand', {manual}, 'newDaughters', {newDaughters}, 'images', images, ...
        'expected', {expectedLines});
end

function report = EmptyParentReport()
    report = struct('parent', '', 'status', '', 'message', '', 'pass', false, ...
        'spectra', [], 'crossings', [], 'crossingPass', [], 'rays', [], ...
        'rayChecks', [], 'failures', [], 'nEdges', 0, 'nAnalysed', 0, ...
        'nRejectedRuns', 0, 'nCrossings', 0, 'nRays', 0, 'nCertified', 0, ...
        'nUndecided', 0, 'nParentRays', 0, 'nFailedRays', 0, 'nFailures', 0);
end

function [report, lines, manual, newDaughters, cache] = CheckParent(parent, setFolder, p2Root, knownFolders, cache)
    report = EmptyParentReport();
    report.parent = parent;
    manual = cell(0, 1);
    newDaughters = cell(0, 1);
    lines = {sprintf('Parent %s', parent)};
    [folder, stem] = fileparts(parent);
    [~, continuum] = fileparts(folder);
    daughters = fullfile(setFolder, '_logs', 'daughters', ...
        [continuum '_' stem '_daughters.mat']);
    if ~isfile(daughters)
        report.status = 'missing';
        report.message = 'missing';
        lines{end+1, 1} = sprintf('  FAIL missing %s', RelativePath(daughters, p2Root));
        return;
    end

    try
        data = load(daughters, 'status', 'message', 'edges', 'options', 'crossings', 'rays', 'failures');
        report.status = data.status;
        report.message = ReportMessage(data.message, p2Root);
        if ~strcmp(data.status, 'done')
            lines{end+1, 1} = sprintf('  FAIL %s %s', report.status, report.message);
            return;
        end
        report.nEdges = height(data.edges);
        results = load(fullfile(p2Root, parent), 'results');
        [report.spectra, spectraLines, spectraManual] = ...
            CheckSpectra(p2Root, parent, results.results, data.options);
        lines = [lines; spectraLines];
        manual = [manual; spectraManual];
        report.nAnalysed = report.spectra.nAnalysed;
        report.nRejectedRuns = numel(report.spectra.rejectedRuns);

        report.crossings = data.crossings;
        [report.crossingPass, crossingLines, crossingManual] = CheckCrossings(data.crossings, parent);
        lines = [lines; crossingLines];
        manual = [manual; crossingManual];
        report.nCrossings = numel(data.crossings);

        report.rays = data.rays;
        [report.rayChecks, rayLines, cache] = ...
            CheckRays(p2Root, parent, data.rays, knownFolders, data.options.MatchTolerance, cache);
        lines = [lines; rayLines];
        statuses = {data.rays.status};
        report.nRays = numel(data.rays);
        report.nCertified = nnz(strcmp(statuses, 'certified'));
        report.nUndecided = nnz(strcmp(statuses, 'undecided'));
        report.nParentRays = nnz(strcmp(statuses, 'parent'));
        report.nFailedRays = nnz(strcmp(statuses, 'failed'));
        new = find(strcmp(statuses, 'new'));
        newDaughters = cell(numel(new), 1);
        for k = 1:numel(new)
            newDaughters{k} = sprintf('  %s | %s', parent, strtrim(report.rayChecks(new(k)).line));
        end
        undecided = find(strcmp(statuses, 'undecided'));
        rayManual = cell(numel(undecided), 1);
        for k = 1:numel(undecided)
            j = undecided(k);
            rayManual{k} = sprintf('  %s | undecided ray %s | %s', ...
                parent, data.rays(j).file, report.rayChecks(j).reason);
        end
        manual = [manual; rayManual];

        report.failures = data.failures;
        [failuresPass, failureLines] = CheckFailures(data.failures, p2Root);
        lines = [lines; failureLines];
        report.nFailures = numel(data.failures);
        report.pass = report.spectra.pass && all(report.crossingPass) && ...
            all([report.rayChecks.pass]) && failuresPass;
    catch ME
        report.message = ReportMessage(getReport(ME, 'basic'), p2Root);
        lines{end+1, 1} = sprintf('  FAIL %s', report.message);
    end
end

function [pass, lines, manual] = CheckCrossings(crossings, parent)
    pass = false(1, numel(crossings));
    lines = cell(numel(crossings)+1, 1);
    lines{1} = sprintf('  Crossings %d', numel(crossings));
    manual = cell(2, numel(crossings));
    for k = 1:numel(crossings)
        crossing = crossings(k);
        columns = mat2str(crossing.columns);
        switched = startsWith(crossing.switch_status, sprintf('%d branch(es) found', crossing.n_rays));
        pass(k) = Refined(crossing) && switched;
        token = regexp(crossing.switch_status, 'critical space dimension (\d+)', 'tokens', 'once');
        if isempty(token)
            criticalDimension = crossing.kernel_dimension - 1; % Exclude the parent tangent.
        else
            criticalDimension = str2double(token{1});
        end
        lines{k+1} = sprintf(['    %d | columns %s | mean speed %.9g | dx %.9g | g %.9g' ...
            ' | %s | kernel dimension %g | critical space dimension %g | %d rays | %s | pass %d'], ...
            k, columns, crossing.mean_speed, crossing.dx, crossing.g, crossing.status, ...
            crossing.kernel_dimension, criticalDimension, crossing.n_rays, crossing.switch_status, pass(k));
        if criticalDimension >= 2
            manual{1,k} = sprintf('  %s | crossing %d columns %s | critical space dimension %g', ...
                parent, k, columns, criticalDimension);
        end
        if switched && crossing.n_rays == 0
            manual{2,k} = sprintf('  %s | crossing %d columns %s | no ray found', parent, k, columns);
        end
    end
    manual = manual(:);
    manual = manual(~cellfun('isempty', manual));
end

function refined = Refined(crossing)
    refined = strcmp(crossing.status, 'refined') || ...
        (strcmp(crossing.status, 'bracket') && abs(crossing.g) <= 1e-4);
end

function [pass, lines] = CheckFailures(failures, p2Root)
    failingStages = {'refinement', 'switching', 'ray'};
    pass = true;
    lines = cell(numel(failures)+1, 1);
    lines{1} = sprintf('  Failures %d', numel(failures));
    for k = 1:numel(failures)
        failure = failures(k);
        failed = ismember(failure.stage, failingStages);
        pass = pass && ~failed;
        marker = '';
        if failed, marker = 'FAIL '; end
        lines{k+1} = sprintf('    %s%s | columns %s | ray %s | %s | %s', ...
            marker, failure.stage, mat2str(failure.columns), mat2str(failure.ray), ...
            failure.identifier, ReportMessage(failure.message, p2Root));
    end
end

function [pass, rows, line] = CheckCSV(setFolder, p2Root, expectedRows)
    file = fullfile(setFolder, 'symmetrical_daughter_edges.csv');
    path = RelativePath(file, p2Root);
    rows = NaN;
    pass = false;
    if ~isfile(file)
        line = sprintf('  FAIL missing %s', path);
        return;
    end
    try
        rows = height(readtable(file, 'ReadVariableNames', true, 'Delimiter', ',', 'TextType', 'string'));
        pass = rows == expectedRows;
        line = sprintf('  %s | %d rows, expected %d | pass %d', path, rows, expectedRows, pass);
    catch ME
        line = sprintf('  FAIL reading %s | %s', path, ReportMessage(ME.message, p2Root));
    end
end

function [pass, lines] = CheckExpected(setName, reports)
    pass = true;
    lines = cell(0, 1);
    if ~strcmp(setName, '10_20_2'), return; end

    folder = '1_Symmetrical_Gaits/10_20_2/S1/';
    parent = [folder 'PC_10_20_2.mat'];
    targets = {[folder 'TL_10_20_2.mat'], [folder 'TL_10_20_2_hind.mat']};
    pace = reports(strcmp({reports.parent}, parent));
    lines = {sprintf('Expected pace-to-tölt crossings | %s', parent)};
    for speed = [0.752 2.172]
        nearby = [];
        if ~isempty(pace) && ~isempty(pace.crossings)
            nearby = find(abs([pace.crossings.mean_speed] - speed) <= 0.02);
        end
        found = false;
        for k = reshape(nearby, 1, [])
            crossing = pace.crossings(k);
            matches = {};
            if ~isempty(pace.rays)
                certified = pace.rays([pace.rays.crossing] == k & strcmp({pace.rays.status}, 'certified'));
                matches = {certified.match};
            end
            found = found || (Refined(crossing) && any(ismember(matches, targets)));
            matchText = 'none';
            if ~isempty(matches), matchText = strjoin(matches, ', '); end
            lines{end+1, 1} = sprintf('  Target %.3f | crossing %d columns %s | mean speed %.9g | %s (g %.9g) | certified matches %s', ...
                speed, k, mat2str(crossing.columns), crossing.mean_speed, crossing.status, crossing.g, matchText); %#ok<AGROW>
        end
        if isempty(nearby)
            lines{end+1, 1} = sprintf('  Target %.3f | no recorded crossing within 0.02', speed); %#ok<AGROW>
        end
        lines{end+1, 1} = sprintf('  Target %.3f +/- 0.02 | pass %d', speed, found); %#ok<AGROW>
        pass = pass && found;
    end
end

function [parents, images] = DiscoverBranches(setFolder, p2Root)
    parents = cell(1, 0);
    images = struct('file', {}, 'derivedFrom', {});
    for continuum = {'S1', 'S0'}
        folder = fullfile(setFolder, continuum{1});
        listing = dir(fullfile(folder, '*.mat'));
        names = sort({listing(~[listing.isdir]).name});
        for k = 1:numel(names)
            file = fullfile(folder, names{k});
            path = RelativePath(file, p2Root);
            if ~isempty(whos('-file', file, 'derived_from'))
                data = load(file, 'derived_from');
                if ~isempty(data.derived_from)
                    derivedFrom = RelativePath(fullfile(folder, data.derived_from), p2Root);
                    images(end+1) = struct('file', path, 'derivedFrom', derivedFrom); %#ok<AGROW>
                    continue;
                end
            end
            parents{end+1} = path; %#ok<AGROW>
        end
    end
end

function folders = KnownFolders(set, p2Root)
    folders = {fullfile(set.folder, 'S0'), fullfile(set.folder, 'S1')};
    for continuum = {'C0', 'C1', 'C2'}
        folder = fullfile(p2Root, '2_Asymmetrical_Gaits', set.name, continuum{1});
        if isfolder(folder), folders{end+1} = folder; end %#ok<AGROW>
    end
end

function lines = ListSection(title, entries)
    if isempty(entries), entries = {'  (none)'}; end
    lines = [{title}; entries];
end

function path = RelativePath(path, p2Root)
    path = strrep(char(path), filesep, '/');
    prefix = [strrep(p2Root, filesep, '/') '/'];
    if startsWith(path, prefix)
        path = path(numel(prefix)+1:end);
    end
end

function message = ReportMessage(message, p2Root)
    message = strrep(char(message), [p2Root filesep], '');
    message = strrep(message, p2Root, '.');
    % Remove absolute names outside P2 from exception and solver text.
    message = regexprep(message, '(?<![\w./\\-])(?:[A-Za-z]:[\\/]|[/\\]{2}|/(?![/\\]))[^\s''"<>|;,()\[\]]+', ...
        '<external path>');
end

function WriteReport(file, reportText, p2Root)
    destination = java.io.File(file);
    root = java.io.File(p2Root);
    path = RelativePath(destination.getCanonicalPath(), char(root.getCanonicalPath()));
    assert(~startsWith(path, '2_Asymmetrical_Gaits/') && ...
        isempty(regexpi(path, '^1_Symmetrical_Gaits/[^/]+/S[01]/[^/]+\.mat$', 'once')), ...
        'CheckSymDaughters:ReadOnlyData', 'The report destination is reserved for branch data.');
    folder = fileparts(file);
    if isempty(folder), folder = pwd; end
    temporary = [tempname(folder) '.tmp'];
    removeTemporary = onCleanup(@() DeleteTemporaryFile(temporary));
    [fid, message] = fopen(temporary, 'wt');
    assert(fid ~= -1, 'CheckSymDaughters:OpenReport', 'Could not open report. %s', message);
    closeFile = onCleanup(@() fclose(fid));
    fprintf(fid, '%s\n', reportText);
    clear closeFile
    [ok, message] = movefile(temporary, file, 'f');
    assert(ok, 'CheckSymDaughters:PublishReport', 'Could not publish report. %s', message);
end

function DeleteTemporaryFile(file)
    if isfile(file), delete(file); end
end

function [result, lines, manual] = CheckSpectra(p2Root, parent, results, options)
    [folder, stem, extension] = fileparts(parent);
    files = BranchFloquetFiles(fullfile(p2Root, folder), [stem extension]);
    path = RelativePath(files.analysis, p2Root);
    result = struct('pass', false, 'nAnalysed', 0, 'nExpected', 0, ...
        'missingColumns', zeros(1, 0), 'rejectedRuns', ...
        struct('firstColumn', {}, 'lastColumn', {}, 'length', {}, 'checkByHand', {}), ...
        'message', '');
    lines = cell(0, 1);
    manual = cell(0, 1);
    try
        assert(isfile(files.analysis), 'missing');
        stored = load(files.analysis, 'results', 'floquet_results', 'info');
        assert(all(isfield(stored, {'results', 'floquet_results', 'info'})), ...
            'Incomplete spectra record.');
        F = stored.floquet_results;
        assert(all(isfield(F, {'indices', 'accepted'})) && ...
            numel(F.indices) == numel(F.accepted), 'Invalid Floquet indices or acceptance flags.');
        result.nAnalysed = numel(F.indices);
        result.rejectedRuns = RejectedRuns(F.indices, F.accepted);
        expected = ExpectedColumns(results, options);
        result.nExpected = numel(expected);
        result.missingColumns = expected(~ismember(expected, F.indices));
        assert(isequaln(stored.results, results), 'Stored results differ from the parent results.');
        assert(isfield(stored.info, 'n_not_run') && isscalar(stored.info.n_not_run) && ...
            stored.info.n_not_run == 0, ...
            'Stored analysis did not run every scheduled column.');
        assert(isempty(result.missingColumns), 'Missing expected columns %s.', ...
            mat2str(result.missingColumns));
        result.pass = true;
    catch ME
        result.message = ReportMessage(ME.message, p2Root);
    end
    lines{1, 1} = sprintf('    Spectra %s | analysed %d, expected %d | pass %d', ...
        path, result.nAnalysed, result.nExpected, result.pass);
    if ~result.pass
        lines{end+1, 1} = sprintf('      FAIL %s', result.message);
    end
    for run = result.rejectedRuns
        line = sprintf('rejected columns %d-%d (length %d)', ...
            run.firstColumn, run.lastColumn, run.length);
        if run.checkByHand
            line = [line ' | check by hand']; %#ok<AGROW>
            manual{end+1, 1} = sprintf('  %s | %s', parent, line); %#ok<AGROW>
        end
        lines{end+1, 1} = sprintf('      %s', line); %#ok<AGROW>
    end
end

function expected = ExpectedColumns(results, options)
    % Mirrors DaughterSettings and AnalysisRuns in BranchDaughters_Quadruped_v2.
    indices = 1:size(results, 2);
    if isfield(options, 'Indices')
        indices = unique(double(options.Indices(:).'));
    end
    speedRange = [-Inf Inf];
    if isfield(options, 'SpeedRange')
        speedRange = double(options.SpeedRange(:).');
    end
    if ~isempty(indices) && ~isequal(speedRange, [-Inf Inf])
        adm = ContactAdmissibility(results(:, indices));
        indices = indices(adm.valid & adm.meanSpeed >= speedRange(1) & ...
            adm.meanSpeed <= speedRange(2));
    end
    expected = zeros(1, 0);
    if isempty(indices), return; end
    breaks = [0 find(diff(indices) ~= 1) numel(indices)];
    for k = 1:numel(breaks)-1
        columns = indices(breaks(k)+1 : breaks(k+1));
        signatures = MetricSignature(OrbitSignature(results(:, columns)));
        parameters = results(23:29, columns);
        repeated = vecnorm(diff(signatures, 1, 2)) < 1e-10 & ...
            SameParameters(parameters(:, 1:end-1), parameters(:, 2:end));
        expected = [expected columns(~[false repeated])]; %#ok<AGROW>
    end
end

function runs = RejectedRuns(indices, accepted)
    runs = struct('firstColumn', {}, 'lastColumn', {}, 'length', {}, 'checkByHand', {});
    rejected = reshape(indices(~accepted), 1, []);
    if isempty(rejected), return; end
    breaks = [0 find(diff(rejected) ~= 1) numel(rejected)];
    for k = 1:numel(breaks)-1
        runLength = breaks(k+1) - breaks(k);
        runs(k) = struct('firstColumn', rejected(breaks(k)+1), ...
            'lastColumn', rejected(breaks(k+1)), 'length', runLength, ...
            'checkByHand', runLength >= 3);
    end
end

function [checks, lines, cache] = CheckRays(p2Root, parent, rays, knownFolders, tolerance, cache)
    template = struct('pass', false, 'crossing', NaN, 'file', '', 'gait', '', ...
        'status', '', 'match', '', 'image', '', 'distance', NaN, ...
        'recordedDistance', NaN, 'nColumns', NaN, 'speedRange', [NaN NaN], ...
        'energyRange', [NaN NaN], 'labels', strings(1, 0), 'nFailPush', NaN, ...
        'nFailRetract', NaN, 'flags', strings(1, 0), 'reason', '', 'message', '', 'line', '');
    checks = repmat(template, 1, numel(rays));
    lines = {sprintf('  Rays %d', numel(rays))};
    if isempty(rays), return; end
    % Reuse branch polylines across rays and parents within this check of the set.
    if isempty(cache)
        cache = struct();
        cache.files = CandidateFiles(knownFolders);
        cache.branches = containers.Map('KeyType', 'char', 'ValueType', 'any');
    end
    imageLabels = RayImageLabels();
    for k = 1:numel(rays)
        ray = rays(k);
        check = template;
        check.crossing = ray.crossing;
        check.file = ReportMessage(char(ray.file), p2Root);
        check.gait = ray.gait;
        check.status = ray.status;
        check.match = ReportMessage(char(ray.match), p2Root);
        check.image = ray.image;
        check.recordedDistance = ray.median_distance;
        check.flags = reshape(string(ray.flags), 1, []);
        for j = 1:numel(check.flags)
            check.flags(j) = string(ReportMessage(check.flags(j), p2Root));
        end
        problems = cell(0, 1);
        if strcmp(ray.status, 'failed')
            problems{end+1, 1} = 'ray status failed'; %#ok<AGROW>
        end
        try
            rayPath = fullfile(p2Root, check.file);
            assert(~isempty(check.file) && isfile(rayPath), 'missing ray file');
            stored = load(rayPath, 'results');
            assert(isfield(stored, 'results') && IsBranchResults(stored.results), ...
                'Expected a nonempty real 29-row ray results matrix.');
            R = stored.results;
            check.nColumns = size(R, 2);
            adm = ContactAdmissibility(R);
            check.speedRange = MeasurementRange(adm.meanSpeed);
            check.energyRange = MeasurementRange(adm.energy);
            check.nFailPush = nnz(~adm.push);
            check.nFailRetract = nnz(~adm.retract);
            labels = strings(1, check.nColumns);
            for j = 1:check.nColumns
                [~, labels(j)] = Gait_Identification(R(:, j));
            end
            check.labels = unique(labels, 'stable');

            if ~strcmp(ray.status, 'failed')
                window = min(20, check.nColumns);
                firstColumns = R(:, 1:window);
                switch ray.status
                    case {'certified', 'parent'}
                        assert(~isempty(check.match), 'Expected a recorded matching branch.');
                        reference = StoredCurve(cache.branches, fullfile(p2Root, check.match), []);
                        assert(~isempty(reference), 'Missing or invalid matching branch %s.', check.match);
                        image = find(strcmp(check.image, imageLabels), 1);
                        assert(~isempty(image), 'Unknown recorded image %s.', check.image);
                        assert(image <= 4 || all(abs(firstColumns(27:29,:) - [0; 0.5; 1]) < 1e-12, 'all'), ...
                            'Recorded image %s requires mirror symmetry.', check.image);
                        query = MetricSignature(OrbitSignature(OrbitImage(firstColumns, image)));
                        check.distance = MedianDistance(query, reference);
                        assert(check.distance <= tolerance && ...
                            abs(check.distance - ray.median_distance) <= 1e-9, ...
                            'Recomputed median %.12g, recorded %.12g, match tolerance %.12g.', ...
                            check.distance, ray.median_distance, tolerance);
                    case {'new', 'undecided'}
                        rayCurve = BranchPolyline(OrbitSignature(firstColumns));
                        queries = RayImageSignatures(firstColumns, rayCurve.signature);
                        if strcmp(ray.status, 'undecided')
                            check.reason = UndecidedReason(ray, check.nColumns, rayCurve.valid, tolerance);
                        end
                        [check.match, check.image, check.distance] = NearestBranch( ...
                            cache, p2Root, parent, R(23:29, 1), queries, imageLabels);
                        assert(~strcmp(ray.status, 'new') || check.distance > tolerance, ...
                            'stale: %s (%s) median %.12g <= %.12g.', ...
                            check.match, check.image, check.distance, tolerance);
                    otherwise
                        error('CheckSymDaughters:RayStatus', 'Unknown ray status %s.', ray.status);
                end
            end
        catch ME
            problems{end+1, 1} = ReportMessage(ME.message, p2Root); %#ok<AGROW>
        end
        check.pass = isempty(problems);
        check.message = strjoin(problems, ' | ');
        check.line = RayCheckLine(k, check);
        checks(k) = check;
        lines{end+1, 1} = check.line; %#ok<AGROW>
        if ~isempty(check.reason)
            lines{end+1, 1} = sprintf('      Undecided | %s', check.reason); %#ok<AGROW>
        end
        if ~check.pass
            lines{end+1, 1} = sprintf('      FAIL %s', check.message); %#ok<AGROW>
        end
    end
end

function line = RayCheckLine(number, check)
    relation = 'match';
    match = check.match;
    if any(strcmp(check.status, {'new', 'undecided'}))
        relation = 'nearest';
        if isempty(match), match = '(none)'; end
    end
    line = sprintf(['    Ray %d crossing %g | %s | gait %s | %s | %s %s | image %s | ' ...
        'distance %.12g | %g columns | mean speed [%.9g, %.9g] | energy [%.9g, %.9g] | ' ...
        'labels %s | fail push %g, retract %g | flags %s | pass %d'], ...
        number, check.crossing, check.file, check.gait, check.status, relation, ...
        match, check.image, check.distance, check.nColumns, ...
        check.speedRange(1), check.speedRange(2), check.energyRange(1), check.energyRange(2), ...
        strjoin(check.labels, ', '), check.nFailPush, check.nFailRetract, ...
        strjoin(check.flags, ' / '), check.pass);
    line = regexprep(line, '[\r\n]+', ' ');
end

function reason = UndecidedReason(ray, count, valid, tolerance)
    reasons = cell(0, 1);
    if count < 3
        reasons{end+1, 1} = sprintf('%d ray columns (need at least 3)', count);
    end
    if any(~valid)
        reasons{end+1, 1} = sprintf('%d/%d non-finite signature columns in the window', ...
            nnz(~valid), numel(valid));
    end
    if ~(ray.travelled_distance >= 10*tolerance)
        reasons{end+1, 1} = sprintf('travelled distance %.12g, need %.12g (10 * MatchTolerance)', ...
            ray.travelled_distance, 10*tolerance);
    end
    reason = strjoin(reasons, ' | ');
    if isempty(reason)
        reason = 'Recorded status has no short-ray, non-finite-signature or travel-distance explanation.';
    end
end

function range = MeasurementRange(values)
    values = values(isfinite(values));
    range = [NaN NaN];
    if ~isempty(values), range = [min(values), max(values)]; end
end

function files = CandidateFiles(knownFolders)
    files = cell(1, 0);
    for k = 1:numel(knownFolders)
        listing = dir(fullfile(knownFolders{k}, '*.mat'));
        listing = listing(~[listing.isdir]);
        for j = 1:numel(listing)
            files{end+1} = fullfile(listing(j).folder, listing(j).name); %#ok<AGROW>
        end
    end
    files = unique(files, 'stable');
end

function [match, image, distance] = NearestBranch(cache, p2Root, parent, parameters, queries, labels)
    parentFile = fullfile(p2Root, parent);
    candidates = [{parentFile} cache.files(~strcmp(parentFile, cache.files))];
    match = '';
    image = '';
    distance = Inf;
    for k = 1:numel(candidates)
        curve = StoredCurve(cache.branches, candidates{k}, parameters);
        if isempty(curve), continue; end
        for j = 1:numel(queries)
            d = MedianDistance(queries{j}, curve);
            if d < distance
                distance = d;
                match = RelativePath(candidates{k}, p2Root);
                image = labels{j};
            end
        end
    end
end

function curve = StoredCurve(branches, file, parameters)
    if isKey(branches, file)
        branch = branches(file);
    else
        branch = struct('results', [], 'parameters', [], 'curve', []);
        try
            if isfile(file) && ~isempty(whos('-file', file, 'results'))
                stored = load(file, 'results');
                if IsBranchResults(stored.results)
                    branch.results = stored.results;
                    branch.parameters = stored.results(23:29, :);
                end
            end
        catch
            % As in the daughter search, ignore unreadable branch candidates.
        end
        branches(file) = branch;
    end
    curve = [];
    if isempty(branch.parameters) || ...
            (~isempty(parameters) && ~all(SameParameters(branch.parameters, parameters)))
        return;
    end
    if isempty(branch.curve)
        branch.curve = BranchPolyline(OrbitSignature(branch.results));
        branch.results = [];
        % Assignment to the map updates the cache shared by the callers.
        branches(file) = branch; %#ok<NASGU>
    end
    curve = branch.curve;
end

function valid = IsBranchResults(results)
    valid = isnumeric(results) && isreal(results) && ismatrix(results) && ...
        size(results, 1) == 29 && ~isempty(results);
end

%% Orbit-signature matching

% These local functions mirror BranchDaughters_Quadruped_v2.
function labels = RayImageLabels()
    % Keep the SetRayMatch image labels in image-index order.
    labels = {'identity', 'hind swap', 'fore swap', 'hind and fore swaps', ...
        'mirror', 'mirror of hind swap', 'mirror of fore swap', 'mirror of hind and fore swaps'};
end

function same = SameParameters(parameters, reference)
    same = all(parameters == reference | abs(parameters - reference) <= 1e-9, 1);
end

function queries = RayImageSignatures(results, original)
    count = 4;
    if all(abs(results(27:29,:) - [0; 0.5; 1]) < 1e-12, 'all')
        count = 8;
    end
    queries = cell(1,count);
    queries{1} = original;
    for j = 2:count
        queries{j} = MetricSignature(OrbitSignature(OrbitImage(results, j)));
    end
end

function results = OrbitImage(results, imageIndex)
    % Use the same leg permutations for states and contact times.
    swaps = imageIndex - 1;
    if bitget(swaps, 1)
        rows = [6:7 10:11 14:15 18:19];
        results(rows,:) = results(rows([3 4 1 2 7 8 5 6]),:);
    end
    if bitget(swaps, 2)
        rows = [8:9 12:13 16:17 20:21];
        results(rows,:) = results(rows([3 4 1 2 7 8 5 6]),:);
    end
    if bitget(swaps, 3)
        results = MirrorOrbit(results);
    end
end

function signature = MetricSignature(signature)
    % Identical infinite model parameters (e.g. fixed pitch, J=Inf)
    % contribute zero. The candidate filter checks the parameter rows.
    parameters = signature(1:7,:);
    parameters(isinf(parameters)) = 0;
    signature(1:7,:) = parameters;
    signature(:,any(imag(signature) ~= 0, 1)) = NaN;
    signature = real(signature);
end

function curve = BranchPolyline(signature)
    signature = MetricSignature(signature);
    valid = all(isfinite(signature), 1);
    % Never bridge a column whose signature could not be evaluated.
    segments = valid(1:end-1) & valid(2:end);
    a = find(segments);
    step = signature(:,a+1) - signature(:,a);
    curve = struct('signature', signature, 'valid', valid, 'start', signature(:,a), ...
        'step', step, 'length_squared', max(sum(step.^2, 1), realmin));
end

function distance = MedianDistance(query, curve)
    % Forward MatchRay/BestImage comparison, with endpoint tolerance Inf.
    distance = Inf;
    if any(curve.valid)
        distance = median(PolylineDistances(query, curve));
    end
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
