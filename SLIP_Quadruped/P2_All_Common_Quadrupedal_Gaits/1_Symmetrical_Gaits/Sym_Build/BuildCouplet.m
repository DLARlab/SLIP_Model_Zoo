function record = BuildCouplet(setName, groupIndex, memberName, mode)
%BUILDCOUPLET Continue one pronking daughter and derive its hind-swap image.
%   RECORD = BuildCouplet(SETNAME, GROUPINDEX) builds the default ray of a
%   group from CoupletRays(SETNAME). Add MEMBERNAME to build any member of
%   the group by its file name. Run from SLIP_Quadruped with Sym_Build and
%   the four shared tool folders on the path. Junction distances are
%   Euclidean in rows 1:22. JUMPS gives the left-column indices of jumps
%   through the terminal bracket. Raw continuation is saved in the set's
%   _logs folder before post-processing. Add 'FromRaw' as the fourth
%   argument to rebuild the named pair from that checkpoint and set
%   rebuilt_from_raw in both records.
%   CHART_SWITCHES lists re-anchored columns, and STATE_JUMP records the
%   left column of a physical jump and its step, energy and period tests.

    fromRaw = nargin == 4;
    if fromRaw
        assert(isscalar(string(mode)) && strcmp(mode, 'FromRaw'), ...
            'BuildCouplet:UnknownMode', 'The fourth argument must be ''FromRaw''.');
    end

    groups = CoupletRays(setName);
    validateattributes(groupIndex, {'numeric'}, ...
        {'scalar', 'integer', 'positive', '<=', numel(groups)});
    group = groups(groupIndex);
    if nargin < 3
        memberName = group.computedName;
    end
    member = group.members(strcmp({group.members.name}, memberName));
    assert(isscalar(member), 'BuildCouplet:UnknownMember', ...
        'Expected one ray file name from group %d of %s.', groupIndex, group.set);
    classes = {'APC', 'ATR'};
    imageClass = classes{~strcmp(classes, member.class)};
    memberInfo = rmfield(member, 'file');
    sets = SymSets();
    set = sets(strcmp({sets.name}, group.set));
    folder = fullfile(set.folder, group.continuum);
    logFolder = fullfile(set.folder, '_logs');
    P = set.P(:);
    [~, memberStem] = fileparts(member.name);
    rawFile = fullfile(logFolder, [memberStem '_raw.mat']);
    if fromRaw
        assert(isfile(rawFile), 'BuildCouplet:MissingRaw', 'Missing raw continuation %s.', rawFile);
        raw = load(rawFile, 'results', 'flags', 'seed_info');
        assert(isfield(raw, 'results') && isfield(raw, 'flags') && isfield(raw, 'seed_info') && ...
            ValidBranch(raw.results, P) && strcmp(raw.seed_info.member.name, member.name), ...
            'BuildCouplet:InvalidRaw', 'Invalid raw continuation for %s in %s.', member.name, rawFile);
        MakeFolder(folder);
        record = FinishBuild(raw.results, raw.flags, raw.seed_info, imageClass, set.folder, P, rawFile, true);
        return;
    end
    MakeFolder(logFolder);
    CopyRays(groups, set.folder);

    data = load(member.file, 'results', 'continuationInfo', 'ray');
    results = data.results;
    assert(ValidBranch(results, P), 'BuildCouplet:InvalidRay', ...
        'Expected finite 29-row orbits at the set parameters in %s.', member.file);
    containing = ContainingFile(folder, results(:, min(10, size(results, 2))));
    if ~isempty(containing)
        record = struct('status', ['contained in ' containing], 'group', group, 'member', memberInfo);
        fprintf('%s | %s\n', member.name, record.status);
        return;
    end

    solver = optimset('Algorithm', 'levenberg-marquardt', 'Display', 'off', ...
        'TolFun', 1e-12, 'TolX', 1e-12, 'MaxIter', 400, 'MaxFunEvals', 20000);
    runOptions = struct('PreserveSeedOrder', true, 'DirectionCount', 1, ...
        'MaxIterationsPerDirection', 150, 'CoupletChangeGraceSteps', 1e9, ...
        'ResetFigureOnStart', false, 'ClearCommandWindow', false, ...
        'IlluSols', false, 'DisplayCommandStatus', false, ...
        'DirectionPauseSeconds', 0, 'FailurePauseSeconds', 0, ...
        'RadiusReductionPauseSeconds', 0, 'SaveTempSol', false, 'LogFolder', logFolder, ...
        'AdmissibilityPreset', 'search', 'RequireRetraction', false, 'AllowNegativeSpeed', false);
    rayFlags = reshape(string(data.continuationInfo.flags), 1, []);
    columnLimit = 2500;
    seedInfo = struct('source_ray', struct('file', member.file, 'ray', data.ray), ...
        'group', group, 'member', memberInfo, 'ray_flag', rayFlags);
    [results, flags, seedInfo] = FollowCouplet(results, P, solver, runOptions, columnLimit, seedInfo);
    SaveRawContinuation(rawFile, results, flags, seedInfo);
    record = FinishBuild(results, flags, seedInfo, imageClass, set.folder, P, rawFile, false);
