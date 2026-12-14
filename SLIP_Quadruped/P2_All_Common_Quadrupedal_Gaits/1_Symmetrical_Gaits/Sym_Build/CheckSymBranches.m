function report = CheckSymBranches(setNames, outFile)
%CHECKSYMBRANCHES Verify rebuilt symmetrical branches and their hind swaps.
%   REPORT = CheckSymBranches(SETNAMES, OUTFILE) checks the named sets
%   (a string array, or "all") and prints and writes a text report.
%   REPORT contains per-set and per-file checks and the aggregate passAll.
%   Run from SLIP_Quadruped with Sym_Build on the path.

    modelRoot = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
    addpath(genpath(fullfile(modelRoot, '1_Dynamic_Frameworks')), ...
        genpath(fullfile(modelRoot, '2_Graphic_ToolBox')), ...
        genpath(fullfile(modelRoot, '3_Numerical_Search')), ...
        genpath(fullfile(modelRoot, '4_Solution_Management')));
    legacyRoot = fullfile(modelRoot, 'P2_All_Common_Quadrupedal_Gaits', ...
        '1_Symmetrical_Gaits', 'Legacy_S1');

    sets = SymSets();
    setNames = string(setNames);
    if ~(isscalar(setNames) && setNames == "all")
        assert(~isempty(setNames), 'Select at least one set or use "all".');
        [found, index] = ismember(setNames, string({sets.name}));
        assert(all(found(:)), 'Unknown symmetrical set(s): %s.', ...
            strjoin(setNames(~found), ', '));
        sets = sets(unique(index(:).', 'stable'));
    end

    lines = {'CheckSymBranches'};
    for k = 1:numel(sets)
        [reports(k), setLines] = CheckSet(sets(k), legacyRoot); %#ok<AGROW>
        lines = [lines; {sets(k).name}; setLines]; %#ok<AGROW>
    end
    report = struct('sets', reports, 'passCoverage', all([reports.passCoverage]), ...
        'passFiles', all([reports.passFiles]), 'passRename', all([reports.passRename]), ...
        'passLegacy', all([reports.passLegacy]), 'passTransitions', all([reports.passTransitions]), ...
        'passAll', all([reports.passAll]));
    lines{end + 1, 1} = sprintf('All checks pass %d', report.passAll);

    [fid, message] = fopen(outFile, 'wt');
    assert(fid ~= -1, 'Cannot open %s for writing: %s', char(outFile), message);
    closeFile = onCleanup(@() fclose(fid));
    reportText = strjoin(lines, newline);
    fprintf(fid, '%s\n', reportText);
    fprintf('%s\n', reportText);
end

function [report, lines] = CheckSet(set, legacyRoot)
    files = dir(fullfile(set.folder, 'S1', '*.mat'));
    files = files(~[files.isdir]);
    names = string({files.name});
    checks = repmat(EmptyFileCheck(), 1, numel(files));
    branches = cell(1, numel(files));
    lines = cell(0, 1);
    for k = 1:numel(files)
        path = fullfile(files(k).folder, files(k).name);
        [checks(k), branches{k}, fileLines] = CheckFile(path, files(k).name, set.P);
        lines = [lines; fileLines]; %#ok<AGROW>
    end

    computed = [checks.passData] & string({checks.derivedFrom}) == "";
    [passCoverage, coverageLines] = CheckCoverage(set, checks(computed));
    lines = [lines; coverageLines];
    for k = find([checks.passData])
        if computed(k)
            images = [checks.passData] & string({checks.derivedFrom}) == names(k);
            checks(k).passRename = nnz(images) == 1;
            if ~checks(k).passRename
                lines{end + 1, 1} = sprintf('  %s | expected one stored hind image, found %d | pass 0', ...
                    names(k), nnz(images)); %#ok<AGROW>
            end
            continue;
        end

        source = find(names == checks(k).derivedFrom & computed);
        if isempty(source)
            lines{end + 1, 1} = sprintf('  %s | computed source %s is missing or invalid | pass 0', ...
                names(k), checks(k).derivedFrom); %#ok<AGROW>
            continue;
        end
        [checks(k).passRename, checks(k).maxRenameError, checks(k).maxSlide, renameLine] = ...
            CheckRename(names(k), branches{k}, branches{source});
        lines{end + 1, 1} = renameLine; %#ok<AGROW>
    end

    passFiles = ~isempty(files) && all([checks.passColumns]);
    passRename = ~isempty(files) && all([checks.passRename]);
    passLegacy = true;
    passTransitions = true;
    if strcmp(set.name, '10_20_2')
        [passLegacy, passTransitions, legacyLines] = CheckLegacy(names, checks, branches, legacyRoot);
        lines = [lines; legacyLines];
    end
    report = struct('name', set.name, 'files', checks, 'passCoverage', passCoverage, ...
        'passFiles', passFiles, 'passRename', passRename, 'passLegacy', passLegacy, ...
        'passTransitions', passTransitions, ...
        'passAll', passCoverage && passFiles && passRename && passLegacy && passTransitions);
    lines{end + 1, 1} = sprintf('  Set passes %d', report.passAll);
end

function [pass, lines] = CheckCoverage(set, computed)
    pass = true;
    lines = cell(0, 1);
    ids = string({computed.id});
    other = find(ismember(ids, ["PC", "PC-W"]));
    for k = 1:numel(set.branches)
        id = string(set.branches(k).id);
        if any(ids == id)
            continue;
        end
        % A contained walking or running pace recipe has no separate file.
        if ismember(id, ["PC", "PC-W"])
            included = find(arrayfun(@(file) any(regexprep(file.labels, '^PCIP', 'PC') == id), ...
                computed(other)), 1);
            if ~isempty(included)
                lines{end + 1, 1} = sprintf('  %s shown within %s', ...
                    id, computed(other(included)).name); %#ok<AGROW>
                continue;
            end
        end
        lines{end + 1, 1} = sprintf('  Missing computed branch %s | pass 0', id); %#ok<AGROW>
        pass = false;
    end
end

function check = EmptyFileCheck()
    check = struct('name', '', 'id', '', 'derivedFrom', '', 'columns', 0, ...
        'speeds', zeros(1, 0), 'labels', strings(1, 0), 'footfallSequences', strings(1, 0), ...
        'stopFlags', strings(1, 0), 'maxResidual', NaN, 'maxSymmetryDefect', NaN, ...
        'maxPairDefect', NaN, 'maxRenameError', NaN, 'maxSlide', NaN, 'passData', false, ...
        'passParameters', false, 'passResidual', false, 'passSymmetry', false, ...
        'passPairing', false, 'passPolish', false, 'passSection', false, ...
        'passRename', false, 'passColumns', false);
end

function [check, data, lines] = CheckFile(path, name, P)
    check = EmptyFileCheck();
    check.name = name;
    data = [];
    try
        data = load(path);
        R = data.results;
        assert(ValidResults(R), 'Expected finite, nonempty 29-row results.');
        check.id = char(data.branch_id);
        check.derivedFrom = char(data.derived_from);
        assert(isrow(check.id) && (isempty(check.derivedFrom) || isrow(check.derivedFrom)), ...
            'Expected a branch ID and a single computed-source filename.');
        check.stopFlags = reshape(string(data.flags), 1, []);
        assert(numel(check.stopFlags) == 2 && all(strlength(check.stopFlags) > 0), ...
            'Expected stop flags for both directions.');

        N = size(R, 2);
        check.columns = N;
        check.speeds = NaN(1, N);
        check.labels = strings(1, N);
        sequences = strings(1, N);
        residuals = Inf(1, N);
        symmetric = false(1, N);
        symmetryDefects = NaN(1, N);
        pairDefects = NaN(1, N);
        for j = 1:N
            residuals(j) = ResidualNorm(R(:, j));
            [~, check.labels(j), ~, ~, gait] = Gait_Identification(R(:, j));
            check.speeds(j) = gait.meanSpeed;
            sequences(j) = string(gait.footfallSequence);
            symmetric(j) = gait.symmetric;
            symmetryDefects(j) = gait.symmetryDefect;
            pairDefects(j) = gait.pairDefect;
        end
        check.footfallSequences = unique(sequences, 'stable');
        polishStatuses = string({data.polish_info.status});
        sectionStatuses = string({data.section_info.status});
        check.passData = all(isfinite(check.speeds));
        check.passParameters = all(R(23:29, :) == P(:), 'all');
        check.passResidual = all(residuals <= 1e-9);
        check.passSymmetry = all(symmetric & symmetryDefects <= 1e-10);
        needsPairing = startsWith(check.id, 'PC') || startsWith(check.id, 'TR');
        check.passPairing = ~needsPairing || all(pairDefects <= 1e-10);
        check.passPolish = numel(polishStatuses) == N && ...
            all(ismember(polishStatuses, ["polished", "unchanged"]));
        check.passSection = numel(sectionStatuses) == N && ...
            all(ismember(sectionStatuses, ["canonical", "shifted"]));
        check.maxResidual = max(residuals);
        check.maxSymmetryDefect = max(symmetryDefects);
        check.maxPairDefect = max(pairDefects);
        check.passColumns = check.passData && check.passParameters && check.passResidual && ...
            check.passSymmetry && check.passPairing && check.passPolish && check.passSection;

        displaySequences = check.footfallSequences;
        displaySequences(displaySequences == "") = "(none)";
        lines = {
            sprintf('  %s | %d columns | speed %.6g to %.6g | footfall %s', ...
                name, N, min(check.speeds), max(check.speeds), strjoin(displaySequences, ', '));
            sprintf('    Label runs | %s', LabelRuns(check.labels, check.speeds));
            sprintf('    Stop flags | %s | %s', check.stopFlags(1), check.stopFlags(2));
            sprintf(['    Max residual %.6g (pass %d), symmetry defect %.6g (pass %d), ' ...
                'pair defect %.6g (checked %d, pass %d)'], check.maxResidual, check.passResidual, ...
                check.maxSymmetryDefect, check.passSymmetry, check.maxPairDefect, ...
                needsPairing, check.passPairing);
            sprintf(['    Polish %d/%d rejected (pass %d) | section %d/%d accepted (pass %d) | ' ...
                'parameters pass %d | finite speeds %d | file checks pass %d'], ...
                nnz(polishStatuses == "rejected"), N, check.passPolish, ...
                nnz(ismember(sectionStatuses, ["canonical", "shifted"])), N, check.passSection, ...
                check.passParameters, check.passData, check.passColumns)};
    catch ME
        check.passData = false;
        check.passColumns = false;
        lines = {sprintf('  %s | %s | pass 0', name, ME.message)};
    end
end

function ok = ValidResults(results)
    ok = isnumeric(results) && isreal(results) && ismatrix(results) && ...
        size(results, 1) == 29 && ~isempty(results) && all(isfinite(results), 'all');
end

function value = ResidualNorm(column)
    value = Inf;
    try
        residual = Quadrupedal_ZeroFun_v2(column(1:22).', column(23:29).', 'skipSolve');
        if ~isempty(residual) && isreal(residual) && all(isfinite(residual))
            value = norm(residual, inf);
        end
    catch
        % A failed stride evaluation fails the residual check.
    end
end

function runs = LabelRuns(labels, speeds)
    edges = [1, find(labels(1:end-1) ~= labels(2:end)) + 1, numel(labels) + 1];
    runs = strings(1, numel(edges) - 1);
    for k = 1:numel(runs)
        first = edges(k);
        last = edges(k+1) - 1;
        band = speeds(first:last);
        runs(k) = sprintf('%s x%d [%.6g, %.6g]', labels(first), last-first+1, min(band), max(band));
    end
    runs = strjoin(runs, ' | ');
end

function [pass, maxError, maxSlide, line] = CheckRename(name, image, computed)
    pass = false;
    maxError = NaN;
    maxSlide = NaN;
    try
        assert(strcmp(image.swap, 'hind'), 'Expected swap = ''hind''.');
        N = size(image.results, 2);
        assert(N >= 2 && N == size(computed.results, 2), ...
            'Image and source must have the same column count and at least two columns.');
        expected = RenameLegs(computed.results, 'hind');
        reference = expected(1:22, :);
        % Centered secants in the interior and one-sided secants at the ends.
        tangent = [reference(:, 2) - reference(:, 1), ...
            reference(:, 3:end) - reference(:, 1:end-2), reference(:, end) - reference(:, end-1)];
        lengths = vecnorm(tangent, 2, 1);
        assert(all(isfinite(lengths) & lengths > 0), 'Cannot estimate a finite nonzero tangent at every column.');
        tangent = tangent ./ lengths;
        difference = image.results(1:22, :) - reference;
        slide = sum(tangent .* difference, 1);
        errorNorms = vecnorm(difference - tangent .* slide, inf, 1);
        maxError = max(errorNorms);
        maxSlide = max(abs(slide));
        pass = all(errorNorms <= 1e-8);
        line = sprintf('  %s vs renamed source | max transverse error %.6g (<= 1e-8), max slide %.6g | pass %d', ...
            name, maxError, maxSlide, pass);
    catch ME
        line = sprintf('  %s vs renamed source | %s | pass 0', name, ME.message);
    end
end

function [pass, passTransitions, lines] = CheckLegacy(names, checks, branches, legacyRoot)
    targetFiles = ["PC_10_20_2.mat", "TR_10_20_2.mat", "TL_10_20_2.mat"];
    targetIds = ["PC", "TR", "TL"];
    targetSources = ["", "PC_10_20_2.mat", ""];
    legacyFiles = ["Pace_10_20_2.mat", "Trot_10_20_2.mat", "Tolt_10_20_2.mat"];
    pass = true;
    passTransitions = false;
    lines = cell(0, 1);
    for k = 1:numel(targetFiles)
        match = find(names == targetFiles(k) & [checks.passData], 1);
        try
            assert(~isempty(match), 'Missing or invalid rebuilt file.');
            assert(strcmp(checks(match).id, targetIds(k)) && ...
                strcmp(checks(match).derivedFrom, targetSources(k)), ...
                'Unexpected branch ID or computed source.');
            data = load(fullfile(legacyRoot, legacyFiles(k)), 'results');
            assert(ValidResults(data.results) && size(data.results, 2) >= 2, ...
                'Expected at least two finite legacy columns.');
            [legacy, section] = PoincareSectionRegulation(data.results);
            assert(all(ismember({section.status}, {'canonical', 'shifted'})), ...
                'Legacy reference could not be written at its canonical apex.');
            legacySpeeds = NaN(1, size(legacy, 2));
            for j = 1:numel(legacySpeeds)
                legacy(1:22, j) = EventTimingRegulation(legacy(1:22, j));
                [~, ~, ~, ~, gait] = Gait_Identification(legacy(:, j));
                legacySpeeds(j) = gait.meanSpeed;
            end
            assert(all(isfinite(legacySpeeds)), 'Nonfinite speed in legacy reference.');

            speeds = checks(match).speeds;
            inRange = speeds >= min(legacySpeeds) & speeds <= max(legacySpeeds);
            assert(any(inRange), 'No rebuilt column lies inside the legacy speed range.');
            distances = PolylineDistances(branches{match}.results(1:22, inRange), legacy(1:22, :));
            stats = [median(distances), prctile(distances, 95), max(distances)];
            ok = all(isfinite(distances)) && stats(1) <= 1e-4 && stats(2) <= 1e-3;
            pass = pass && ok;
            lines{end + 1, 1} = sprintf(['  %s vs %s | %d/%d inside legacy speed range | ' ...
                'distance median %.6g (<= 1e-4), p95 %.6g (<= 1e-3), max %.6g | pass %d'], ...
                targetFiles(k), legacyFiles(k), nnz(inRange), numel(speeds), stats(1), stats(2), stats(3), ok); %#ok<AGROW>
            if k == 3
                [passTransitions, transitionLines] = CheckTransitions(checks(match).labels, speeds, inRange);
                lines = [lines; transitionLines]; %#ok<AGROW>
            end
        catch ME
            pass = false;
            lines{end + 1, 1} = sprintf('  %s vs %s | %s | pass 0', ...
                targetFiles(k), legacyFiles(k), ME.message); %#ok<AGROW>
        end
    end
end

function [pass, lines] = CheckTransitions(labels, speeds, inRange)
    types = ["TL-W", "TL-A", "TL"];
    targets = [0.84, 3.40];
    % Use adjacent stored columns even if the legacy speed mask has gaps.
    eligiblePairs = inRange(1:end-1) & inRange(2:end);
    pass = true;
    lines = cell(numel(targets), 1);
    for k = 1:numel(targets)
        first = find(eligiblePairs & labels(1:end-1) == types(k) & labels(2:end) == types(k+1), 1);
        if isempty(first)
            lines{k} = sprintf('  First %s -> %s | missing | pass 0', types(k), types(k+1));
            pass = false;
            eligiblePairs = false(size(eligiblePairs));
            continue;
        end
        eligiblePairs(1:first) = false;
        bracket = speeds(first:first+1);
        estimate = mean(bracket);
        ok = estimate >= targets(k) - 0.02 && estimate <= targets(k) + 0.02;
        pass = pass && ok;
        lines{k} = sprintf(['  First %s -> %s | speed [%.6g, %.6g], midpoint %.6g ' ...
            '(target %.2f +/- 0.02) | pass %d'], ...
            types(k), types(k+1), bracket(1), bracket(2), estimate, targets(k), ok);
    end
end

function distances = PolylineDistances(points, vertices)
    starts = vertices(:, 1:end-1);
    edges = diff(vertices, 1, 2);
    squaredLengths = sum(edges.^2, 1);
    % A repeated vertex contributes its point distance.
    squaredLengths(squaredLengths == 0) = 1;
    distances = NaN(1, size(points, 2));
    for j = 1:numel(distances)
        offsets = points(:, j) - starts;
        fractions = max(0, min(1, sum(offsets .* edges, 1) ./ squaredLengths));
        distances(j) = min(vecnorm(offsets - edges .* fractions, 2, 1));
    end
end
