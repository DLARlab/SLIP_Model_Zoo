function report = CheckCouplets(setNames, outFile)
%CHECKCOUPLETS Verify Phase 4 couplet and in-place branches and write a report.
%   REPORT = CheckCouplets(SETNAMES, OUTFILE) checks a string array of set
%   names or "all", prints the report and writes it to OUTFILE.
%   Run from SLIP_Quadruped with Sym_Build and the four shared tool folders
%   on the path. REPORT contains per-set, per-group and per-file pass flags.
%   It checks chart continuity (passChart), compares zero-speed ends over
%   all apex charts, and reports any endpoint overhangs in ray coverage.

    sets = SymSets();
    setNames = string(setNames);
    if ~(isscalar(setNames) && setNames == "all")
        assert(~isempty(setNames), 'Select at least one set or use "all".');
        [found, index] = ismember(setNames, string({sets.name}));
        assert(all(found(:)), 'Unknown symmetrical set(s) %s.', ...
            strjoin(setNames(~found), ', '));
        sets = sets(unique(index(:).', 'stable'));
    end

    lines = {'CheckCouplets';
        'Polyline distances use the Euclidean norm on rows 1:22.';
        'Ray members use tracked apexes and wrapped events, with bounded endpoint overhangs.'};
    for k = 1:numel(sets)
        [reports(k), setLines] = CheckSet(sets(k)); %#ok<AGROW>
        lines = [lines; {sets(k).name}; setLines]; %#ok<AGROW>
    end
    report = struct('sets', reports, 'passCoverage', all([reports.passCoverage]), ...
        'passFiles', all([reports.passFiles]), 'passRename', all([reports.passRename]), ...
        'passMembers', all([reports.passMembers]), 'passLandings', all([reports.passLandings]), ...
        'passInPlace', all([reports.passInPlace]), 'passAll', all([reports.passAll]));
    lines{end + 1, 1} = sprintf('All checks pass %d', report.passAll);

    [fid, message] = fopen(outFile, 'wt');
    assert(fid ~= -1, 'Cannot open %s for writing: %s', char(outFile), message);
    closeFile = onCleanup(@() fclose(fid));
    reportText = strjoin(lines, newline);
    fprintf(fid, '%s\n', reportText);
    fprintf('%s\n', reportText);
end

function [report, lines] = CheckSet(set)
    files = repmat(EmptyFileCheck(), 1, 0);
    branches = cell(1, 0);
    lines = cell(0, 1);
    for continuum = {'S0', 'S1'}
        folder = fullfile(set.folder, continuum{1});
        entries = [dir(fullfile(folder, 'APC*.mat')); dir(fullfile(folder, 'ATR*.mat'))];
        for k = find(~[entries.isdir])
            name = entries(k).name;
            [fileCheck, branch, fileLines] = CheckFile(set, continuum{1}, name, name(1:3));
            files(end+1) = fileCheck; %#ok<AGROW>
            branches{end+1} = branch; %#ok<AGROW>
            lines = [lines; fileLines]; %#ok<AGROW>
        end
    end

    names = string({files.name});
    continua = string({files.continuum});
    sources = string({files.derivedFrom});
    computed = [files.passData] & sources == "";
    imageFor = zeros(1, numel(files));
    for k = find(computed)
        image = find([files.passData] & sources == names(k) & continua == continua(k));
        if numel(image) ~= 1 || names(image) ~= ImageName(files(k).name)
            lines{end+1, 1} = sprintf('  %s | expected one hind image named %s | pass 0', ...
                names(k), ImageName(files(k).name)); %#ok<AGROW>
            continue;
        end
        imageFor(k) = image;
        [files(k).passRename, files(k).maxRenameError, renameLine] = ...
            CheckRename(files(image).name, branches{image}, branches{k});
        files(image).passRename = files(k).passRename;
        files(image).maxRenameError = files(k).maxRenameError;
        lines{end+1, 1} = renameLine; %#ok<AGROW>
        if xor(strcmp(branches{k}.end_type, 'landing'), strcmp(branches{image}.end_type, 'landing'))
            files(k).passLanding = false;
            files(image).passLanding = false;
            lines{end+1, 1} = sprintf('  %s vs %s | landing must be present in both files | pass 0', ...
                names(k), names(image)); %#ok<AGROW>
        end
    end
    for k = find([files.passData] & ~computed & ~ismember(1:numel(files), imageFor))
        lines{end+1, 1} = sprintf('  %s | matching computed source %s is missing or invalid | pass 0', ...
            names(k), sources(k)); %#ok<AGROW>
    end
    for k = find([files.passData])
        if strcmp(branches{k}.end_type, 'landing')
            [passLanding, landingLine] = CheckLanding(set, files(k), branches{k});
            files(k).passLanding = files(k).passLanding && passLanding;
            lines{end+1, 1} = landingLine; %#ok<AGROW>
        end
    end

    groups = repmat(EmptyGroupCheck(), 1, 0);
    passInventory = true;
    try
        inventory = CoupletRays(set.name);
    catch ME
        inventory = [];
        passInventory = false;
        lines{end+1, 1} = sprintf('  Couplet ray inventory | %s | pass 0', ME.message);
    end
    [references, referenceLines] = CoverageReferences(files, branches);
    lines = [lines; referenceLines];
    for k = 1:numel(inventory)
        [groups(k), groupLines] = CheckGroup(inventory(k), references);
        lines = [lines; groupLines]; %#ok<AGROW>
    end

    [inPlace, inPlaceLines] = CheckInPlace(set);
    lines = [lines; inPlaceLines];
    report = struct('name', set.name, 'groups', groups, 'files', files, 'inPlace', inPlace, ...
        'passCoverage', passInventory && all([groups.passCoverage]), ...
        'passFiles', all([files.passColumns]) && all([inPlace.passChart]), ...
        'passRename', all([files.passRename]), ...
        'passMembers', all([groups.passMembers]), 'passLandings', all([files.passLanding]), ...
        'passInPlace', all([inPlace.passColumns]) && all([inPlace.passRename]));
    report.passAll = report.passCoverage && report.passFiles && report.passRename && ...
        report.passMembers && report.passLandings && report.passInPlace;
    lines{end+1, 1} = sprintf('  Set passes %d', report.passAll);
end

function check = EmptyFileCheck()
    check = struct('name', '', 'continuum', '', 'gaitClass', '', 'derivedFrom', '', ...
        'endType', '', 'offsetRange', [NaN, NaN], ...
        'columns', 0, 'stopFlags', strings(1, 0), 'maxResidual', NaN, 'maxAbsSpeed', NaN, ...
        'maxPairDefect', NaN, 'maxSymmetryDefect', NaN, 'maxRenameError', NaN, ...
        'rejectedColumns', [], 'unanchoredColumns', [], ...
        'firstMovingColumn', [], 'zeroEndDistance', NaN, 'sourceEndDistance', NaN, ...
        'zeroEndApexPhase', NaN, 'sourceEndApexPhase', NaN, 'zeroEndTolerance', NaN, ...
        'maxChartRatio', NaN, 'maxChartColumn', [], 'chartSwitchCount', 0, ...
        'passData', false, 'passResidual', false, 'passSpeed', false, ...
        'passPairing', false, 'passSymmetry', false, 'passSection', false, ...
        'passChart', false, 'passColumns', false, 'passRename', false, 'passLanding', true);
end

function [check, data, lines] = CheckFile(set, continuum, name, gaitClass)
    check = EmptyFileCheck();
    check.name = name;
    check.continuum = continuum;
    check.gaitClass = gaitClass;
    path = fullfile(set.folder, continuum, name);
    couplet = ismember(string(gaitClass), ["APC", "ATR"]);
    data = [];
    try
        assert(isfile(path), 'Missing file.');
        data = load(path);
        R = data.results;
        assert(ValidResults(R) && all(R(23:29, :) == set.P(:), 'all'), ...
            'Expected finite 29-row results with positive periods at the set parameters.');
        check.derivedFrom = char(data.derived_from);
        assert(strcmp(data.gait_class, gaitClass) && ...
            (isempty(check.derivedFrom) || isrow(check.derivedFrom)), ...
            'Unexpected gait class or computed-source name.');
        N = size(R, 2);
        check.columns = N;
        check.stopFlags = reshape(string(data.flags), 1, []);
        polish = reshape(string({data.polish_info.status}), 1, []);
        sections = reshape(string({data.section_info.status}), 1, []);
        assert(numel(polish) == N && all(ismember(polish, ["polished", "unchanged", "rejected"])), ...
            'Expected one known polish status per column.');
        check.rejectedColumns = find(polish == "rejected");

        residuals = Inf(1, N);
        speeds = NaN(1, N);
        for j = 1:N
            [residuals(j), speeds(j)] = EvaluateOrbit(R(:, j));
        end
        check.maxResidual = max(residuals);
        check.maxAbsSpeed = max(abs(speeds), [], 'includemissing');
        check.passResidual = all(residuals <= 1e-9);
        isImage = ~isempty(check.derivedFrom);
        [check.passSection, check.unanchoredColumns] = CheckSections( ...
            sections, residuals, data, isImage);
        check.passSpeed = all(isfinite(speeds)) && ...
            (~strcmp(continuum, 'S0') || all(abs(speeds) <= 1e-6));
        check.firstMovingColumn = find(abs(speeds) > 1e-6, 1);
        [check.maxChartRatio, check.maxChartColumn] = ChartStepRatio(R);
        check.passChart = check.maxChartRatio <= 20;
        if isfield(data, 'chart_switches')
            check.chartSwitchCount = numel(data.chart_switches);
        end

        if couplet
            allowedEnds = ["landing", "return", "rest", "grazing", "jump", "height", "speed", ...
                "closed", "negative speed", "column limit", "numerical"];
            assert(ismember(string(data.end_type), allowedEnds) && ...
                numel(data.offsets) == N && numel(data.partner_offsets) == N && ...
                all(isfinite(data.offsets(:))) && all(isfinite(data.partner_offsets(:))), ...
                'Expected an end type and finite offsets for every column.');
            [pairDefects, offsets, partner] = CoupletGeometry(R, gaitClass);
            eligible = polish ~= "rejected";
            check.maxPairDefect = max([0, pairDefects(eligible)]);
            check.passPairing = all(pairDefects(eligible) <= 1e-10);
            check.passSymmetry = true;
            % Verify saved phase data on the circle.
            assert(all(abs(WrapPhase(offsets - reshape(data.offsets, 1, []))) <= 1e-10) && ...
                all(abs(WrapPhase(partner - reshape(data.partner_offsets, 1, []))) <= 1e-10), ...
                'Saved offsets disagree with the timings.');
            detailLines = {sprintf(['    Couplet defect %.6g strides across %d columns (pass %d) | ' ...
                '%d rejected columns %s'], check.maxPairDefect, nnz(eligible), check.passPairing, ...
                numel(check.rejectedColumns), mat2str(check.rejectedColumns))};
            check.endType = data.end_type;
            check.offsetRange = [min(offsets), max(offsets)];
            detailLines = [detailLines; CoupletEndLines(data, check.offsetRange)];
            passExtra = true;
        else
            [check, passExtra, detailLines] = CheckInPlaceColumns(check, data, R);
        end
        if isImage
            detailLines = [{sprintf('    Unanchored columns %d', numel(check.unanchoredColumns))}; detailLines];
        end
        chartLine = sprintf('    Max chart step ratio %.6g after column %s | chart switches %d | pass %d', ...
            check.maxChartRatio, mat2str(check.maxChartColumn), check.chartSwitchCount, check.passChart);
        check.passData = true;
        check.passColumns = check.passResidual && check.passSpeed && check.passPairing && ...
            check.passSymmetry && check.passSection && check.passChart && passExtra;
        lines = [
            {sprintf(['  %s/%s | %d columns | max residual %.6g (pass %d) | ' ...
            'max |speed| %.6g (pass %d) | section pass %d | column checks pass %d'], ...
            continuum, name, N, check.maxResidual, check.passResidual, check.maxAbsSpeed, ...
            check.passSpeed, check.passSection, check.passColumns)};
            {chartLine}; detailLines];
    catch ME
        check.passData = false;
        check.passColumns = false;
        lines = {sprintf('  %s/%s | %s | pass 0', continuum, name, ME.message)};
    end
end

function [maximum, column] = ChartStepRatio(R)
    steps = vecnorm(diff(R(1:13, :), 1, 2), inf, 1);
    count = numel(steps);
    maximum = 0;
    column = [];
    if count < 2
        % There is no neighbouring step against which to compare.
        return;
    end
    ratios = zeros(1, count);
    for j = 1:count
        neighbours = steps([max(1, j-3):j-1, j+1:min(count, j+3)]);
        reference = median(neighbours);
        if steps(j) > 0
            % A positive step beside a zero median has an infinite ratio.
            ratios(j) = steps(j) / reference;
        end
    end
    [maximum, column] = max(ratios);
end

function [pass, unanchored] = CheckSections(sections, residuals, data, isImage)
    unanchored = zeros(1, 0);
    good = ismember(sections, ["canonical", "shifted"]);
    pass = numel(sections) == numel(residuals) && all(good);
    if ~isImage || numel(sections) ~= numel(residuals)
        return;
    end

    failed = sections == "polish-failed";
    unanchored = reshape(find(failed), 1, []);
    listed = zeros(1, 0);
    if isfield(data, 'unanchored_columns')
        listed = data.unanchored_columns;
    end
    % Match the full list of failed re-anchors, including its multiplicity.
    % Earlier image files omit the list and must have no such failures.
    pass = isnumeric(listed) && isreal(listed) && (isempty(listed) || isvector(listed)) && ...
        isequal(sort(reshape(double(listed), 1, [])), unanchored) && ...
        all(good | failed) && all(residuals(unanchored) <= 1e-9);
end

function ok = ValidResults(R)
    ok = isnumeric(R) && isreal(R) && ismatrix(R) && size(R, 1) == 29 && ...
        ~isempty(R) && all(isfinite(R), 'all') && all(R(22, :) > 0);
end

function [value, speed] = EvaluateOrbit(column)
    value = Inf;
    speed = NaN;
    try
        [r, t, Y] = Quadrupedal_ZeroFun_v2(column(1:22).', column(23:29).', 'skipSolve');
        if numel(r) == 22 && isreal(r) && all(isfinite(r(:)))
            value = norm(r(:), inf);
        end
        if ~isempty(t) && isreal(t) && all(isfinite(t(:))) && t(end) > t(1) && ...
                ~isempty(Y) && isreal(Y) && all(isfinite(Y(:)))
            speed = (Y(end, 1) - Y(1, 1)) / (t(end) - t(1));
        end
    catch
        % A failed stride cannot pass the numerical checks.
    end
end

function [defect, offsets, partner] = CoupletGeometry(R, gaitClass)
    period = R(22, :);
    td = mod(R(14:2:20, :), period);
    lo = mod(R(15:2:21, :), period);
    mid = td + mod(lo - td, period)/2;
    if strcmp(gaitClass, 'APC')
        left = [1, 3]; right = [2, 4];
        offsets = WrapPhase((mid(3, :) - mid(1, :)) ./ period);
        partner = WrapPhase((mid(4, :) - mid(2, :)) ./ period);
    else
        left = [1, 2]; right = [4, 3];
        offsets = WrapPhase((mid(2, :) - mid(1, :)) ./ period);
        partner = WrapPhase((mid(3, :) - mid(4, :)) ./ period);
    end
    differences = [td(right, :) - td(left, :); lo(right, :) - lo(left, :)];
    defect = max(abs(WrapPhase(differences ./ period)), [], 1);
end

function phase = WrapPhase(phase)
    phase = rem(phase, 1);
    high = phase >= 0.5;
    low = phase < -0.5;
    phase(high) = phase(high) - 1;
    phase(low) = phase(low) + 1;
end

function name = ImageName(name)
    other = 'APC';
    if startsWith(name, 'APC')
        other = 'ATR';
    end
    name = [other name(4:end-4) '_hind.mat'];
end

function [pass, maxError, line] = CheckRename(name, image, computed)
    pass = false;
    maxError = NaN;
    try
        assert(strcmp(image.swap, 'hind'), 'Expected swap = ''hind''.');
        N = size(image.results, 2);
        assert(N >= 2 && N == size(computed.results, 2), ...
            'Image and source must have the same column count and at least two columns.');
        expected = RenameLegs(computed.results, 'hind');
        for j = 1:N
            % Preserve exact matches, including unanchored renamed columns.
            anchor = image.results(:, j);
            original = expected(:, j);
            if isequal(original, anchor)
                continue;
            end
            [candidate, matched] = MatchApex(original, anchor);
            if matched
                % Target regulation can prefer a different, regular apex.
                phase = anchor(14)/anchor(22);
                originalGap = abs(WrapPhase(original(14)/original(22) - phase));
                candidateGap = abs(WrapPhase(candidate(14)/candidate(22) - phase));
                if candidateGap <= originalGap
                    expected(:, j) = candidate;
                end
            end
        end
        reference = expected(1:22, :);
        tangent = [reference(:, 2) - reference(:, 1), ...
            reference(:, 3:end) - reference(:, 1:end-2), reference(:, end) - reference(:, end-1)];
        lengths = vecnorm(tangent, 2, 1);
        assert(all(isfinite(lengths) & lengths > 0), ...
            'Cannot estimate a finite nonzero tangent at every column.');
        tangent = tangent ./ lengths;
        difference = image.results(1:22, :) - reference;
        slide = sum(tangent .* difference, 1);
        errors = vecnorm(difference - tangent .* slide, inf, 1);
        maxError = max(errors);
        pass = all(errors <= 1e-8);
        line = sprintf('  %s vs hind image | max transverse error %.6g | max slide %.6g | pass %d', ...
            name, maxError, max(abs(slide)), pass);
    catch ME
        line = sprintf('  %s vs hind image | %s | pass 0', name, ME.message);
    end
end

function check = EmptyGroupCheck()
    check = struct('computedName', '', 'members', [], ...
        'passCoverage', false, 'passMembers', false);
end

function [check, lines] = CheckGroup(group, references)
    check = EmptyGroupCheck();
    check.computedName = group.computedName;
    header = sprintf('  %s %s %s | crossing energy %.9g, speed %.9g | default ray %s', ...
        group.continuum, group.parent, mat2str(group.columns), group.crossingEnergy, ...
        group.crossingSpeed, group.computedName);
    candidates = references(strcmp({references.continuum}, group.continuum));
    [check.members, check.passCoverage, memberLines] = CheckMembers(group.members, candidates);
    check.passMembers = check.passCoverage;
    lines = [{header}; memberLines; {sprintf('    Group coverage pass %d', check.passCoverage)}];
end

function ok = GoodSection(status)
    ok = ismember(string(status), ["canonical", "shifted"]);
end

function [references, lines] = CoverageReferences(files, branches)
    references = struct('name', {}, 'continuum', {}, 'representation', {}, 'vertices', {});
    lines = cell(0, 1);
    for k = find([files.passData])
        results = branches{k}.results;
        reference = struct('name', files(k).name, 'continuum', files(k).continuum, ...
            'representation', 'stored', 'vertices', results(1:22, :));
        references(end+1) = reference; %#ok<AGROW>
        try
            mirror = RenameLegs(results, 'both');
            assert(ValidResults(mirror), 'Mirror has invalid results.');
            mirror = TrackApex(mirror, []);
            reference.representation = 'both mirror';
            reference.vertices = mirror(1:22, :);
            references(end+1) = reference; %#ok<AGROW>
        catch ME
            lines{end+1, 1} = sprintf('  %s/%s | both mirror unavailable for coverage | %s', ...
                files(k).continuum, files(k).name, ME.message); %#ok<AGROW>
        end
    end
end

function [checks, pass, lines] = CheckMembers(members, references)
    checks = repmat(struct('name', '', 'coveringFile', '', 'closestFile', '', ...
        'reference', '', 'distances', [], 'clamped', [], 'max', NaN, 'median', NaN, ...
        'interiorMax', NaN, 'overhangMax', NaN, 'startOverhang', 0, 'endOverhang', 0, ...
        'interiorClamps', 0, 'stateJump', [], 'pass', false), 1, numel(members));
    lines = cell(numel(members), 1);
    for k = 1:numel(members)
        member = members(k);
        checks(k).name = member.name;
        try
            assert(~isempty(references), 'No stored couplet files in this continuum.');
            data = load(member.file, 'results');
            assert(ValidResults(data.results), 'Ray has invalid results.');
            [ray, sections] = PoincareSectionRegulation(data.results);
            cut = StateJump(ray);
            checks(k).stateJump = cut;
            if ~isempty(cut)
                ray = ray(:, 1:cut.column);
                sections = sections(1:cut.column);
            end
            assert(all(GoodSection({sections.status})), 'Ray does not regulate to its canonical apex.');
            ray = TrackApex(ray, []);
            for j = 1:size(ray, 2)
                ray(1:22, j) = EventTimingRegulation(ray(1:22, j));
            end
            % A single stored polyline or mirror must cover the entire ray.
            bestScore = [Inf, Inf];
            bestPass = false;
            for j = 1:numel(references)
                [distances, clamped] = PolylineDistances(ray(1:22, :), references(j).vertices);
                [score, leading, trailing, interiorClamps] = OverhangMetrics(distances, clamped);
                candidatePass = score(1) <= 1e-3 && score(2) <= 1e-2 && interiorClamps == 0;
                improves = score(1) < bestScore(1) || ...
                    (score(1) == bestScore(1) && score(2) < bestScore(2));
                if (candidatePass && ~bestPass) || (candidatePass == bestPass && improves)
                    bestScore = score;
                    bestPass = candidatePass;
                    checks(k).distances = distances;
                    checks(k).clamped = clamped;
                    checks(k).max = max(distances);
                    checks(k).median = median(distances);
                    checks(k).interiorMax = score(1);
                    checks(k).overhangMax = score(2);
                    checks(k).startOverhang = leading;
                    checks(k).endOverhang = trailing;
                    checks(k).interiorClamps = interiorClamps;
                    checks(k).closestFile = references(j).name;
                    checks(k).reference = references(j).representation;
                end
            end
            checks(k).pass = bestPass;
            match = 'closest';
            if checks(k).pass
                checks(k).coveringFile = checks(k).closestFile;
                match = 'covered by';
            end
            lines{k} = sprintf(['    Ray %s | %s %s (%s) | max %.9g, median %.9g | ' ...
                'interior max %.9g, overhang max %.9g | overhang start %d, end %d | ' ...
                'interior clamps %d | pass %d'], ...
                member.name, match, checks(k).closestFile, checks(k).reference, ...
                checks(k).max, checks(k).median, checks(k).interiorMax, checks(k).overhangMax, ...
                checks(k).startOverhang, checks(k).endOverhang, ...
                checks(k).interiorClamps, checks(k).pass);
        catch ME
            lines{k} = sprintf('    Ray %s | %s | pass 0', member.name, ME.message);
        end
        if ~isempty(checks(k).stateJump)
            lines{k} = sprintf('%s\n      %s', lines{k}, StateJumpLine(checks(k).stateJump));
        end
    end
    pass = ~isempty(checks) && all([checks.pass]);
end

function [score, leading, trailing, interiorClamps] = OverhangMetrics(distances, clamped)
    score = [max([0, distances(~clamped)]), max([0, distances(clamped)])];
    firstInterior = find(~clamped, 1);
    if isempty(firstInterior)
        % Count a completely clamped ray once, as a leading run.
        leading = numel(clamped);
        trailing = 0;
        interiorClamps = 0;
        return;
    end
    lastInterior = find(~clamped, 1, 'last');
    leading = firstInterior - 1;
    trailing = numel(clamped) - lastInterior;
    interiorClamps = nnz(clamped(firstInterior:lastInterior));
end

function line = StateJumpLine(cut)
    line = sprintf('cut at state jump column %d (dE %.9g, dT_rel %.9g)', ...
        cut.column, cut.dE, cut.dT_rel);
end

function lines = CoupletEndLines(data, offsetRange)
    lines = {sprintf('    End %s | offsets [%.9g, %.9g] | %s', ...
        data.end_type, offsetRange(1), offsetRange(2), data.end_evidence)};
    if isfield(data, 'jumps') && ~isempty(data.jumps)
        lines{end+1, 1} = sprintf('    Offset jumps after columns %s', mat2str(data.jumps));
    end
    if isfield(data, 'state_jump') && ~isempty(data.state_jump)
        lines{end+1, 1} = sprintf('    %s', StateJumpLine(data.state_jump));
    end
    if strcmp(data.end_type, 'landing')
        lines{end+1, 1} = JunctionLine('Junction', data.junction);
    elseif strcmp(data.end_type, 'return')
        returned = data.pronking_return;
        lines{end+1, 1} = sprintf('    Pronking return %s column %d | distance %.9g', ...
            returned.parent, returned.column, returned.distance);
    end
end

function line = JunctionLine(description, junction)
    line = sprintf(['    %s %s | polish %s | speed %.9g, energy %.9g | ' ...
        'offset %.9g, partner %.9g | couplet distance %.9g | %s column %.9g distance %.9g'], ...
        description, junction.label, junction.status, junction.mean_speed, junction.energy, ...
        junction.o, junction.partner_offset, junction.couplet_distance, ...
        junction.symmetric_file, junction.symmetric_column, junction.symmetric_distance);
    if isfield(junction, 'guess')
        line = sprintf('%s | guess %s', line, junction.guess);
    end
end

function [pass, line] = CheckLanding(set, check, data)
    pass = false;
    try
        junction = data.junction;
        X = junction.X;
        assert(ValidResults(X) && size(X, 2) == 1, 'Expected one valid junction column.');
        residual = EvaluateOrbit(X);
        [~, o, partner] = CoupletGeometry(X, check.gaitClass);
        phaseOK = abs(abs(o) - 0.5) <= 1e-6;
        points = X(1:22);
        if isfield(junction, 'X_chart') && ~isempty(junction.X_chart)
            chart = junction.X_chart;
            assert(ValidResults(chart) && size(chart, 2) == 1 && ...
                all(chart(23:29) == X(23:29)), 'Expected one valid junction column in the bracket chart.');
            points(:, 2) = chart(1:22);
        end
        coupletDistance = min(PolylineDistances(points, data.results(1:22, :)));
        [target, point] = LandingTarget(set, check, X);
        assert(isfile(target), 'Missing junction comparison branch %s.', target);
        stored = load(target, 'results');
        assert(ValidResults(stored.results), 'Invalid junction comparison branch %s.', target);
        mirror = RenameLegs(point, 'both');
        distances = PolylineDistances([point(1:22), mirror(1:22)], stored.results(1:22, :));
        targetDistance = min(distances);
        coupletOK = ~isempty(check.derivedFrom) || coupletDistance <= 1e-3;
        pass = strcmp(junction.status, 'polished') && GoodSection(junction.section_status) && ...
            residual <= 1e-9 && phaseOK && coupletOK && targetDistance <= 1e-3;
        [~, targetName, extension] = fileparts(target);
        line = sprintf(['  %s landing | polish %s, section %s, residual %.6g | ' ...
            'offset %.9g, partner %.9g | ' ...
            'couplet distance %.9g | %s%s distance %.9g | pass %d'], ...
            check.name, junction.status, junction.section_status, residual, o, partner, coupletDistance, ...
            targetName, extension, targetDistance, pass);
    catch ME
        line = sprintf('  %s landing | %s | pass 0', check.name, ME.message);
    end
end

function [target, point] = LandingTarget(set, check, point)
    if strcmp(check.continuum, 'S0')
        id = 'PCIP';
        if strcmp(check.gaitClass, 'ATR') && ~isempty(check.derivedFrom)
            id = 'TRIP';
        elseif strcmp(check.gaitClass, 'ATR')
            point = RenameLegs(point, 'hind');
        end
    elseif strcmp(check.gaitClass, 'APC')
        id = 'PC';
    else
        id = 'TR';
    end
    target = fullfile(set.folder, check.continuum, [id '_' set.name '.mat']);
end

function [checks, lines] = CheckInPlace(set)
    pc = ['PCIP_' set.name '.mat'];
    tr = ['TRIP_' set.name '.mat'];
    tl = ['TLIP_' set.name '.mat'];
    tlImage = ['TLIP_' set.name '_hind.mat'];
    names = {pc, tr};
    classes = {'PC', 'TR'};
    if strcmp(set.name, '10_20_1_ll0p8') || isfile(fullfile(set.folder, 'S0', tl)) || ...
            isfile(fullfile(set.folder, 'S0', tlImage))
        names = [names, {tl, tlImage}];
        classes = [classes, {'symmetric', 'symmetric'}];
    end

    checks = repmat(EmptyFileCheck(), 1, numel(names));
    lines = cell(0, 1);
    for k = 1:2:numel(names)
        [checks(k), computed, fileLines] = CheckFile(set, 'S0', names{k}, classes{k});
        [checks(k+1), image, imageLines] = CheckFile(set, 'S0', names{k+1}, classes{k+1});
        lines = [lines; fileLines; imageLines]; %#ok<AGROW>
        if checks(k).passData && checks(k+1).passData && ...
                isempty(checks(k).derivedFrom) && strcmp(checks(k+1).derivedFrom, names{k})
            [checks(k).passRename, checks(k).maxRenameError, renameLine] = ...
                CheckRename(names{k+1}, image, computed);
            checks(k+1).passRename = checks(k).passRename;
            checks(k+1).maxRenameError = checks(k).maxRenameError;
            lines{end+1, 1} = renameLine; %#ok<AGROW>
        else
            lines{end+1, 1} = sprintf('  %s vs %s | missing or invalid source or image | pass 0', ...
                names{k+1}, names{k}); %#ok<AGROW>
        end
    end
end

function [check, pass, lines] = CheckInPlaceColumns(check, data, R)
    N = size(R, 2);
    assert(numel(check.stopFlags) == 2 && all(strlength(check.stopFlags) > 0), ...
        'Expected two continuation stop flags.');
    labels = reshape(string(data.labels), 1, []);
    assert(numel(labels) == N, 'Expected one label per column.');
    energy = NaN(1, N);
    pairDefects = NaN(1, N);
    symmetryDefects = NaN(1, N);
    duties = NaN(1, N);
    for j = 1:N
        adm = ContactAdmissibility(R(:, j));
        energy(j) = adm.energy;
        [~, ~, ~, ~, gait] = Gait_Identification(R(:, j));
        pairDefects(j) = gait.pairDefect;
        symmetryDefects(j) = gait.symmetryDefect;
        duties(j) = min(gait.duty);
    end
    assert(all(isfinite(energy)), 'Could not determine the in-place energy range.');
    check.maxPairDefect = max(pairDefects, [], 'includemissing');
    check.maxSymmetryDefect = max(symmetryDefects, [], 'includemissing');
    check.passSymmetry = all(symmetryDefects <= 1e-10);
    check.passPairing = strcmp(check.gaitClass, 'symmetric') || all(pairDefects <= 1e-10);
    assert(isscalar(data.left_in_place) && ismember(data.left_in_place, [0, 1]), ...
        'Expected a scalar left_in_place flag.');
    X0 = data.zero_speed_end.X0;
    assert(isnumeric(X0) && isreal(X0) && iscolumn(X0) && ...
        ismember(numel(X0), [22, 29]) && all(isfinite(X0)), 'Expected one finite X0 column.');
    point = [X0(1:22); R(23:29, 1)];
    assert(ValidResults(point), 'Expected a positive period for X0.');
    source = load(data.seed_description.source_file, 'results');
    column = data.seed_description.column;
    validateattributes(column, {'numeric'}, ...
        {'scalar', 'integer', 'positive', '<=', size(source.results, 2)});
    sourcePoint = source.results(:, column);
    assert(ValidResults(sourcePoint) && all(sourcePoint(23:29) == point(23:29)), ...
        'Expected a valid zero-speed source column at the branch parameters.');
    if ~isempty(check.derivedFrom)
        sourcePoint = RenameLegs(sourcePoint, 'hind');
    end
    [check.zeroEndDistance, check.zeroEndApexPhase] = ApexInvariantDistance(point, R(1:22, :));
    [check.sourceEndDistance, check.sourceEndApexPhase] = ApexInvariantDistance(sourcePoint, R(1:22, :));
    check.zeroEndTolerance = max(1e-3, 0.1 * check.sourceEndDistance);
    pass = ~data.left_in_place && check.zeroEndDistance <= check.zeroEndTolerance;
    ll = R(26, 1);
    lines = {
        sprintf('    Label runs by energy | %s', LabelRuns(labels, energy));
        sprintf('    Energy [%.9g, %.9g] | stop flags %s | %s', ...
            min(energy), max(energy), check.stopFlags(1), check.stopFlags(2));
        sprintf(['    First column E - ll %.9g, min duty %.9g | ' ...
            'last column E - ll %.9g, min duty %.9g'], ...
            energy(1) - ll, duties(1), energy(end) - ll, duties(end));
        sprintf('    Symmetry defect %.6g (pass %d) | pair defect %.6g (pass %d)', ...
            check.maxSymmetryDefect, check.passSymmetry, check.maxPairDefect, check.passPairing);
        sprintf(['    left_in_place %d | first |speed| > 1e-6 %s | X0 distance %.9g | ' ...
            'source distance %.9g | tolerance max(1e-3, 0.1 * source distance) %.9g | pass %d'], ...
            data.left_in_place, mat2str(check.firstMovingColumn), check.zeroEndDistance, ...
            check.sourceEndDistance, check.zeroEndTolerance, pass)};
end

function runs = LabelRuns(labels, energy)
    starts = [1, find(labels(2:end) ~= labels(1:end-1)) + 1];
    stops = [starts(2:end) - 1, numel(labels)];
    runs = strings(1, numel(starts));
    for k = 1:numel(starts)
        band = energy(starts(k):stops(k));
        runs(k) = sprintf('%s x%d [%.9g, %.9g]', ...
            labels(starts(k)), numel(band), min(band), max(band));
    end
    runs = strjoin(runs, ' | ');
end

function [cut, energy] = StateJump(R, energy)
    % The prefix energy cache lets continuation reuse earlier measurements.
    if nargin < 2
        energy = zeros(1, 0);
    end
    cut = [];
    count = size(R, 2);
    if count < 3
        return; % No neighbouring step is available for the ratio.
    end
    for j = numel(energy)+1:count
        adm = ContactAdmissibility(R(:, j));
        energy(j) = adm.energy; %#ok<AGROW>
    end
    dE = abs(diff(energy));
    dT = abs(diff(R(22, :))) ./ R(22, 1:end-1);
    steps = vecnorm(diff(R(1:13, :), 1, 2), inf, 1);
    for j = find(dE > 1e-2 | dT > 1e-2)
        neighbours = [steps(max(1, j-3):j-1), steps(j+1:min(count-1, j+3))];
        baseline = median(neighbours);
        [right, matched] = MatchApex(R(:, j+1), R(:, j));
        if ~matched
            continue; % An unaligned section jump is not proof of a state jump.
        end
        step = norm(right(1:13) - R(1:13, j), inf);
        if step > 50*baseline
            cut = struct('column', j, 'ratio', step/baseline, 'dE', dE(j), 'dT_rel', dT(j));
            return;
        end
    end
end

function [X, matched] = MatchApex(X, anchor)
    [~, info] = PoincareSectionRegulation(anchor);
    matched = false;
    if ~isfield(info.apex, 'is_start')
        return;
    end
    % Match the stored apex even when the canonical re-anchor failed.
    chosen = find(info.apex.is_start, 1);
    if isempty(chosen)
        return;
    end
    phase = info.apex.phase_to_BL_TD(chosen);
    options = struct('Rule', 'target', 'TargetPhaseBL', phase);
    [candidate, info] = PoincareSectionRegulation(X, options);
    matched = ismember(string(info.status), ["canonical", "shifted"]);
    if matched
        X = candidate;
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

function [distance, phase] = ApexInvariantDistance(point29, vertices22)
    [~, info] = PoincareSectionRegulation(point29);
    distance = Inf;
    phase = NaN;
    if isfield(info.apex, 'phase_to_BL_TD')
        phases = info.apex.phase_to_BL_TD;
        for k = 1:numel(phases)
            options = struct('Rule', 'target', 'TargetPhaseBL', phases(k));
            [candidate, candidateInfo] = PoincareSectionRegulation(point29, options);
            if ~ismember(string(candidateInfo.status), ["canonical", "shifted"])
                continue;
            end
            candidate = EventTimingRegulation(candidate(1:22));
            d = PolylineDistances(candidate, vertices22);
            if d < distance
                distance = d;
                phase = candidateInfo.apex.phase_to_BL_TD(candidateInfo.chosen);
            end
        end
    end
    if isnan(phase)
        distance = PolylineDistances(point29(1:22), vertices22);
    end
end

function [distances, clamped] = PolylineDistances(points, vertices)
    clamped = false(1, size(points, 2));
    if size(vertices, 2) == 1
        distances = vecnorm(points - vertices, 2, 1);
        return;
    end
    starts = vertices(:, 1:end-1);
    edges = diff(vertices, 1, 2);
    lengthsSquared = sum(edges.^2, 1);
    lengthsSquared(lengthsSquared == 0) = 1;
    distances = NaN(1, size(points, 2));
    for k = 1:numel(distances)
        offsets = points(:, k) - starts;
        fractions = max(0, min(1, sum(offsets .* edges, 1) ./ lengthsSquared));
        [distances(k), segment] = min(vecnorm(offsets - edges .* fractions, 2, 1));
        clamped(k) = (segment == 1 && fractions(segment) == 0) || ...
            (segment == numel(fractions) && fractions(segment) == 1);
    end
end