end

function record = FinishBuild(results, flags, seedInfo, imageClass, setFolder, P, rawFile, fromRaw)
    try
        if fromRaw
            [results, seedInfo] = CutRawJump(results, seedInfo);
        end
        record = PostProcess(results, flags, seedInfo, imageClass, setFolder, P, fromRaw);
    catch ME
        id = ME.identifier;
        if isempty(id)
            id = 'BuildCouplet:PostProcessingFailed';
        end
        failure = MException(id, '%s\nraw continuation saved to %s', ME.message, rawFile);
        throw(addCause(failure, ME));
    end
end

function [results, seedInfo] = CutRawJump(results, seedInfo)
    cut = StateJump(results);
    if isempty(cut)
        if ~isfield(seedInfo, 'state_jump')
            seedInfo.state_jump = [];
        end
        return;
    end
    seedInfo.state_jump = cut;
    results = results(:, 1:cut.column);
    [seedInfo.event, seedInfo.jumps] = OffsetEvent(results, seedInfo.member.class);
    [results, seedInfo.right] = CutAtOffsetEvent(results, seedInfo.event);
    seedInfo.ray_columns = min(seedInfo.ray_columns, size(results, 2));
    seedInfo.hit_column_limit = false;
end

function record = PostProcess(results, flags, seedInfo, imageClass, setFolder, P, fromRaw)
    group = seedInfo.group;
    member = seedInfo.member;
    event = seedInfo.event;
    folder = fullfile(setFolder, group.continuum);
    [results, section] = PoincareSectionRegulation(results);
    [record, energy, endDuty] = PrepareRecord(results, section, member.name, member.class, flags, P, []);
    record.source_ray = seedInfo.source_ray;
    record.group = group;
    record.member = member;
    record.ray_columns = seedInfo.ray_columns;
    record.ray_flag = seedInfo.ray_flag;
    record.jumps = seedInfo.jumps;
    record.state_jump = seedInfo.state_jump;
    record.rebuilt_from_raw = fromRaw;
    [record.end_type, record.end_evidence] = DescribeEnd(event, seedInfo.stop_flag, ...
        energy(end) - P(4), endDuty, record.speeds(end), seedInfo.hit_column_limit, seedInfo.state_jump);
    record.junction = [];
    record.pronking_return = [];
    if strcmp(event.type, 'landing')
        junction = RefineLanding(seedInfo.right, event.fraction, record);
        record.junction = Junction(junction, record, setFolder);
    elseif strcmp(event.type, 'return')
        asym = fileparts(fileparts(fileparts(seedInfo.source_ray.file)));
        parentFile = fullfile(asym, group.parent);
        record.pronking_return = PronkingReturn(record.results(:, end), parentFile);
    end

    imageFile = [imageClass member.name(4:end-4) '_hind.mat'];
    [renamed, renameInfo] = RenameLegs(record.results, 'hind');
    CheckResiduals([renameInfo.residualAfter], imageFile);
    renameSections = struct('status', {renameInfo.poincareStatus});
    unanchored = find(strcmp({renameInfo.poincareStatus}, 'polish-failed'));
    [image, imageEnergy, imageEndDuty] = PrepareRecord(renamed, renameSections, imageFile, ...
        imageClass, flags, P, unanchored);
    image.derived_from = member.name;
    image.swap = 'hind';
    image.source_ray = record.source_ray;
    image.group = group;
    image.member = member;
    image.ray_columns = record.ray_columns;
    image.ray_flag = record.ray_flag;
    image.jumps = record.jumps; % Same followed ray and cut, in the computed orbit chart.
    image.state_jump = record.state_jump;
    image.rebuilt_from_raw = fromRaw;
    image.unanchored_columns = unanchored;
    [image.end_type, image.end_evidence] = DescribeEnd(event, seedInfo.stop_flag, ...
        imageEnergy(end) - P(4), imageEndDuty, image.speeds(end), seedInfo.hit_column_limit, seedInfo.state_jump);
    image.junction = [];
    image.pronking_return = [];
    if ~isempty(record.junction)
        [junction.X, junctionRename] = RenameLegs(record.junction.X, 'hind');
        junction.X_chart = MatchApex(junction.X, image.results(:, end));
        junction.section_status = junctionRename.poincareStatus;
        image.junction = Junction(junction, image, setFolder);
    elseif ~isempty(record.pronking_return)
        image.pronking_return = PronkingReturn(image.results(:, end), record.pronking_return.parent);
    end

    SaveBranchPair(folder, member.name, record, imageFile, image);
    PrintSummary(member.name, record, energy);
    PrintSummary(imageFile, image, imageEnergy);
    record.status = 'built';
    record.file = fullfile(folder, member.name);
    record.derived_file = fullfile(folder, imageFile);
