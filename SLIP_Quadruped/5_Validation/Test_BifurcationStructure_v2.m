function T = Test_BifurcationStructure_v2(floquetFolder, only, stage, options)
%TEST_BIFURCATIONSTRUCTURE_V2 Blind check of the BD1 bifurcation structure.
%   T = Test_BifurcationStructure_v2(FOLDER) reads the whole-branch Floquet
%   analyses FOLDER/<file>_floquet.mat of the nine BD1 road-map branches
%   (PK, BE, BG, FE, FG, GE, GG, HE, HG; FloquetAnalysis_Quadruped_v2 on
%   every column of 0_Road_Map_v2_Canonical) and runs checks V3.2a-d and
%   V4.2 of BUILD_PLAN_Poincare_Floquet_v2.md. Default FOLDER:
%   P2_All_Common_Quadrupedal_Gaits/0_Road_Map_v2_Canonical_Floquet.
%
%   Nothing below uses the expected structure until the end:
%   1. every '+1' detection on every branch is refined to a critical orbit;
%      refined crossings that coincide (orbit signature, any left/right
%      labelling) are one critical orbit;
%   2. from every critical orbit, branch switching finds the branches that
%      leave it (other than the one it was found on) and each ray is
%      continued 15 steps; a ray is on a stored branch if every continued
%      orbit lies within max(1e-4, 0.1 x its distance from the critical
%      orbit) of that branch (any labelling) and its last orbit is nearer
%      that branch than any other (the rule of V4.1d), otherwise it is new;
%   3. the connections found are compared with the expected links
%       PK -> BE, BG, FE, FG, HE, HG   (one orbit)
%       BE -> FE, BE -> HE, BG -> FG, BG -> HG, FG -> GG, HE -> GE
%      and with the critical orbits of the legacy reference experiments.
%   At a symmetry-breaking branch point only the parent's multiplier
%   crosses +1; on the daughter it touches +1, so the daughter has no '+1'
%   detection there, and the stored daughter files start a few
%   continuation steps from the point. The link is therefore shown from the
%   parent side, by construction.
%
%   V3.2a  every '+1' detection refines
%   V3.2b  each expected link: a refined '+1' crossing of the parent whose
%          continued rays run onto every daughter; it is the legacy reference
%          experiment's critical orbit (signature distance, any labelling;
%          dx is reported too but depends on the apex each file stores)
%   V3.2c  nullity of M - I at the link orbits: 4 at PK, 2 elsewhere
%   V3.2d  report: every other critical orbit and where its rays go
%   V4.2   report: all continued rays, on a stored branch or new
%
%   Work is cached in FOLDER/Bifurcation_Audit: refined_<name>.mat and switching_<name>_v2.mat
%   (rays from the critical orbits found on <name>, done in order of
%   increasing dx; each one is logged in switching_progress.txt).
%   Test_BifurcationStructure_v2(FOLDER, NAMES, STAGE), STAGE 'refine'
%   (default) or 'switch', only fills those caches for the listed branches
%   and returns an empty table, so several runs can work in parallel;
%   'switch' needs every refinement done. OPTIONS.MaxSwitchDx (default
%   Inf) leaves critical orbits above that dx unswitched unless cached (the
%   high-speed ones are slow). Test_BifurcationStructure_v2(
%   FOLDER, {}, 'report') evaluates from the caches only (nothing refined
%   or switched; missing work is reported as such) and writes *_report
%   files. Results are saved to FOLDER/Bifurcation_Audit/bifurcation_structure.mat and CSV
%   files there.

    root = fileparts(fileparts(mfilename('fullpath')));
    addpath(fullfile(root,'1_Dynamic_Frameworks','v2'), fullfile(root,'4_Solution_Management'), ...
        fullfile(root,'3_Numerical_Continuation','1_Continuation_Algorithm'), ...
        fullfile(root,'3_Numerical_Continuation','2_Floquet_Algorithm'));
    if nargin < 1 || isempty(floquetFolder)
        floquetFolder = fullfile(root,'P2_All_Common_Quadrupedal_Gaits','0_Road_Map_v2_Canonical_Floquet');
    end
    if nargin < 2, only = {}; end
    if nargin < 3 || isempty(stage), stage = 'refine'; end
    if nargin < 4 || isempty(options), options = struct(); end
    if ~isfield(options, 'MaxSwitchDx'), options.MaxSwitchDx = inf; end
    auditFolder = fullfile(floquetFolder, 'Bifurcation_Audit');   % caches and results
    if ~isfolder(auditFolder), mkdir(auditFolder); end
    work = tempname; mkdir(work);
    here = pwd; cd(work); restore = onCleanup(@() cd(here));
    numOPTS = optimset('Algorithm','levenberg-marquardt','Display','off', ...
        'TolFun',1e-12,'TolX',1e-12,'MaxIter',400,'MaxFunEvals',20000);
    MatchTolerance = 1e-4;          % signature; same orbit <= 5e-4, different >= 9e-3 on the road map
    ParentRatio = 0.25;             % an orbit is on the parent if nearer it than this x its distance to Z_c
    SeedTolerance = 1e-6;           % a stored column is an orbit of another branch (corrected distance)
    swaps = {'', 'hind', 'front', 'both'};
    names = {'PK','BE','BG','FE','FG','GE','GG','HE','HG'};
    files = [{'BD1_20_2_PK'}, cellfun(@(n) ['BD1_10_20_2_' n], names(2:end), 'UniformOutput', false)];
    expected = {{'PK','BE','BG','FE','FG','HE','HG'}, 'PK', 4.43406193516227, 'PK_multigait_bifurcation';
                {'BE','FE'}, 'BE', 4.83363821441153, 'BE_half_bounding_bifurcation';
                {'BE','HE'}, 'BE', 6.04807025559489, 'BE_half_bounding_bifurcation';
                {'BG','HG'}, 'BG', 4.50616110935725, 'BG_half_bounding_bifurcation';
                {'BG','FG'}, 'BG', 5.64566295496185, 'BG_half_bounding_bifurcation';
                {'FG','GG'}, 'FG', 5.91164915262086, 'FG_GG_bifurcation';
                {'HE','GE'}, 'HE', 6.13622287987371, 'GE_HE_bifurcation'};
    legacyRoot = fullfile(root,'3_Numerical_Continuation','2_Floquet_Analysis_v2','reference_experiments');
    run = struct('ResetFigureOnStart', false, 'ClearCommandWindow', false, 'SaveTempSol', false, ...
        'IlluSols', false, 'DisplayCommandStatus', false, 'DirectionPauseSeconds', 0, ...
        'FailurePauseSeconds', 0, 'RadiusReductionPauseSeconds', 0, 'PromptVelocityZeroCrossing', false, ...
        'PreserveSeedOrder', true, 'DirectionCount', 1, 'MaxIterationsPerDirection', 15, ...
        'CoupletChangeGraceSteps', 15);
    rows = cell(0,5);

    %% Branches and their Floquet analyses
    B = struct('name', names, 'file', files, 'R', [], 'F', [], 'sig', []);
    active = 1:numel(B);
    if strcmp(stage, 'refine') && ~isempty(only), active = find(ismember(names, only)); end
    for b = active
        S = load(fullfile(floquetFolder, [files{b} '_floquet.mat']), 'results', 'floquet_results');
        B(b).R = S.results; B(b).F = S.floquet_results;
    end
    Para = B(active(1)).R(23:29,1);
    if any(arrayfun(@(b) norm(B(b).R(23:29,1) - Para), active) > 1e-12)
        error('Test_BifurcationStructure_v2:Para', 'The BD1 branches do not share one parameter set.');
    end

    %% V3.2a refine every '+1' detection
    t0 = tic;
    P = EmptyPoints(); counts = strings(0);
    for b = active
        cacheFile = fullfile(auditFolder, ['refined_' names{b} '.mat']);
        cache = EmptyPoints(); complete = false;
        if isfile(cacheFile), C = load(cacheFile, 'cache'); cache = C.cache; end
        det = B(b).F.bifurcations;
        types = {det.type};
        counts(end+1) = sprintf('%s %d/%d/%d', names{b}, nnz(strcmp(types,'+1')), ...
            nnz(strcmp(types,'-1')), nnz(strcmp(types,'complex'))); %#ok<AGROW>
        for k = find(strcmp(types, '+1'))
            hit = find(strcmp({cache.branch}, names{b}) & ...
                arrayfun(@(p) isequal(p.columns, det(k).columns) && p.mode == det(k).mode, cache), 1);
            if isempty(hit) && strcmp(stage, 'report'), continue; end   % caches only
            if isempty(hit)
                [Zc, info] = CriticalOrbitRefinement_Quadruped_v2(B(b).R, det(k), [], numOPTS);
                cache(end+1) = NewPoint(names{b}, det(k), Zc, info, Para, swaps); %#ok<AGROW>
                save(cacheFile, 'cache', 'complete');
                hit = numel(cache);
            end
            P(end+1) = cache(hit); %#ok<AGROW>
        end
        if ~strcmp(stage, 'report')
            complete = true;
            save(cacheFile, 'cache', 'complete');
        end
    end
    refineSeconds = toc(t0);
    if strcmp(stage, 'refine') && ~isempty(only)
        T = table();
        fprintf('Refined %s: %d points | %.0f s\n', strjoin(names(active), ', '), numel(P), refineSeconds);
        return;
    end
    for b = 1:numel(B)
        B(b).sig = cell(1,4);
        B(b).sig{1} = OrbitSignature(B(b).R);
        for w = 2:4, B(b).sig{w} = RelabelSignature(B(b).sig{1}, swaps{w}); end
    end
    refined = ismember({P.status}, {'refined', 'bracket'});
    rows(end+1,:) = {'V3.2a +1 detections refined', all(refined), nnz(refined), numel(P), ...
        sprintf('detections +1/-1/complex per branch: %s | status: %d refined, %d bracket, %d other | %.0f s', ...
        strjoin(counts, ', '), nnz(strcmp({P.status}, 'refined')), nnz(strcmp({P.status}, 'bracket')), ...
        nnz(~refined), refineSeconds)};
    % A crossing whose bracket holds an orbit of another branch (e.g. the
    % seed a file was started from) mixes two branches: reported, not used.
    seedOf = strings(1, numel(P));
    for i = find(refined)
        b = find(strcmp(names, P(i).branch));
        for c = P(i).columns
            sc = B(b).sig{1}(:,c);
            for k = setdiff(1:numel(B), b)
                [d0, w] = min(cellfun(@(Q) PolylineNearest(sc, Q), B(k).sig));
                if d0 > 2e-3, continue; end
                d = ClosestOnBranch(sc, B(k).R, B(k).sig{w}, [], Para, swaps{w}, ParentRatio, numOPTS);
                if d <= SeedTolerance
                    seedOf(i) = sprintf('column %d of %s is an orbit of %s (%.0e)', c, P(i).branch, names{k}, d);
                end
            end
        end
    end
    usable = refined & seedOf == "";

    %% Critical orbits: coinciding refined crossings
    n = numel(P); D = inf(n);
    for i = 1:n
        for j = 1:n
            if i ~= j && usable(i) && usable(j)
                D(i,j) = min(vecnorm(P(i).sigs - P(j).sigs(:,1)));
            end
        end
    end
    D = min(D, D.');
    group = conncomp(graph(double(D <= MatchTolerance), 'omitselfloops'));
    rep = zeros(1, max(group));              % the member refined best represents the orbit
    for g = 1:max(group)
        members = find(group == g & usable);
        if isempty(members), continue; end
        [~, k] = min(arrayfun(@(i) abs(P(i).g), members)); rep(g) = members(k);
    end

    %% Branch switching and continuation from every critical orbit (cached per branch)
    t0 = tic;
    todo = names;
    if strcmp(stage, 'switch') && ~isempty(only), todo = only; end
    if strcmp(stage, 'report'), todo = {}; end            % use the caches only
    SW = cell(1, max(group));
    gs = find(rep > 0);
    [~, order] = sort(arrayfun(@(g) P(rep(g)).dx, gs));      % slowest (high-speed) orbits last
    for g = gs(order)
        i = rep(g); b = find(strcmp(names, P(i).branch));
        cacheFile = fullfile(auditFolder, ['switching_' names{b} '_v2.mat']);
        sw = EmptySwitching();
        if isfile(cacheFile), C = load(cacheFile, 'sw'); sw = C.sw; end
        key = [P(i).columns P(i).mode];
        hit = find(arrayfun(@(s) isequal(s.key, key) && abs(s.dx - P(i).dx) < 1e-9, sw), 1);
        if isempty(hit)
            if ~ismember(names{b}, todo) || P(i).dx > options.MaxSwitchDx, continue; end
            sw(end+1) = SwitchAndContinue(P(i), B(b).R, Para, numOPTS, run); %#ok<AGROW>
            save(cacheFile, 'sw');
            hit = numel(sw);
            fid = fopen(fullfile(auditFolder, 'switching_progress.txt'), 'a');
            fprintf(fid, '%s dx %.6f switched (%s)\n', P(i).branch, P(i).dx, char(datetime('now')));
            fclose(fid);
        end
        SW{g} = sw(hit);
    end
    switchSeconds = toc(t0);
    if strcmp(stage, 'switch') && ~isempty(only)
        T = table();
        fprintf('Switched from %s | %.0f s\n', strjoin(only, ', '), switchSeconds);
        return;
    end

    %% Where each continued ray goes
    critical = struct('group', {}, 'point', {}, 'branch', {}, 'dx', {}, 'nullity', {}, 'members', {}, ...
        'status', {}, 'rays', {});
    for g = find(rep > 0)
        i = rep(g); s = SW{g};
        sc = P(i).sigs(:,1);
        rays = struct('branch', {}, 'labelling', {}, 'ratio', {}, 'own_end', {}, 'other_end', {}, ...
            'n', {}, 'dx_end', {});
        if ~isempty(s)
            for r = 1:numel(s.rays)
                rays(end+1) = ClassifyRay(s.rays(r).R, sc, B, names, swaps); %#ok<AGROW>
            end
        end
        status = 'not switched';
        if ~isempty(s), status = s.status; end
        critical(end+1) = struct('group', g, 'point', i, 'branch', P(i).branch, 'dx', P(i).dx, ...
            'nullity', P(i).nullity, 'members', {unique({P(group == g & usable).branch})}, ...
            'status', status, 'rays', {rays}); %#ok<AGROW>
    end

    %% V3.2b links, V3.2c nullity
    links = struct('parent', {}, 'daughters', {}, 'found', {}, 'critical', {}, 'dx_parent', {}, ...
        'legacy', {}, 'legacy_distance', {}, 'labelling', {}, 'ratio', {}, 'own_end', {}, ...
        'nullity', {}, 'singular_values', {}, 'rays', {});
    nullOK = true; nullNotes = strings(0);
    for e = 1:size(expected,1)
        want = expected{e,1}; parent = expected{e,2}; daughters = setdiff(want, {parent}, 'stable');
        nd = numel(daughters);
        L = struct('parent', parent, 'daughters', {daughters}, 'found', false, 'critical', NaN, ...
            'dx_parent', NaN, 'legacy', expected{e,3}, 'legacy_distance', NaN, ...
            'labelling', {repmat({''}, 1, nd)}, 'ratio', NaN(1,nd), 'own_end', NaN(1,nd), ...
            'nullity', NaN, 'singular_values', NaN(1,8), 'rays', '');
        for c = 1:numel(critical)
            K = critical(c);
            if ~strcmp(K.branch, parent), continue; end
            if e > 1 && any(strcmp(K.members, 'PK')), continue; end   % secondary links are away from PK
            on = arrayfun(@(r) ~strcmp(r.branch, 'new'), K.rays);
            if ~all(ismember(daughters, {K.rays(on).branch})), continue; end
            L.found = true; L.critical = c; i = K.point;
            L.dx_parent = P(i).dx; L.nullity = P(i).nullity; L.singular_values = P(i).sv(:).';
            for d = 1:nd
                hits = K.rays(on & strcmp({K.rays.branch}, daughters{d}));
                [~, k] = min([hits.own_end]);
                labs = {hits.labelling}; labs(cellfun(@isempty, labs)) = {'same'};
                L.labelling{d} = strjoin(unique(labs), '+');
                L.ratio(d) = max([hits.ratio]); L.own_end(d) = hits(k).own_end;
            end
            L.rays = strjoin(arrayfun(@RayText, K.rays, 'UniformOutput', false), ', ');
            Zl = LegacyCriticalOrbit(fullfile(legacyRoot, expected{e,4}, 'artifacts', '02_refinement', ...
                'refined_candidates.mat'), expected{e,3});
            if ~isempty(Zl)
                L.legacy_distance = min(arrayfun(@(w) norm(OrbitSignature(Relabel([Zl(1:22); Para], ...
                    swaps{w})) - P(i).sigs(:,1)), 1:4));
            end
            break;
        end
        links(end+1) = L; %#ok<AGROW>
        wantNull = 2 + 2*(e == 1);
        if L.found
            nullOK = nullOK && L.nullity == wantNull;
            nullNotes(end+1) = sprintf('%s %d (%s)', LinkName(L), L.nullity, ...
                mat2str(L.singular_values(1:5), 2)); %#ok<AGROW>
        else
            nullOK = false;
        end
        legacyDiff = abs(L.dx_parent - L.legacy);
        if isfinite(L.legacy_distance)
            legacyOK = L.legacy_distance <= MatchTolerance;     % same orbit, whatever apex each stores
        else
            legacyOK = legacyDiff <= 1e-4;
        end
        pass = L.found && legacyOK;
        if L.found
            note = sprintf(['parent crossing refined at dx %.8f | legacy dx %.8f (|d| %.1e), legacy critical ' ...
                'orbit at signature distance %.1e | rays: %s'], L.dx_parent, L.legacy, legacyDiff, ...
                L.legacy_distance, L.rays);
        else
            note = 'no refined parent crossing whose rays run onto every daughter';
        end
        rows(end+1,:) = {['V3.2b ' LinkName(L)], pass, L.legacy_distance, MatchTolerance, note}; %#ok<AGROW>
    end
    rows(end+1,:) = {'V3.2c nullity of M - I', nullOK, NaN, NaN, ...
        sprintf('expected 4 at PK, 2 elsewhere: %s', strjoin(nullNotes, ' ; '))};

    %% V3.2d every other critical orbit, V4.2 all rays
    used = [links.critical];
    other = setdiff(1:numel(critical), used(isfinite(used)));
    rows(end+1,:) = {'V3.2d other critical orbits (report)', true, numel(other), NaN, sprintf( ...
        '%s | not used (bracket mixes two branches): %s | refinement %.0f s, switching %.0f s', ...
        ListOrNone(arrayfun(@(c) sprintf('%s %.4f (nullity %d%s) -> %s', critical(c).branch, critical(c).dx, ...
        critical(c).nullity, ternary(numel(critical(c).members) > 1, [', also on ' ...
        strjoin(setdiff(critical(c).members, {critical(c).branch}), '/')], ''), ...
        ternary(strcmp(critical(c).status, 'not switched'), 'not switched', ...
        ListOrNone(arrayfun(@RayText, critical(c).rays, 'UniformOutput', false)))), other, 'UniformOutput', false)), ...
        ListOrNone(arrayfun(@(i) sprintf('%s dx %.4f (%s)', P(i).branch, P(i).dx, seedOf(i)), ...
        find(seedOf ~= ""), 'UniformOutput', false)), refineSeconds, switchSeconds)};
    allRays = [critical.rays];
    if isempty(allRays), allRays = struct('branch', {}); end
    nOn = nnz(~strcmp({allRays.branch}, 'new'));
    rows(end+1,:) = {'V4.2 continued rays (report)', true, nOn, numel(allRays), sprintf( ...
        '%d of %d rays from %d critical orbits run onto a stored BD1 branch; the rest are new', ...
        nOn, numel(allRays), numel(critical))};

    %% Output (a 'report' run writes *_report files, never the full run's)
    T = cell2table(rows, 'VariableNames', {'ID','Pass','Value','Limit','Note'});
    tag = '';
    if strcmp(stage, 'report'), tag = '_report'; end
    points = P; %#ok<NASGU>
    save(fullfile(auditFolder, ['bifurcation_structure' tag '.mat']), 'T', 'points', 'group', 'rep', 'critical', ...
        'links', 'seedOf', 'D');
    writetable(T, fullfile(auditFolder, ['bifurcation_structure_checks' tag '.csv']));
    PT = table(string({P.branch}).', cell2mat({P.columns}.'), [P.coordinate].', [P.dx].', ...
        string({P.status}).', [P.g].', [P.nullity].', group(:), seedOf(:), ...
        'VariableNames', {'branch','columns','detected_dx','refined_dx','status','g','nullity', ...
        'critical_orbit','not_used'});
    writetable(PT, fullfile(auditFolder, ['refined_plus1_points' tag '.csv']));
    CT = table([critical.group].', string({critical.branch}).', [critical.dx].', [critical.nullity].', ...
        string(cellfun(@(m) strjoin(m, ' '), {critical.members}, 'UniformOutput', false)).', ...
        string(arrayfun(@(K) ListOrNone(arrayfun(@RayText, K.rays, 'UniformOutput', false)), critical, ...
        'UniformOutput', false)).', 'VariableNames', {'critical_orbit','branch','dx','nullity', ...
        'crossing_on','rays'});
    writetable(CT, fullfile(auditFolder, ['critical_orbits' tag '.csv']));
    LT = table(string({links.parent}).', string(cellfun(@(d) strjoin(d, ' '), {links.daughters}, ...
        'UniformOutput', false)).', [links.found].', [links.dx_parent].', [links.legacy].', ...
        [links.legacy_distance].', [links.nullity].', ...
        string(cellfun(@(x) mat2str(x, 2), {links.ratio}, 'UniformOutput', false)).', ...
        string(cellfun(@(x) mat2str(x, 2), {links.own_end}, 'UniformOutput', false)).', ...
        string(cellfun(@(x) strjoin(cellfun(@(s) ternary(isempty(s), 'same', s), x, ...
        'UniformOutput', false), ' '), {links.labelling}, 'UniformOutput', false)).', ...
        'VariableNames', {'parent','daughters','found','dx_parent','dx_legacy','legacy_orbit_distance', ...
        'nullity','max_own_over_moved','own_at_end','labellings'});
    writetable(LT, fullfile(auditFolder, ['bifurcation_links' tag '.csv']));
    disp(T)
    fprintf('Bifurcation structure: %d/%d checks passed.\n', nnz(T.Pass), height(T));
