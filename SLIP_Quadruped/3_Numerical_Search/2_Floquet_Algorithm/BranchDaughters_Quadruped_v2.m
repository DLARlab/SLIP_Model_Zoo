function [edges, info] = BranchDaughters_Quadruped_v2(branchFile, knownFolders, outFolder, opts)
%BRANCHDAUGHTERS_QUADRUPED_V2 Find and match the branches leaving a periodic branch.
%   [EDGES, INFO] = BranchDaughters_Quadruped_v2(BRANCHFILE, KNOWNFOLDERS,
%   OUTFOLDER, OPTS) analyses a MAT file holding a 29xN periodic branch
%   RESULTS, refines its +1 crossings, switches and continues their rays,
%   and matches the rays to stored branches in orbit-signature space.
%   KNOWNFOLDERS is a char, string or cellstr list of folders. Only MAT
%   files directly in them with matching parameter rows are candidates.
%   OUTFOLDER receives GUI-compatible records in _Floquet and rays in _Rays.
%
%   OPTS fields (defaults):
%       Indices              1:N          parent columns, in branch order
%       Radius               0.02         switching and continuation radius
%       RaySteps             60           continuation steps per ray
%       SwapPlaneTrials      0            extra switching trials in each
%                                         fixed leg-pair swap subspace
%       AdmissibilityPreset  'search'     contact rules for the search
%       RequireRetraction    []           use the preset's retraction rule
%       MatchTolerance       1e-3         median distance to a stored polyline
%       SpeedRange           [-Inf Inf]   inclusive mean speed interval
%       Root                 parent folder of the branch file's folder
%                            EDGES and saved ray parents use names relative
%                            to Root for files within it
%       Reuse                true         use compatible saved records
%       Verbose              true         print progress and a summary
%
%   RequireRetraction = false lets a ray continue through columns whose
%   legs land without retraction, as needed next to gaits in place.
%
%   EDGES has the columns of bifurcation_tree_edges.csv. Status is
%   'certified' for a stored daughter, 'new' for an unmatched ray, or
%   'undecided' when the ray gives insufficient evidence. Certification
%   requires a continued point beyond the two supplied seeds. INFO contains
%   crossings, other Floquet detections, rays, failures, settings, files
%   and elapsed seconds.
%
%   See also FloquetAnalysis_Quadruped_v2, CriticalOrbitRefinement_Quadruped_v2,
%       BranchSwitching_Quadruped_v2, NumericalContinuation1D_Quadruped_v2,
%       BranchFloquetFiles, OrbitSignature, ContactAdmissibility.

    started = tic;
    if nargin < 4 || isempty(opts), opts = struct(); end
    branchFile = AbsolutePath(branchFile);
    parent = load(branchFile, 'results');
    if ~isfield(parent, 'results') || ~isnumeric(parent.results) || ...
            ~isreal(parent.results) || ~ismatrix(parent.results) || ...
            size(parent.results, 1) ~= 29 || isempty(parent.results)
        error('BranchDaughters_Quadruped_v2:InvalidBranch', ...
            'The parent file must hold a nonempty real numeric 29xN results matrix.');
    end
    results = parent.results;
    [branchFolder, stem, ext] = fileparts(branchFile);
    settings = DaughterSettings(opts, size(results, 2), fileparts(branchFolder));
    knownFolders = string(knownFolders);
    if isscalar(knownFolders) && strlength(knownFolders) == 0
        knownFolders = strings(0, 1);
    end
    for k = 1:numel(knownFolders)
        knownFolders(k) = AbsolutePath(knownFolders(k));
    end

    files = BranchFloquetFiles(AbsolutePath(outFolder), [stem ext]);
    files.rays = fullfile(fileparts(files.folder), '_Rays');
    if ~isfolder(files.folder), mkdir(files.folder); end
    if ~isfolder(files.rays), mkdir(files.rays); end

    edges = EmptyEdges();
    crossingTemplate = struct('columns', [], 'original_columns', [], 'dx', NaN, ...
        'mean_speed', NaN, 'g', NaN, 'status', '', 'kernel_dimension', NaN, ...
        'n_rays', 0, 'switch_status', '');
    rayTemplate = struct('file', '', 'crossing', NaN, 'gait', '', 'match', '', ...
        'image', '', 'median_distance', NaN, 'travelled_distance', NaN, ...
        'flags', "", 'status', '');
    info = struct('crossings', repmat(crossingTemplate, 1, 0), 'other', [], ...
        'rays', repmat(rayTemplate, 1, 0), 'failures', struct('stage', {}, ...
        'columns', {}, 'ray', {}, 'identifier', {}, 'message', {}), ...
        'settings', settings, 'files', files, 'seconds', NaN);

    [runs, repeatRepresentatives] = AnalysisRuns(results, settings);
    F = AnalyseRuns(results, runs, repeatRepresentatives, files, settings);
    isPlus = strcmp({F.bifurcations.type}, '+1');
    info.other = F.bifurcations(~isPlus);
    if ~any(isPlus)
        info.seconds = toc(started);
        return;
    end

    if settings.Reuse
        critical = ReadRecords(files.critical, 'critical', results);
        switching = ReadRecords(files.switching, 'switching', results);
    else
        critical = [];
        switching = [];
    end
    criticalSignatures = zeros(23, 0);
    candidates = [];
    numOPTS = optimset('Algorithm', 'levenberg-marquardt', 'Display', 'off', ...
        'TolFun', 1e-12, 'TolX', 1e-12, 'MaxIter', 400, 'MaxFunEvals', 20000);
    for b = F.bifurcations(isPlus)
        crossing = crossingTemplate;
        crossing.columns = b.columns;
        crossing.original_columns = b.columns;
        if settings.Verbose
            fprintf('Refining +1 crossing at columns %d-%d.\n', b.columns);
        end
        try
            [entry, critical] = RefineCrossing(results, b, F, critical, files, numOPTS);
            crossing.columns = entry.record.columns;
            crossing.g = entry.info.g;
            crossing.status = entry.info.status;
            if ~RefinementAccepted(entry.info)
                info.crossings(end+1) = crossing;
                info.failures(end+1) = Failure('refinement', crossing.columns, [], ...
                    '', sprintf('%s (g = %.6g)', crossing.status, crossing.g));
                continue;
            end
            criticalResults = [entry.Zc; entry.Para];
            criticalSignature = OrbitSignature(criticalResults);
            adm = ContactAdmissibility(criticalResults);
            if ~all(isfinite(MetricSignature(criticalSignature))) || ~adm.valid
                error('BranchDaughters_Quadruped_v2:InvalidCriticalOrbit', ...
                    'The refined critical orbit could not be measured.');
            end
            crossing.dx = entry.Zc(1);
            crossing.mean_speed = adm.meanSpeed;
        catch ME
            crossing.status = 'failed';
            info.crossings(end+1) = crossing;
            info.failures(end+1) = Failure('refinement', crossing.columns, [], ME.identifier, ME.message);
            continue;
        end
        signature = MetricSignature(criticalSignature);
        if any(vecnorm(criticalSignatures - signature) < 1e-6)
            continue;
        end
        criticalSignatures(:, end+1) = signature; %#ok<AGROW>
        crossingIndex = numel(info.crossings) + 1;

        try
            [seeds, switching] = SwitchCrossing(results, entry, switching, files, settings, numOPTS);
            crossing.switch_status = seeds.info.status;
            crossing.n_rays = size(seeds.X1, 2);
            if isfield(seeds.info.kernel, 'dimension')
                crossing.kernel_dimension = seeds.info.kernel.dimension;
            end
            if ~startsWith(seeds.info.status, sprintf('%d branch(es) found', crossing.n_rays))
                info.failures(end+1) = Failure('switching', crossing.columns, [], '', seeds.info.status);
            end
        catch ME
            crossing.switch_status = 'failed';
            info.crossings(end+1) = crossing;
            info.failures(end+1) = Failure('switching', crossing.columns, [], ME.identifier, ME.message);
            continue;
        end
        info.crossings(end+1) = crossing;

        groups = [];
        for r = 1:crossing.n_rays
            symmetry = seeds.info.rays(r).symmetry;
            ray = struct('parent', char(DisplayPath(branchFile, settings.Root)), ...
                'columns', crossing.columns, 'number', r, 'dx', crossing.dx, ...
                'mean_speed', crossing.mean_speed, 'symmetry', symmetry);
            details = rayTemplate;
            details.crossing = crossingIndex;
            if settings.Verbose
                fprintf('Continuing ray %d/%d at dx %.8g.\n', r, crossing.n_rays, crossing.dx);
            end
            try
                [rayResults, details.file, details.gait, rules, details.flags] = ...
                    ContinueRay(seeds.X1(:,r), seeds.X2(:,r), seeds.Para, ray, settings, files, numOPTS);
                failed = contains(lower(details.flags), "solver exception") | ...
                    contains(lower(details.flags), "numerical issues");
                if any(failed)
                    info.failures(end+1) = Failure('continuation', crossing.columns, r, ...
                        '', char(strjoin(details.flags(failed), " | ")));
                end
                if isempty(candidates)
                    candidates = LoadCandidates(knownFolders, branchFile, results, settings);
                end
                [details, groups] = MatchRay(details, groups, rayResults, candidates, ...
                    criticalSignature, rules, symmetry, settings);
            catch ME
                details.status = 'failed';
                info.failures(end+1) = Failure('ray', crossing.columns, r, ME.identifier, ME.message);
            end
            info.rays(end+1) = details;
        end
        edges = AppendEdges(edges, groups, branchFile, entry.record, crossing, ...
            criticalResults, adm.energy, settings);
    end
    info.seconds = toc(started);
    if settings.Verbose
        fprintf('Found %d daughter row(s) and recorded %d failure(s) in %.1f s.\n', ...
            height(edges), numel(info.failures), info.seconds);
    end