end

function CopyRays(groups, setFolder)
    for continuum = ["S0", "S1"]
        folder = fullfile(setFolder, continuum, '_Rays_Asym');
        MakeFolder(folder);
        selected = groups(strcmp({groups.continuum}, continuum));
        for group = reshape(selected, 1, [])
            for member = reshape(group.members, 1, [])
                destination = fullfile(folder, member.name);
                if isfile(destination)
                    continue;
                end
                temporary = [tempname(folder) '.tmp'];
                cleanup = onCleanup(@() DeleteTemporaryFiles({temporary}));
                [ok, message] = copyfile(member.file, temporary);
                assert(ok, 'BuildCouplet:CopyRay', 'Could not copy %s. %s', member.file, message);
                if ~isfile(destination)
                    PublishFile(temporary, destination);
                end
                clear cleanup
            end
        end
    end
end

function file = ContainingFile(folder, column)
    file = '';
    files = [dir(fullfile(folder, 'APC*.mat')); dir(fullfile(folder, 'ATR*.mat'))];
    files = files(~[files.isdir]);
    if isempty(files)
        return;
    end
    [canonical, section] = PoincareSectionRegulation(column);
    comparison = column(1:22);
    if ismember(string(section.status), ["canonical", "shifted"])
        comparison = EventTimingRegulation(canonical(1:22));
    end
    for j = 1:numel(files)
        data = load(fullfile(folder, files(j).name), 'results');
        if ~isfield(data, 'results') || ~ValidBranch(data.results, column(23:29))
            continue;
        end
        if MatchesPolyline(column(1:22), comparison, data.results(1:22, :))
            file = files(j).name;
            return;
        end
        mirror = RenameLegs(data.results, 'both');
        if MatchesPolyline(column(1:22), comparison, mirror(1:22, :))
            file = files(j).name;
            return;
        end
    end
end

function matches = MatchesPolyline(raw, canonical, vertices)
    matches = WithinPolyline(raw, vertices, 1e-3) || ...
        WithinPolyline(canonical, vertices, 1e-3);
end

function contained = WithinPolyline(point, vertices, tolerance)
    if size(vertices, 2) == 1
        contained = norm(point - vertices, inf) <= tolerance;
        return;
    end
    % Intersect the allowed segment fractions for all 22 coordinates.
    edges = diff(vertices, 1, 2);
    offsets = point - vertices(:, 1:end-1);
    flat = edges == 0;
    edges(flat) = 1;
    first = (offsets - tolerance) ./ edges;
    second = (offsets + tolerance) ./ edges;
    lower = min(first, second);
    upper = max(first, second);
    lower(flat) = -Inf;
    upper(flat) = Inf;
    valid = all(~flat | abs(offsets) <= tolerance, 1);
    contained = any(valid & max(0, max(lower, [], 1)) <= min(1, min(upper, [], 1)));
end