end

%% Switching
function sw = EmptySwitching()
    sw = struct('key', {}, 'branch', {}, 'dx', {}, 'status', {}, 'kernel_dimension', {}, 'rays', {}, ...
        'seconds', {});
end

function s = SwitchAndContinue(p, R, Para, numOPTS, run)
    % Branch switching at the critical orbit of point P (parent branch R),
    % then 15 continuation steps along every ray.
    t0 = tic;
    [X1, X2, ~, info] = BranchSwitching_Quadruped_v2(p.Zc, Para, p.record, 0.01, numOPTS, ...
        struct('ParentBranch', R));
    rays = struct('X1', {}, 'X2', {}, 'R', {});
    for r = 1:size(X2,2)
        try
            Rr = NumericalContinuation1D_Quadruped_v2(X1(:,r), X2(:,r), Para, 0.05, numOPTS, run);
        catch
            Rr = [[X1(:,r); Para], [X2(:,r); Para]];
        end
        rays(end+1) = struct('X1', X1(:,r), 'X2', X2(:,r), 'R', Rr); %#ok<AGROW>
    end
    kd = NaN;
    if isfield(info.kernel, 'dimension'), kd = info.kernel.dimension; end
    s = struct('key', [p.columns p.mode], 'branch', p.branch, 'dx', p.dx, 'status', info.status, ...
        'kernel_dimension', kd, 'rays', {rays}, 'seconds', toc(t0));