end

%% Configuration and paths
function settings = DaughterSettings(opts, n, root)
    settings = struct('Indices', 1:n, 'Radius', 0.02, 'RaySteps', 60, 'SwapPlaneTrials', 0, ...
        'AdmissibilityPreset', 'search', 'RequireRetraction', [], 'MatchTolerance', 1e-3, ...
        'SpeedRange', [-Inf Inf], 'Root', root, 'Reuse', true, 'Verbose', true);
    names = fieldnames(opts);
    for k = 1:numel(names)
        name = names{k};
        if ~isfield(settings, name)
            error('BranchDaughters_Quadruped_v2:UnknownOption', 'Unknown option ''%s''.', name);
        end
        settings.(name) = opts.(name);
    end
    if ~isempty(settings.Indices)
        validateattributes(settings.Indices, {'numeric'}, ...
            {'real', 'vector', 'integer', '>=', 1, '<=', n}, mfilename, 'Indices');
    end
    settings.Indices = unique(double(settings.Indices(:).'));
    validateattributes(settings.Radius, {'numeric'}, {'real', 'scalar', 'finite', 'positive'}, mfilename, 'Radius');
    validateattributes(settings.RaySteps, {'numeric'}, ...
        {'real', 'scalar', 'integer', 'positive'}, mfilename, 'RaySteps');
    validateattributes(settings.SwapPlaneTrials, {'numeric'}, ...
        {'real', 'scalar', 'finite', 'integer', 'nonnegative'}, mfilename, 'SwapPlaneTrials');
    settings.SwapPlaneTrials = double(settings.SwapPlaneTrials);
    validateattributes(settings.MatchTolerance, {'numeric'}, ...
        {'real', 'scalar', 'finite', 'positive'}, mfilename, 'MatchTolerance');
    validateattributes(settings.SpeedRange, {'numeric'}, ...
        {'real', 'numel', 2, 'nonnan'}, mfilename, 'SpeedRange');
    settings.SpeedRange = double(settings.SpeedRange(:).');
    if settings.SpeedRange(1) > settings.SpeedRange(2)
        error('BranchDaughters_Quadruped_v2:InvalidSpeedRange', ...
            'SpeedRange must list its lower bound first.');
    end
    for name = {'Reuse', 'Verbose', 'RequireRetraction'}
        value = settings.(name{1});
        if strcmp(name{1}, 'RequireRetraction') && isequal(value, []), continue; end
        validateattributes(value, {'logical', 'numeric'}, {'real', 'scalar'}, mfilename, name{1});
        if value ~= 0 && value ~= 1
            error('BranchDaughters_Quadruped_v2:InvalidBoolean', '%s must be true or false.', name{1});
        end
    end
    settings.Root = AbsolutePath(settings.Root);
    settings.AdmissibilityPreset = char(string(settings.AdmissibilityPreset));
    ContinuationAdmissibilitySettings(struct('Preset', settings.AdmissibilityPreset));
end

function path = AbsolutePath(path)
    path = char(path);
    file = java.io.File(path);
    if ~file.isAbsolute(), file = java.io.File(fullfile(pwd, path)); end
    path = char(file.getCanonicalPath());
end

function path = DisplayPath(path, root)
    path = replace(string(path), string(filesep), "/");
    root = replace(string(root), string(filesep), "/");
    if ~endsWith(root, "/"), root = root + "/"; end
    if startsWith(path, root)
        path = extractAfter(path, strlength(root));
    end
end

%% Floquet spectra
function [runs, representatives] = AnalysisRuns(results, settings)
    indices = settings.Indices;
    if ~isempty(indices) && ~isequal(settings.SpeedRange, [-Inf Inf])
        adm = ContactAdmissibility(results(:, indices));
        indices = indices(adm.valid & adm.meanSpeed >= settings.SpeedRange(1) & ...
            adm.meanSpeed <= settings.SpeedRange(2));
    end
    runs = cell(1, 0);
    representatives = cell(1, 0);
    if isempty(indices), return; end
    breaks = [0 find(diff(indices) ~= 1) numel(indices)];
    for k = 1:numel(breaks)-1
        columns = indices(breaks(k)+1 : breaks(k+1));
        signatures = MetricSignature(OrbitSignature(results(:, columns)));
        parameters = results(23:29, columns);
        repeated = vecnorm(diff(signatures, 1, 2)) < 1e-10 & ...
            SameParameters(parameters(:, 1:end-1), parameters(:, 2:end));
        keep = ~[false repeated];
        runs{end+1} = columns(keep); %#ok<AGROW>
        representatives{end+1} = reshape(columns(keep & [repeated false]), 1, []); %#ok<AGROW>
    end
end

function F = AnalyseRuns(results, runs, representatives, files, settings)
    floquet_results = EmptyFloquet();
    flags = "Completed.";
    info = struct('log_file', files.log, 'n_not_run', 0, 'n_rejected', 0, ...
        'runs', {cell(1, 0)}, 'repeat_representatives', {cell(1, 0)});
    if isempty(runs)
        SaveAnalysis();
        F = floquet_results;
        return;
    end
    completed = 0;
    if settings.Reuse
        saved = ReadSaved(files.analysis, {'results', 'floquet_results', 'info'});
        if all(isfield(saved, {'results', 'floquet_results', 'info'})) && ...
                isequaln(saved.results, results) && isfield(saved.info, 'n_not_run') && ...
                saved.info.n_not_run == 0
            oldRuns = {saved.floquet_results.indices};
            if isfield(saved.info, 'runs'), oldRuns = saved.info.runs; end
            oldRepresentatives = repmat({zeros(1,0)}, size(oldRuns));
            if isfield(saved.info, 'repeat_representatives')
                oldRepresentatives = saved.info.repeat_representatives;
            end
            if numel(oldRuns) <= numel(runs) && isequal(oldRuns, runs(1:numel(oldRuns))) && ...
                    isequal(oldRepresentatives, representatives(1:numel(oldRuns))) && ...
                    isequal(saved.floquet_results.indices, [oldRuns{:}])
                floquet_results = saved.floquet_results;
                completed = numel(oldRuns);
            end
        end
    end
    for k = completed+1:numel(runs)
        runOptions = struct('TemporaryFile', files.partial, 'SaveEvery', 5, ...
            'Resume', settings.Reuse && ValidPartial(files.partial), ...
            'LogFile', files.log, 'Verbose', settings.Verbose);
        [part, flags, runInfo] = FloquetAnalysis_Quadruped_v2(results, runs{k}, [], runOptions);
        part = BridgeRepeatedCrossings(part, representatives{k}, runInfo.detection);
        floquet_results = JoinFloquet(floquet_results, part);
        info = runInfo;
        info.n_rejected = nnz(~floquet_results.accepted);
        info.runs = runs(1:k);
        info.repeat_representatives = representatives(1:k);
        SaveAnalysis();
        if isfile(files.partial), delete(files.partial); end
    end
    F = floquet_results;

    function SaveAnalysis()
        SaveRecord(files.analysis, struct('results', results, 'floquet_results', ...
            floquet_results, 'flags', flags, 'info', info));
    end

end

function F = BridgeRepeatedCrossings(F, representatives, detection)
    % One retained copy may still sit within the unit-multiplier tolerance.
    % In that case use the tracked mode on its two reliable neighbours.
    firstAdded = numel(F.bifurcations) + 1;
    for k = find(ismember(F.indices, representatives))
        if k == 1 || k == numel(F.indices), continue; end
        ends = [k-1 k+1];
        segment = F.segment(k);
        if segment == 0 || any(F.segment(ends) ~= segment), continue; end
        L = F.multipliers(:, k-1:k+1);
        g = real(L) - 1;
        modes = g(:,1).*g(:,3) < 0 & ...
            abs(g(:,2)) <= detection.CrossingTolerance & ...
            all(abs(g(:,[1 3])) > detection.CrossingTolerance, 2) & ...
            max(abs(g(:,[1 3])), [], 2) >= detection.MinimumExcursion & ...
            all(abs(imag(L)) <= detection.ImaginaryTolerance, 2) & ...
            ~any(F.trivial(:,ends), 2);
        for mode = find(modes).'
            a = g(mode,1);
            b = g(mode,3);
            w = a/(a-b);
            [~, near] = min(abs([a b]));
            F.bifurcations(end+1) = struct('type', '+1', 'columns', F.indices(ends), ...
                'coordinate', F.coordinate(ends(1)) + w*diff(F.coordinate(ends)), ...
                'mode', mode, 'multiplier', F.multipliers(mode, ends), ...
                'direction', F.eigenvectors(:, mode, ends(near)));
        end
    end
    if numel(F.bifurcations) >= firstAdded
        columns = vertcat(F.bifurcations.columns);
        [~, order] = sort(columns(:,2), 'ascend');
        F.bifurcations = reshape(F.bifurcations(order), 1, []);
    end
end

function F = EmptyFloquet()
    bifurcations = struct('type', {}, 'columns', {}, 'coordinate', {}, 'mode', {}, ...
        'multiplier', {}, 'direction', {});
    F = struct('indices', zeros(1,0), 'coordinate', zeros(1,0), ...
        'accepted', false(1,0), 'reasons', {cell(1,0)}, ...
        'multipliers', complex(zeros(8,0)), 'eigenvectors', complex(zeros(12,8,0)), ...
        'segment', zeros(1,0), 'chart_change', false(1,0), 'trivial', false(8,0), ...
        'bifurcations', bifurcations, 'n_stance', zeros(1,0), ...
        'rank_gap', zeros(1,0), 'seconds', zeros(1,0));
end

function F = JoinFloquet(F, part)
    % Tracking is local to each run. Give its reliable segments new ids.
    valid = part.segment > 0;
    part.segment(valid) = part.segment(valid) + max([0 F.segment]);
    F.eigenvectors = cat(3, F.eigenvectors, part.eigenvectors);
    names = setdiff(fieldnames(F), {'eigenvectors'});
    for k = 1:numel(names)
        name = names{k};
        F.(name) = [F.(name), part.(name)];
    end
end

function valid = ValidPartial(file)
    saved = ReadSaved(file, {'partial'});
    valid = isfield(saved, 'partial') && isscalar(saved.partial) && ...
        all(isfield(saved.partial, {'indices', 'done', 'points'})) && ...
        numel(saved.partial.indices) == numel(saved.partial.done) && ...
        numel(saved.partial.indices) == numel(saved.partial.points) && ...
        isfield(saved.partial.points, 'Z');
end

%% Critical orbits and switching seeds
function [entry, critical] = RefineCrossing(R, b, F, critical, files, numOPTS)
    key = [b.columns b.mode];
    k = FindRecord(critical, key, b.type);
    if ~isempty(k), k = k(1); end
    if ~isempty(k) && RefinementAccepted(critical(k).info)
        entry = critical(k);
        return;
    end
    started = tic;
    record = b;
    [Zc, info] = CriticalOrbitRefinement_Quadruped_v2(R, b, [], numOPTS);
    if any(strcmp(info.status, {'no-sign-change', 'evaluation-failed'}))
        wider = [max(1, b.columns(1)-1), min(size(R,2), b.columns(2)+1)];
        if ~isequal(wider, b.columns)
            record.columns = wider;
            [Zc, info] = CriticalOrbitRefinement_Quadruped_v2(R, ...
                WiderMultipliers(record, b, F), [], numOPTS);
            record.multiplier = 1 + info.test_ends;
        end
    end
    info.daughter_ends = R(:, record.columns);
    entry = struct('key', key, 'type', b.type, 'columns', b.columns, 'mode', b.mode, ...
        'ends', R(:, b.columns), 'record', record, 'Zc', Zc(:), ...
        'Para', R(23:29, record.columns(1)), 'info', info, 'seconds', toc(started));
    if isempty(k), k = numel(critical) + 1; end
    if isempty(critical), critical = entry; else, critical(k) = entry; end
    SaveRecord(files.critical, struct('critical', critical));
end

function record = WiderMultipliers(record, original, F)
    for side = 1:2
        old = find(F.indices == original.columns(side), 1);
        new = find(F.indices == record.columns(side), 1);
        if ~isempty(new) && F.segment(new) ~= 0 && F.segment(new) == F.segment(old)
            record.multiplier(side) = F.multipliers(original.mode, new);
        end
    end
end

function accepted = RefinementAccepted(info)
    accepted = strcmp(info.status, 'refined') || ...
        (strcmp(info.status, 'bracket') && abs(info.g) <= 1e-4);
end

function [entry, switching] = SwitchCrossing(R, critical, switching, files, settings, numOPTS)
    cols = critical.record.columns;
    context = R(:, max(1, cols(1)-30) : min(size(R,2), cols(2)+30));
    provenance = struct('Zc', critical.Zc, 'Para', critical.Para, ...
        'columns', cols, 'context', context, 'preset', settings.AdmissibilityPreset, ...
        'require_retraction', settings.RequireRetraction);
    if settings.SwapPlaneTrials > 0
        provenance.swap_plane_trials = settings.SwapPlaneTrials;
    end
    same = FindRecord(switching, critical.key, critical.type);
    for k = same
        rec = switching(k);
        if rec.radius == settings.Radius && isfield(rec.info, 'daughter_provenance') && ...
                isequaln(rec.info.daughter_provenance, provenance)
            entry = rec;
            return;
        end
    end
    started = tic;
    options = struct('ParentBranch', R, 'AdmissibilityPreset', settings.AdmissibilityPreset, ...
        'RequireRetraction', settings.RequireRetraction, 'SwapPlaneTrials', settings.SwapPlaneTrials);
    [X1, X2, Para, info] = BranchSwitching_Quadruped_v2(critical.Zc, critical.Para, ...
        critical.record, settings.Radius, numOPTS, options);
    info.daughter_provenance = provenance;
    entry = struct('key', critical.key, 'type', critical.type, 'ends', critical.ends, ...
        'radius', settings.Radius, 'X1', X1, 'X2', X2, 'Para', Para, ...
        'info', info, 'seconds', toc(started));
    for k = fliplr(same)
        if switching(k).radius == settings.Radius, switching(k) = []; end
    end
    if isempty(switching), switching = entry; else, switching(end+1) = entry; end
    SaveRecord(files.switching, struct('switching', switching));
end

function k = FindRecord(records, key, type)
    k = [];
    if ~isempty(records)
        k = find(arrayfun(@(r) isequal(r.key, key) && strcmp(r.type, type), records));
    end
end

function records = ReadRecords(file, name, results)
    records = [];
    S = ReadSaved(file, {name});
    if ~isfield(S, name) || ~isstruct(S.(name)), return; end
    for record = reshape(S.(name), 1, [])
        cols = record.key(1:2);
        if ~ColumnsUnchanged(cols, record.ends, results), continue; end
        if strcmp(name, 'critical') && ~isequal(cols, record.record.columns)
            if ~isfield(record.info, 'daughter_ends') || ...
                    ~ColumnsUnchanged(record.record.columns, record.info.daughter_ends, results)
                continue;
            end
        end
        if isempty(records), records = record; else, records(end+1) = record; end %#ok<AGROW>
    end
end

function same = ColumnsUnchanged(cols, ends, results)
    same = all(cols >= 1 & cols <= size(results, 2)) && isequaln(ends, results(:, cols));
end

function S = ReadSaved(file, names)
    S = struct();
    if ~isfile(file), return; end
    try
        names = intersect(who('-file', file), names);
        if ~isempty(names), S = load(file, names{:}); end
    catch
        % A missing or unreadable checkpoint is recomputed.
    end
end

function SaveRecord(file, S)
    temporary = [tempname(fileparts(file)) '.tmp'];
    cleanup = onCleanup(@() DeleteTemporaryRecord(temporary));
    save(temporary, '-struct', 'S');
    [ok, message] = movefile(temporary, file, 'f');
    if ~ok
        error('BranchDaughters_Quadruped_v2:SaveFailed', '%s', message);
    end
end

function DeleteTemporaryRecord(file)
    if isfile(file), delete(file); end
end

function failure = Failure(stage, columns, ray, identifier, message)
    failure = struct('stage', stage, 'columns', columns, 'ray', ray, ...
        'identifier', identifier, 'message', message);
end

%% Ray continuation
function [results, file, gait, rules, flags] = ContinueRay(X1, X2, Para, ray, settings, files, numOPTS)
    runKey = struct('seeds', [X1(:) X2(:)], 'parameters', Para(:), ...
        'radius', settings.Radius, 'steps', settings.RaySteps, ...
        'preset', settings.AdmissibilityPreset, 'require_retraction', settings.RequireRetraction, ...
        'numOPTS', numOPTS);
    file = ExistingRayFile(files.rays, ray);
    stored = struct();
    if settings.Reuse && ~isempty(file)
        try
            stored = load(file, 'results', 'continuationInfo', 'ray');
        catch
            % Recompute an unreadable continuation using the same ray identity.
        end
    end
    reuse = all(isfield(stored, {'continuationInfo', 'results', 'ray'})) && ...
        isequaln(stored.ray, ray) && ...
        all(isfield(stored.continuationInfo, {'daughter_run', 'admissibility', 'flags'})) && ...
        isequaln(stored.continuationInfo.daughter_run, runKey) && size(stored.results, 1) == 29 && ...
        size(stored.results, 2) > 2 && ~any(contains(lower(stored.continuationInfo.flags), ...
            ["solver exception", "numerical issues", "stopped by user"]));
    if reuse
        results = stored.results;
        continuationInfo = stored.continuationInfo;
        flags = continuationInfo.flags;
    else
        logFolder = tempname;
        mkdir(logFolder);
        logCleanup = onCleanup(@() rmdir(logFolder, 's'));
        runOptions = struct('PreserveSeedOrder', true, 'DirectionCount', 1, ...
            'MaxIterationsPerDirection', settings.RaySteps, ...
            'CoupletChangeGraceSteps', settings.RaySteps, ...
            'AdmissibilityPreset', settings.AdmissibilityPreset, ...
            'RequireRetraction', settings.RequireRetraction, ...
            'ResetFigureOnStart', false, 'ClearCommandWindow', false, 'IlluSols', false, ...
            'DisplayCommandStatus', false, 'PromptVelocityZeroCrossing', false, ...
            'DirectionPauseSeconds', 0, 'FailurePauseSeconds', 0, 'RadiusReductionPauseSeconds', 0, ...
            'SaveTempSol', false, 'LogFolder', logFolder, ...
            'TemporarySolutionFile', fullfile(logFolder, 'solution_tempo.mat'));
        if settings.Verbose
            [results, flags, continuationInfo] = NumericalContinuation1D_Quadruped_v2( ...
                X1, X2, Para, settings.Radius, numOPTS, runOptions);
        else
            [~, results, flags, continuationInfo] = evalc( ...
                'NumericalContinuation1D_Quadruped_v2(X1, X2, Para, settings.Radius, numOPTS, runOptions)');
        end
        continuationInfo.log_file = '';
        continuationInfo.temporary_solution_file = '';
        continuationInfo.daughter_run = runKey;
    end

    [~, gait, ~, ~, gaitInfo] = Gait_Identification(results);
    if ~gaitInfo.valid, gait = "Unknown"; end
    % Report measured rule violations even when the settings allow them.
    adm = continuationInfo.admissibility;
    passed = [adm.push; adm.forward; adm.retract];
    rules = any(~passed & adm.valid, 2).';
    if reuse, return; end

    lockFolder = LockRayNaming(files.rays);
    namingCleanup = onCleanup(@() rmdir(lockFolder));
    if isempty(file)
        file = fullfile(files.rays, BranchFileName(results, gait, files.rays));
    end
    SaveRecord(file, struct('results', results, 'continuationInfo', continuationInfo, 'ray', ray));
    clear namingCleanup
end

function lockFolder = LockRayNaming(rayFolder)
    lockFolder = fullfile(rayFolder, '.naming');
    started = tic;
    while toc(started) < 120
        [ok, mkdirMessage, lockId] = mkdir(lockFolder);
        if ok && isempty(lockId)
            return;
        end
        if ~ok
            error('BranchDaughters_Quadruped_v2:RayNamingLockFailed', ...
                'Could not create ray naming lock %s. %s', lockFolder, mkdirMessage);
        end
        pause(0.05);
    end
    error('BranchDaughters_Quadruped_v2:RayNamingLockTimeout', ...
        'Timed out after 120 s waiting for ray naming lock %s.', lockFolder);
end

function file = ExistingRayFile(folder, ray)
    file = '';
    listing = dir(fullfile(folder, '*.mat'));
    for k = 1:numel(listing)
        candidate = fullfile(folder, listing(k).name);
        try
            if isempty(whos('-file', candidate, 'ray')), continue; end
            data = load(candidate, 'ray');
        catch
            continue;
        end
        previous = data.ray;
        if isstruct(previous) && isscalar(previous) && ...
                all(isfield(previous, {'parent', 'columns', 'number'})) && ...
                strcmp(previous.parent, ray.parent) && isequal(previous.columns, ray.columns) && ...
                isequal(previous.number, ray.number)
            file = candidate;
            return;
        end
    end
end

%% Ray matching and edge rows
function candidates = LoadCandidates(knownFolders, branchFile, results, settings)
    candidates = struct('file', branchFile, 'parameter_rows', results(23:29,:), ...
        'curve', BranchPolyline(OrbitSignature(results)));
    for folder = knownFolders(:).'
        listing = dir(fullfile(folder, '*.mat'));
        for j = 1:numel(listing)
            if listing(j).isdir, continue; end
            file = AbsolutePath(fullfile(listing(j).folder, listing(j).name));
            if any(strcmp(file, {candidates.file})), continue; end
            try
                if isempty(whos('-file', file, 'results')), continue; end
                data = load(file, 'results');
            catch
                continue;
            end
            if ~isfield(data, 'results') || ~isnumeric(data.results) || ...
                    ~isreal(data.results) || ~ismatrix(data.results) || ...
                    size(data.results,1) ~= 29 || isempty(data.results)
                continue;
            end
            parameters = data.results(23:29,:);
            if ~any(SameParameters(results(23:29,:), parameters(:,1)))
                continue;
            end
            candidates(end+1) = struct('file', file, 'parameter_rows', parameters, ...
                'curve', BranchPolyline(OrbitSignature(data.results))); %#ok<AGROW>
        end
    end
    if settings.Verbose
        fprintf('Matching rays against the parent and %d stored branches.\n', numel(candidates) - 1);
    end
end

function same = SameParameters(parameters, reference)
    same = all(parameters == reference | abs(parameters - reference) <= 1e-9, 1);
end

function [details, groups] = MatchRay(details, groups, rayResults, candidates, criticalSignature, rules, symmetry, settings)
    tolerance = settings.MatchTolerance;
    window = min(20, size(rayResults,2));
    rayCurve = BranchPolyline(OrbitSignature(rayResults));
    queries = RayImageSignatures(rayResults(:,1:window), rayCurve.signature(:,1:window));
    criticalSignature = MetricSignature(criticalSignature);
    details.travelled_distance = norm(queries{1}(:,end) - criticalSignature);
    % The first two columns are the supplied seeds.
    canCertify = window > 2 && all(rayCurve.valid(1:window)) && ...
        details.travelled_distance >= 10*tolerance;

    [distance, imageIndex] = BestImage(queries, candidates(1).curve, inf);
    candidateIndex = 1;
    if canCertify && distance <= tolerance
        details = SetRayMatch(details, candidates(1).file, imageIndex, distance, 'parent');
        return;
    end
    for j = 2:numel(candidates)
        if ~all(SameParameters(candidates(j).parameter_rows, rayResults(23:29,1)))
            continue;
        end
        [d, image] = BestImage(queries, candidates(j).curve, inf);
        if d < distance
            distance = d;
            imageIndex = image;
            candidateIndex = j;
        end
    end

    closest = candidates(candidateIndex).file;
    match = '';
    if ~canCertify
        status = 'undecided';
    elseif distance <= tolerance
        status = 'certified';
        match = closest;
    else
        status = 'new';
    end
    details = SetRayMatch(details, match, imageIndex, distance, status);

    % Each group represents a daughter of this crossing.
    for j = 1:numel(groups)
        if xor(strcmp(groups(j).status, 'certified'), strcmp(status, 'certified'))
            continue;
        end
        if strcmp(status, 'certified')
            if ~strcmp(groups(j).file, match), continue; end
            if distance < groups(j).median_distance
                groups(j).image_index = imageIndex;
                groups(j).median_distance = distance;
            end
            evidence = RayEvidence(details, '', settings.Root);
        else
            [d, image] = BestImage(queries, groups(j).curve, tolerance);
            if d > tolerance && strcmp(groups(j).status, 'undecided') && strcmp(status, 'new')
                % The shorter ray can be a prefix of the longer ray.
                [d, image] = BestImage(queries, groups(j).curve, tolerance, true);
            end
            if d > tolerance, continue; end
            details = SetRayMatch(details, '', image, d, status);
            evidence = RayEvidence(details, groups(j).file, settings.Root);
            if strcmp(groups(j).status, 'undecided') && strcmp(status, 'new')
                groups(j).file = details.file;
                groups(j).status = status;
                groups(j).curve = rayCurve;
            end
        end
        groups(j).evidence(end+1) = evidence;
        groups(j).rules = groups(j).rules | rules;
        groups(j).symmetry(end+1) = string(symmetry);
        return;
    end

    if strcmp(status, 'certified')
        group = struct('file', match, 'status', status, 'curve', candidates(candidateIndex).curve, ...
            'image_index', imageIndex, 'median_distance', distance, 'rules', rules, ...
            'symmetry', string(symmetry), 'evidence', RayEvidence(details, '', settings.Root));
    else
        if ~isfinite(distance), closest = ''; end
        group = struct('file', details.file, 'status', status, 'curve', rayCurve, ...
            'image_index', 1, 'median_distance', distance, 'rules', rules, ...
            'symmetry', string(symmetry), 'evidence', RayEvidence(details, closest, settings.Root));
    end
    if isempty(groups)
        groups = group;
    else
        groups(end+1) = group;
    end
end

function details = SetRayMatch(details, file, imageIndex, medianDistance, status)
    labels = {'identity', 'hind swap', 'fore swap', 'hind and fore swaps', ...
        'mirror', 'mirror of hind swap', 'mirror of fore swap', 'mirror of hind and fore swaps'};
    details.match = file;
    details.image = labels{imageIndex};
    details.median_distance = medianDistance;
    details.status = status;
end

function evidence = RayEvidence(details, reference, root)
    evidence = sprintf('%s (median %.6g, %s', DisplayPath(details.file, root), ...
        details.median_distance, details.image);
    if ~isempty(reference)
        evidence = sprintf('%s, compared with %s', evidence, DisplayPath(reference, root));
    end
    evidence = string([evidence ')']);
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

function [best, imageIndex] = BestImage(queries, curve, endpointTolerance, reverse)
    if nargin < 4, reverse = false; end
    best = inf;
    imageIndex = 1;
    if ~any(curve.valid), return; end
    for j = 1:numel(queries)
        if reverse
            window = min(20, size(curve.signature,2));
            distances = PolylineDistances(curve.signature(:,1:window), BranchPolyline(queries{j}));
        else
            distances = PolylineDistances(queries{j}, curve);
        end
        distance = median(distances);
        if distance < best && distances(end) <= endpointTolerance
            best = distance;
            imageIndex = j;
        end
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

function edges = EmptyEdges()
    edges = table('Size', [0 13], ...
        'VariableTypes', {'string', 'string', 'string', 'double', 'double', 'double', ...
            'double', 'string', 'double', 'string', 'string', 'string', 'string'}, ...
        'VariableNames', {'parent', 'parent_columns', 'daughter', 'daughter_columns', ...
            'dx', 'energy', 'period', 'multipliers', 'nullity', 'kernel_symmetry', ...
            'rules_broken', 'status', 'evidence'});
end

function edges = AppendEdges(edges, groups, branchFile, bifurcation, crossing, criticalResults, energy, settings)
    columns = bifurcation.columns;
    multiplier = real(bifurcation.multiplier);
    multiplierText = string(sprintf('%.6g / %.6g (columns %d / %d)', ...
        multiplier(1), multiplier(2), columns(1), columns(2)));
    columnText = string(sprintf('%d-%d', columns(1), columns(2)));
    parent = DisplayPath(branchFile, settings.Root);
    ruleNames = ["push" "forward" "retract"];
    for j = 1:numel(groups)
        group = groups(j);
        critical = MetricSignature(OrbitSignature(OrbitImage(criticalResults, group.image_index)));
        daughterColumn = NaN;
        if any(group.curve.valid) && all(isfinite(critical))
            validColumns = find(group.curve.valid);
            [~, k] = min(vecnorm(group.curve.signature(:,validColumns) - critical));
            daughterColumn = validColumns(k);
        end
        symmetry = unique(group.symmetry(strlength(group.symmetry) > 0), 'stable');
        edges(end+1,:) = {parent, columnText, DisplayPath(group.file, settings.Root), ...
            daughterColumn, crossing.dx, energy, criticalResults(22), multiplierText, ...
            crossing.kernel_dimension, strjoin(symmetry, " / "), strjoin(ruleNames(group.rules), " "), ...
            string(group.status), strjoin(group.evidence, " | ")}; %#ok<AGROW>
    end
end