function [results, flags, seedInfo] = FollowCouplet(results, P, solver, runOptions, columnLimit, seedInfo)
    iterationLimit = "Maximum iteration count reached.";
    gaitClass = seedInfo.member.class;
    stopFlag = "No archived continuation flag.";
    if ~isempty(seedInfo.ray_flag)
        stopFlag = seedInfo.ray_flag(end);
    end
    flags = strings(1, 0);
    results = results(:, 1:min(columnLimit, size(results, 2)));
    [stateJump, energy] = StateJump(results);
    if ~isempty(stateJump)
        results = results(:, 1:stateJump.column);
        energy = energy(1:stateJump.column);
    end
    rayCount = size(results, 2);
    [event, jumps] = OffsetEvent(results, gaitClass);

    % A physically terminal archived ray already provides its end column.
    % In particular a resting end need not provide a regular secant.
    terminalRay = false;
    if isempty(event.type) && (~isempty(stateJump) || stopFlag ~= iterationLimit)
        last = results(:, end);
        adm = ContactAdmissibility(last);
        [~, ~, ~, ~, gait] = Gait_Identification(last);
        terminalRay = IsRest(adm.energy - P(4), max(gait.duty)) || min(gait.duty) <= 1e-3;
    end
    while isempty(event.type) && ~terminalRay && ...
            size(results, 2) >= 2 && size(results, 2) < columnLimit
        try
            [piece, pieceFlag] = NumericalContinuation1D_Quadruped_v2( ...
                results(1:22, end-1), results(1:22, end), P, 0.05, solver, runOptions);
        catch ME
            % A valid saved endpoint can lack an apex sheet for a new secant.
            if ~ismember(string(ME.identifier), ["NumericalContinuation1D:NoRegularSeedSection", ...
                    "NumericalContinuation1D:SeedSectionMismatch"])
                rethrow(ME);
            end
            stopFlag = string(sprintf('%s: %s', ME.identifier, ME.message));
            break;
        end
        stopFlag = pieceFlag;
        flags(end+1) = pieceFlag; %#ok<AGROW>
        added = min(size(piece, 2) - 2, columnLimit - size(results, 2));
        results = [results, piece(:, 3:2+added)]; %#ok<AGROW>
        [cut, energy] = StateJump(results, energy);
        if ~isempty(cut)
            results = results(:, 1:cut.column);
            stateJump = cut;
        end
        [event, jumps] = OffsetEvent(results, gaitClass);
        if ~isempty(cut) || stopFlag ~= iterationLimit || added < 2
            break;
        end
    end
    [results, seedInfo.right] = CutAtOffsetEvent(results, event);
    seedInfo.event = event;
    seedInfo.jumps = jumps;
    seedInfo.stop_flag = stopFlag;
    seedInfo.state_jump = stateJump;
    seedInfo.ray_columns = min(rayCount, size(results, 2));
    seedInfo.hit_column_limit = size(results, 2) == columnLimit;
end

function [results, right] = CutAtOffsetEvent(results, event)
    right = [];
    if strcmp(event.type, 'landing')
        right = results(:, event.column + 1);
    end
    if ~isempty(event.type)
        results = results(:, 1:event.column);
    end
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

function [event, jumps] = OffsetEvent(results, gaitClass)
    o = CoupletOffsets(results, gaitClass);
    left = o(1:end-1);
    right = o(2:end);
    step = WrapPhase(right - left);
    isJump = abs(step) >= 0.1;
    landing = abs(left) >= 0.4 & abs(right) >= 0.4 & left.*right < 0 & ~isJump;
    returning = abs(left) <= 0.1 & abs(right) <= 0.1 & left.*right < 0 & ...
        cummax(abs(left)) > 1e-3;
    event = struct('type', '', 'column', [], 'fraction', NaN);
    for j = find(landing | returning)
        [~, ~, ~, ~, leftGait] = Gait_Identification(results(:, j));
        [~, ~, ~, ~, rightGait] = Gait_Identification(results(:, j+1));
        if ~all(leftGait.duty > 1e-3) || ~all(rightGait.duty > 1e-3)
            isJump(j) = true;
            continue;
        end
        event.column = j;
        event.type = 'return';
        if landing(j)
            event.type = 'landing';
            % Compute the step as two distances to the seam to retain
            % precision when the endpoints are almost exactly half a stride.
            toSeam = 0.5 - abs(left(j));
            fromSeam = 0.5 - abs(right(j));
            event.fraction = toSeam / (toSeam + fromSeam);
        end
        jumps = find(isJump(1:j));
        return;
    end
    jumps = find(isJump);
end