end

function ray = ClassifyRay(Rr, sc, B, names, swaps)
    % Stored branch (and labelling) the continued orbits of a ray lie on.
    % Stored daughter files end a few continuation steps short of the
    % branch point, so a continued orbit is judged only where the stored
    % branch exists (its nearest point is not beyond an end of the stored
    % polyline). On the branch: at least 5 orbits judged, every judged one
    % within max(1e-4, 0.1 x its distance from the critical orbit), and the
    % last orbit nearer this branch than any other. Otherwise 'new'.
    cont = Rr(:, min(3, size(Rr,2)):end);
    sr = OrbitSignature(cont);
    moved = vecnorm(sr - sc);
    best = struct('branch', 'new', 'labelling', '', 'ratio', NaN, 'own_end', NaN, 'other_end', NaN, ...
        'n', size(cont,2), 'dx_end', cont(1,end));
    endDist = inf(numel(B), 4);
    for k = 1:numel(B)
        for w = 1:4
            own = zeros(1, size(sr,2)); beyond = false(1, size(sr,2));
            for j = 1:size(sr,2)
                [own(j), beyond(j)] = PolylineDistance(sr(:,j), B(k).sig{w});
            end
            endDist(k,w) = own(end);
            judged = ~beyond;
            if nnz(judged) >= 5 && all(own(judged) <= max(1e-4, 0.1*moved(judged))) && ~beyond(end) && ...
                    (strcmp(best.branch, 'new') || own(end) < best.own_end)
                best.branch = names{k}; best.labelling = swaps{w};
                big = judged & own > 1e-4;
                best.ratio = max([0, own(big)./moved(big)]); best.own_end = own(end);
            end
        end
    end
    if ~strcmp(best.branch, 'new')
        k = find(strcmp(names, best.branch));
        best.other_end = min(min(endDist(setdiff(1:numel(B), k), :)));
        if ~(best.own_end < best.other_end)
            best.branch = 'new'; best.labelling = '';
        end
    end
    ray = best;
end

function text = RayText(r)
    if strcmp(r.branch, 'new')
        text = sprintf('new (%d orbits to dx %.3f)', r.n, r.dx_end);
    else
        text = sprintf('%s%s', r.branch, ternary(isempty(r.labelling), '', [' ' r.labelling]));
    end
end

%% Points
function P = EmptyPoints()
    P = struct('branch', {}, 'columns', {}, 'mode', {}, 'coordinate', {}, 'record', {}, 'status', {}, ...
        'dx', {}, 'g', {}, 'Zc', {}, 'lambda', {}, 'sv', {}, 'nullity', {}, 'sigs', {});
end

function p = NewPoint(branch, record, Zc, info, Para, swaps)
    sv = NaN(8,1); nullity = NaN;
    if ~isempty(info.M)
        sv = sort(svd(info.M - eye(8)));
        nullity = nnz(sv <= 1e-3);
    end
    sigs = zeros(23,4);
    for w = 1:4, sigs(:,w) = OrbitSignature(Relabel([Zc(:); Para], swaps{w})); end
    lambda = info.lambda;
    if isempty(lambda), lambda = complex(NaN(8,1)); end
    p = struct('branch', branch, 'columns', record.columns, 'mode', record.mode, ...
        'coordinate', record.coordinate, 'record', record, 'status', info.status, 'dx', Zc(1), ...
        'g', info.g, 'Zc', Zc(:), 'lambda', lambda(:), 'sv', sv, 'nullity', nullity, 'sigs', sigs);