function [o, partner] = CoupletOffsets(results, gaitClass)
    period = results(22, :);
    td = mod(results(14:2:20, :), period);
    lo = mod(results(15:2:21, :), period);
    mid = td + mod(lo - td, period)/2;
    if strcmp(gaitClass, 'APC')
        o = WrapPhase((mid(3, :) - mid(1, :)) ./ period);
        partner = WrapPhase((mid(4, :) - mid(2, :)) ./ period);
    else
        o = WrapPhase((mid(2, :) - mid(1, :)) ./ period);
        partner = WrapPhase((mid(3, :) - mid(4, :)) ./ period);
    end
end

function phase = WrapPhase(phase)
    % Avoid a half-stride shift before mod, which rounds tiny offsets to zero.
    phase = rem(phase, 1);
    high = phase >= 0.5;
    low = phase < -0.5;
    phase(high) = phase(high) - 1;
    phase(low) = phase(low) + 1;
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

function [record, energy, endDuty] = PrepareRecord(results, section, file, gaitClass, flags, P, unanchored)
    statuses = string({section.status});
    allowed = ismember(statuses, ["canonical", "shifted"]);
    allowed(unanchored) = statuses(unanchored) == "polish-failed";
    bad = find(~allowed, 1);
    if ~isempty(bad)
        error('BuildCouplet:SectionRegulation', ...
            'Branch %s column %d has section status %s.', file, bad, statuses(bad));
    end
    assert(ValidBranch(results, P), 'BuildCouplet:InvalidBranch', ...
        'Expected finite 29-row orbits at the set parameters in %s.', file);
    [results, chartSwitches] = TrackApex(results, unanchored);
    count = size(results, 2);
    anchored = true(1, count);
    anchored(unanchored) = false;
    if isempty(unanchored)
        [results, polish] = SymmetricPolish(results, gaitClass);
    else
        % Diagnose retained images without changing the renamed orbit.
        [~, retainedPolish] = SymmetricPolish(results(:, unanchored), gaitClass, ...
            struct('MaxIterations', 0));
        polish = repmat(retainedPolish(1), 1, count);
        if any(anchored)
            [anchoredResults, anchoredPolish] = SymmetricPolish(results(:, anchored), gaitClass);
            results(:, anchored) = anchoredResults;
            polish(anchored) = anchoredPolish;
        end
        polish(unanchored) = retainedPolish;
    end
    labels = strings(1, count);
    speeds = NaN(1, count);
    energy = NaN(1, count);
    residuals = Inf(1, count);
    for j = 1:count
        if anchored(j)
            results(1:22, j) = EventTimingRegulation(results(1:22, j));
        end
        residual = Quadrupedal_ZeroFun_v2(results(1:22, j), P, 'skipSolve');
        if numel(residual) == 22 && isreal(residual) && all(isfinite(residual(:)))
            residuals(j) = norm(residual(:), inf);
        end
        [~, labels(j), ~, ~, gait] = Gait_Identification(results(:, j));
        speeds(j) = gait.meanSpeed;
        adm = ContactAdmissibility(results(:, j));
        energy(j) = adm.energy;
    end
    CheckResiduals(residuals, file);
    endDuty = [min(gait.duty), max(gait.duty)];
    assert(all(isfinite(speeds)) && all(isfinite(energy)) && all(isfinite(endDuty)), ...
        'BuildCouplet:InvalidDiagnostics', 'Nonfinite orbit diagnostics in %s.', file);
    [offsets, partner] = CoupletOffsets(results, gaitClass);
    [~, id] = fileparts(file);
    record = struct('results', results, 'labels', labels, 'speeds', speeds, ...
        'section_info', section, 'polish_info', polish, 'flags', flags, ...
        'branch_id', id, 'gait_class', gaitClass, 'derived_from', '', 'swap', '', ...
        'build', 'BuildCouplet', 'created', datestr(now), ...
        'offsets', offsets, 'partner_offsets', partner, 'chart_switches', chartSwitches);
end

function isRest = IsRest(energyAboveRest, maxDuty)
    isRest = abs(energyAboveRest) <= 1e-6 || ...
        (abs(energyAboveRest) <= 1e-4 && maxDuty >= 0.99);
end