end

%% Helpers
function R = Relabel(R, swap)
    % Swap the leg labels of the hind pair (BL<->BR), the front pair
    % (FL<->FR) or both: states [a da] and events [TD LO].
    if any(strcmp(swap, {'hind', 'both'}))
        R([6 7 14 15 10 11 18 19],:) = R([10 11 18 19 6 7 14 15],:);
    end
    if any(strcmp(swap, {'front', 'both'}))
        R([8 9 16 17 12 13 20 21],:) = R([12 13 20 21 8 9 16 17],:);
    end
end

function sig = RelabelSignature(sig, swap)
    % OrbitSignature of the relabelled orbits, from the signature itself:
    % period and energy are unchanged (left/right symmetry within a pair),
    % the event phases are permuted and re-referenced to the new back-left
    % touchdown. Event order: BL_TD BL_LO FL_TD FL_LO BR_TD BR_LO FR_TD FR_LO.
    switch swap
        case 'hind',  order = [5 6 3 4 1 2 7 8];
        case 'front', order = [1 2 7 8 5 6 3 4];
        case 'both',  order = [5 6 7 8 1 2 3 4];
        otherwise,    return;
    end
    phase = [zeros(1, size(sig,2)); atan2(sig(17:23,:), sig(10:16,:))/(2*pi)];
    phase = phase(order, :);
    rel = phase(2:8,:) - phase(1,:);
    sig(10:16,:) = cos(2*pi*rel);
    sig(17:23,:) = sin(2*pi*rel);
end

function Z = LegacyCriticalOrbit(file, coordinate)
    % The legacy refined critical orbit: the first 22- or 29-entry state
    % vector stored in the reference experiment's refinement report whose
    % first entry (dx) is the reported refined coordinate. [] if none.
    Z = [];
    if ~isfile(file), return; end
    Z = Search(load(file));
    function z = Search(x)
        z = [];
        if isnumeric(x)
            if ~isreal(x) || isempty(x) || ~ismatrix(x), return; end
            if any(size(x,1) == [22 29])
                k = find(abs(x(1,:) - coordinate) <= 1e-9, 1);
                if ~isempty(k), z = x(:,k); end
            elseif any(size(x,2) == [22 29])
                k = find(abs(x(:,1) - coordinate) <= 1e-9, 1);
                if ~isempty(k), z = x(k,:).'; end
            end
        elseif isstruct(x)
            f = fieldnames(x);
            for e = 1:numel(x)
                for i = 1:numel(f)
                    z = Search(x(e).(f{i}));
                    if ~isempty(z), return; end
                end
            end
        elseif iscell(x)
            for i = 1:numel(x)
                z = Search(x{i});
                if ~isempty(z), return; end
            end
        end
    end
end

function [d, j] = PolylineNearest(p, Q)
    % distance to the polyline and the segment index (columns j, j+1)
    A = Q(:,1:end-1); V = diff(Q, 1, 2); VV = max(sum(V.^2, 1), realmin);
    W = p - A;
    s = min(max(sum(W.*V, 1)./VV, 0), 1);
    [d, j] = min(vecnorm(W - V.*s));