function [type, evidence] = DescribeEnd(event, flag, energyAboveRest, duty, speed, hitColumnLimit, stateJump)
    type = event.type;
    if isempty(type)
        if IsRest(energyAboveRest, duty(2))
            type = 'rest';
        elseif duty(1) <= 1e-3
            type = 'grazing';
        elseif ~isempty(stateJump)
            type = 'jump';
        elseif flag == "Algorithm stopped: Torso height smaller than 30% of leg length."
            type = 'height';
        elseif flag == "Algorithm stopped: Torso speed faster than 15."
            type = 'speed';
        elseif flag == "Algorithm stopped: closed solution component detected."
            type = 'closed';
        elseif flag == "Algorithm stopped: the mean speed turned negative (AllowNegativeSpeed off)."
            type = 'negative speed';
        elseif hitColumnLimit
            type = 'column limit';
        else
            type = 'numerical';
        end
    end
    evidence = sprintf('%s | energy - ll %.9g | min duty %.9g | max duty %.9g | speed %.9g', ...
        flag, energyAboveRest, duty(1), duty(2), speed);
end

function junction = RefineLanding(right, fraction, record)
    branch = record.results;
    left = branch(:, end);
    guess = left(1:22);
    guessKind = 'column j';
    if size(branch, 2) > 1
        [right, matched] = MatchApex(right, left);
        medianStep = median(vecnorm(diff(branch(1:13, :), 1, 2), inf, 1));
        if matched && norm(right(1:13) - left(1:13), inf) <= 5*medianStep
            T = right(22);
            timing = 14:21;
            right(timing) = right(timing) + T*round((left(timing) - right(timing))/T);
            guess = guess + fraction*(right(1:22) - guess);
            guessKind = 'interpolated';
        end
    end
    target = SymmetricClass(record.gait_class);
    [Xchart, polish] = SymmetricPolish([EventTimingRegulation(guess); left(23:29)], ...
        target, struct('MaxChange', 0.05));
    [X, section] = PoincareSectionRegulation(Xchart);
    X(1:22) = EventTimingRegulation(X(1:22));
    junction = struct('X', X, 'X_chart', Xchart, 'guess', guessKind, ...
        'status', polish.status, 'section_status', section.status);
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

function target = SymmetricClass(gaitClass)
    if strcmp(gaitClass, 'APC')
        target = 'PC';
    else
        target = 'TR';
    end
end

function junction = Junction(junction, record, setFolder)
    X = junction.X;
    [~, label, ~, ~, gait] = Gait_Identification(X);
    adm = ContactAdmissibility(X);
    [o, partner] = CoupletOffsets(X, record.gait_class);
    target = SymmetricClass(record.gait_class);
    comparison = X;
    if strcmp(record.group.continuum, 'S0')
        if strcmp(target, 'TR') && ~isempty(record.derived_from)
            file = fullfile(setFolder, 'S0', ['TRIP_' record.group.set '.mat']);
        else
            % PCIP is the computed S0 reference, including for an ATR seed.
            file = fullfile(setFolder, 'S0', ['PCIP_' record.group.set '.mat']);
            if strcmp(target, 'TR') && isfile(file)
                comparison = RenameLegs(X, 'hind');
            end
        end
    else
        file = fullfile(setFolder, 'S1', [target '_' record.group.set '.mat']);
    end
    [distance, column, mirrored] = SymmetricDistance(comparison, file);
    junction.label = label;
    junction.mean_speed = gait.meanSpeed;
    junction.energy = adm.energy;
    junction.o = o;
    junction.partner_offset = partner;
    junction.couplet_distance = PolylineDistance(junction.X_chart(1:22), record.results(1:22, :));
    junction.symmetric_distance = distance;
    junction.symmetric_column = column;
    junction.symmetric_file = file;
    junction.symmetric_mirror = mirrored;
end

function [distance, column, mirrored] = SymmetricDistance(X, file)
    distance = NaN;
    column = NaN;
    mirrored = false;
    if ~isfile(file)
        return;
    end
    data = load(file, 'results');
    vertices = data.results(1:22, :);
    [distance, column] = PolylineDistance(X(1:22), vertices);
    mirror = RenameLegs(X, 'both');
    [alternative, alternativeColumn] = PolylineDistance(mirror(1:22), vertices);
    if alternative < distance
        distance = alternative;
        column = alternativeColumn;
        mirrored = true;
    end
end

function result = PronkingReturn(X, parentFile)
    data = load(parentFile, 'results');
    [distance, column] = min(vecnorm(data.results(1:22, :) - X(1:22), 2, 1));
    result = struct('parent', parentFile, 'column', column, 'distance', distance);
end

function [distance, column] = PolylineDistance(point, vertices)
    [pointDistance, column] = min(vecnorm(point - vertices, 2, 1));
    distance = pointDistance;
    if size(vertices, 2) > 1
        edges = diff(vertices, 1, 2);
        offsets = point - vertices(:, 1:end-1);
        squaredLengths = sum(edges.^2, 1);
        squaredLengths(squaredLengths == 0) = 1;
        fractions = max(0, min(1, sum(offsets .* edges, 1) ./ squaredLengths));
        distance = min(vecnorm(offsets - edges .* fractions, 2, 1));
    end
end

function valid = ValidBranch(results, P)
    valid = isnumeric(results) && isreal(results) && ismatrix(results) && size(results, 1) == 29 && ...
        ~isempty(results) && all(isfinite(results), 'all') && all(results(22, :) > 0) && ...
        all(results(23:29, :) == P, 'all');
end

function CheckResiduals(residuals, file)
    bad = find(~isfinite(residuals) | residuals > 1e-9, 1);
    if ~isempty(bad)
        error('BuildCouplet:BranchResidual', ...
            'Branch %s column %d has residual %.3g.', file, bad, residuals(bad));
    end
end

function MakeFolder(folder)
    if ~isfolder(folder)
        [ok, message] = mkdir(folder);
        assert(ok, 'BuildCouplet:CreateFolder', 'Could not create %s. %s', folder, message);
    end
end

function SaveBranchPair(folder, file, record, imageFile, image)
    temporary = [tempname(folder) '.tmp'];
    imageTemporary = [tempname(folder) '.tmp'];
    cleanup = onCleanup(@() DeleteTemporaryFiles({temporary, imageTemporary}));
    save(temporary, '-struct', 'record');
    save(imageTemporary, '-struct', 'image');
    % Publish the computed file last because containment uses that file.
    PublishFile(imageTemporary, fullfile(folder, imageFile));
    PublishFile(temporary, fullfile(folder, file));
    clear cleanup
end

function SaveRawContinuation(file, results, flags, seed_info)
    temporary = [tempname(fileparts(file)) '.tmp'];
    cleanup = onCleanup(@() DeleteTemporaryFiles({temporary}));
    save(temporary, 'results', 'flags', 'seed_info');
    PublishFile(temporary, file);
    clear cleanup
end

function PublishFile(temporary, file)
    [ok, message] = movefile(temporary, file);
    assert(ok, 'BuildCouplet:PublishFailed', 'Could not publish %s. %s', file, message);
end

function DeleteTemporaryFiles(files)
    for j = 1:numel(files)
        if isfile(files{j})
            delete(files{j});
        end
    end
end

function PrintSummary(file, record, energy)
    labels = record.labels;
    starts = [1, find(labels(2:end) ~= labels(1:end-1)) + 1];
    ends = [starts(2:end) - 1, numel(labels)];
    runs = strings(size(starts));
    for j = 1:numel(starts)
        runs(j) = sprintf('%s x%d', labels(starts(j)), ends(j) - starts(j) + 1);
    end
    junction = '';
    if ~isempty(record.junction)
        junction = sprintf(' | junction distances %.6g / %.6g', ...
            record.junction.couplet_distance, record.junction.symmetric_distance);
    end
    rejected = nnz(string({record.polish_info.status}) == "rejected");
    unanchored = '';
    if isfield(record, 'unanchored_columns')
        unanchored = sprintf(' | unanchored %d', numel(record.unanchored_columns));
    end
    stateJump = '';
    if ~isempty(record.state_jump)
        stateJump = sprintf(' | state jump at %d', record.state_jump.column);
    end
    fprintf(['%s | %d columns (%d ray + %d new) | speed [%.6g, %.6g] | ' ...
        'energy [%.6g, %.6g] | %s | offset [%.6g, %.6g] | %s | rejected %d%s%s' ...
        ' | chart switches %d%s\n'], ...
        file, numel(labels), record.ray_columns, numel(labels) - record.ray_columns, ...
        min(record.speeds), max(record.speeds), min(energy), max(energy), ...
        strjoin(runs, ', '), min(record.offsets), max(record.offsets), record.end_type, rejected, ...
        unanchored, junction, numel(record.chart_switches), stateJump);
end