end

function [dmin, Zbest] = ClosestOnBranch(target, R, sigD, sigParent, Para, swap, ratio, numOPTS)
    % Orbit of branch R (signatures SIGD in labelling SWAP) nearest to the
    % orbit with signature TARGET on the parent (polyline SIGPARENT; [] for
    % no parent). Only orbits of R that are not on the parent count: stored
    % columns on the parent (e.g. a seed) are skipped, and so are corrected
    % orbits nearer the parent than RATIO x their distance to TARGET.
    % Searched around the nearest such column, one step beyond the end of
    % its run of columns; orbits between two columns are the anchors on the
    % chord corrected onto the branch with the hyperplane normal to it.
    n = size(R, 2);
    dmin = inf; Zbest = NaN(22,1);
    onParent = false(1, n);
    for c = 1:n
        if isempty(sigParent), break; end
        onParent(c) = PolylineNearest(sigD(:,c), sigParent) < ratio * norm(sigD(:,c) - target);
    end
    genuine = find(~onParent);
    if isempty(genuine), return; end
    [~, q] = min(vecnorm(sigD(:,genuine) - target)); jg = genuine(q);
    a = jg; while a > 1 && ~onParent(a-1), a = a - 1; end
    b = jg; while b < n && ~onParent(b+1), b = b + 1; end
    if b == a
        dmin = norm(sigD(:,jg) - target); Zbest = R(1:22,jg);
        return;
    end
    lo = max(jg - 1, a); hi = min(jg + 1, b);
    if lo == a, lo = a - 1; end                      % one step beyond the run
    if hi == b, hi = b + 1; end
    guess = [];
    quick = optimset(numOPTS, 'MaxIter', 25, 'MaxFunEvals', 25*30);   % a good anchor converges in a few steps
    fminbnd(@Objective, lo, hi, optimset('TolX', 1e-10, 'Display', 'off'));   % keeps the best orbit seen

    function f = Objective(s)
        k = min(max(floor(s), a), b - 1); t = s - k;
        Za = EventTimingRegulation(R(1:22,k));
        Zb = SameSheet(EventTimingRegulation(R(1:22,k+1)), Za, Para);
        dv = Zb - Za; dv(14:21) = Wrapped(dv(14:21), Za(22));
        A = EventTimingRegulation(Za + t*dv);
        if isempty(guess), guess = A; end
        f = 1e6;
        try
            [Z, ~, flag] = fsolve(@(z) BranchResidual(z, A, dv, Scale(Za, Zb), Para), guess, quick);
        catch
            return;
        end
        Z = EventTimingRegulation(Z);
        if flag <= 0 || ~(norm(Residual(Z, Para), inf) <= AcceptResidual(Z)), return; end
        sig = OrbitSignature(Relabel([Z; Para], swap));
        dT = norm(sig - target);
        if ~isempty(sigParent) && PolylineNearest(sig, sigParent) < ratio * dT, return; end   % on the parent
        guess = Z;
        f = dT^2;
        if dT < dmin, dmin = dT; Zbest = Z; end
    end
end

function Zb = SameSheet(Zb, Za, Para)
    % both ends written at the same apex of their orbits (as in the refinement)
    pa = mod(Za(14), Za(22))/Za(22); pb = mod(Zb(14), Zb(22))/Zb(22);
    if abs(mod(pa - pb + 0.5, 1) - 0.5) <= 0.05, return; end
    moved = PoincareSectionRegulation([Zb; Para], struct('Rule', 'target', 'TargetPhaseBL', pa));
    Zb = EventTimingRegulation(moved(1:22));
end

function r = BranchResidual(z, A, d, scale, Para)
    dz = z - A;
    dz(14:21) = Wrapped(dz(14:21), A(22));
    r = [Residual(z, Para); dot(dz./scale, d./scale)];
end

function r = Residual(z, Para)
    r = Quadrupedal_ZeroFun_v2(z(:).', Para(:).', 'skipSolve');
    r = r(:);
end

function tol = AcceptResidual(Z)
    tol = 1e-9;
    if Z(1) >= 15, tol = 1e-6; end
end

function dt = Wrapped(dt, T)
    dt = mod(dt + 0.5*T, T) - 0.5*T;
end

function scale = Scale(Za, Zb)
    T = mean([Za(22) Zb(22)]);
    scale = [10; 1; 1; 0.5; 0.5; 0.3*ones(8,1); max(0.05, 0.25*T)*ones(8,1); max(0.1, 0.5*T)];
end

function [d, beyond] = PolylineDistance(p, Q)
    % distance to the polyline; BEYOND: the nearest point is an end of the
    % polyline and P lies past it
    A = Q(:,1:end-1); V = diff(Q, 1, 2); VV = max(sum(V.^2, 1), realmin);
    W = p - A;
    t = sum(W.*V, 1)./VV;
    s = min(max(t, 0), 1);
    [d, k] = min(vecnorm(W - V.*s));
    beyond = (k == 1 && t(1) < 0) || (k == numel(t) && t(end) > 1);
end

function name = LinkName(L)
    name = sprintf('%s->%s', L.parent, strjoin(L.daughters, '/'));
end

function text = ListOrNone(items)
    if isempty(items), text = 'none'; else, text = strjoin(items, ', '); end
end

function out = ternary(condition, a, b)
    if condition, out = a; else, out = b; end
end
