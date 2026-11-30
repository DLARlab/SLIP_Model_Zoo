function T = Test_BranchSwitching_v2()
%TEST_BRANCHSWITCHING_V2 Phase-4 validation at the pronking multi-gait point.
%   T = Test_BranchSwitching_v2() runs checks V4.1a-d of
%   BUILD_PLAN_Poincare_Floquet_v2.md on the PK parent branch of the
%   legacy reference experiment and returns a table (ID, Pass, Value,
%   Limit, Note). The six held-out daughter branches (BD1 BE, BG, FE, FG,
%   HE, HG) are used only for comparison, never as input.
%
%   V4.1a  Detection + refinement: the '+1' crossing near dx = 4.4341 is
%          refined to the legacy corrected critical orbit (dx 4.43406194).
%   V4.1b  Critical space: dim ker(M - I) = 4 (parent tangent + 3).
%   V4.1c  Branch switching finds all six held-out daughter classes (in
%          any left/right labeling). Branches that match nothing known are
%          reported, not failed.
%   V4.1d  Continuing each matched seed pair 15 steps stays on its branch:
%          every continued orbit (not the seeds) lies within max(1e-4,
%          0.1 x its distance from the critical orbit) of its own branch
%          (the V4.1c rule), and the last one is nearer its own branch than
%          any other known one. All branches meet at the critical orbit, so
%          a fixed separation ratio cannot hold near it; the held-out files
%          start 0.015-0.024 (signature) from it, nearer than seed X1.

    root = fileparts(fileparts(mfilename('fullpath')));
    addpath(fullfile(root,'1_Dynamic_Frameworks','v2'), fullfile(root,'4_Solution_Management'), ...
        fullfile(root,'3_Numerical_Continuation','1_Continuation_Algorithm'), ...
        fullfile(root,'3_Numerical_Continuation','2_Floquet_Algorithm'));
    legacy = fullfile(root,'3_Numerical_Continuation','2_Floquet_Analysis_v2', ...
        'reference_experiments','PK_multigait_bifurcation');
    S = load(fullfile(legacy,'data','parent_branch','PK_20_2.mat'), 'results');
    R = S.results; Para = R(23:29,1);
    work = tempname; mkdir(work);
    here = pwd; cd(work); restore = onCleanup(@() cd(here));
    numOPTS = optimset('Algorithm','levenberg-marquardt','Display','off', ...
        'TolFun',1e-12,'TolX',1e-12,'MaxIter',400,'MaxFunEvals',20000);
    rows = cell(0,5);

    %% V4.1a detection and refinement
    t0 = tic;
    F = FloquetAnalysis_Quadruped_v2(R, 190:202, [], struct('Verbose', false, ...
        'LogFile', fullfile(work, 'floquet.log')));
    plus = F.bifurcations(strcmp({F.bifurcations.type}, '+1'));
    if isempty(plus)
        rows(end+1,:) = {'V4.1a refinement', false, NaN, 1e-4, 'no +1 detection in columns 190-202'};
        T = Finish(rows); return;
    end
    [~, k] = min(abs([plus.coordinate] - 4.43412));
    rec = plus(k);
    [Zc, rinfo] = CriticalOrbitRefinement_Quadruped_v2(R, rec, [], numOPTS);
    dxRef = 4.43406193516227;
    rows(end+1,:) = {'V4.1a refinement', strcmp(rinfo.status, 'refined') && abs(Zc(1) - dxRef) <= 1e-4, ...
        abs(Zc(1) - dxRef), 1e-4, sprintf(['detected +1 at dx %.6f (columns %d-%d, %d detections in window) | ' ...
        'refined dx %.8f in %d evaluations, |g| = %.1e, status %s | %.0f s'], rec.coordinate, rec.columns, ...
        numel(F.bifurcations), Zc(1), height(rinfo.history) - 2, abs(rinfo.g), rinfo.status, toc(t0))};

    %% V4.1b critical space and V4.1c branches
    t0 = tic;
    [X1, X2, ~, sinfo] = BranchSwitching_Quadruped_v2(Zc, Para, rec, 0.01, numOPTS, ...
        struct('ParentBranch', R));
    sv = sort(sinfo.kernel.singular_values);
    rows(end+1,:) = {'V4.1b critical space', sinfo.kernel.dimension == 4, sinfo.kernel.dimension, 4, ...
        sprintf('smallest singular values of M - I: %s | tangent removed at %.1e', ...
        mat2str(sv(1:5), 2), sinfo.kernel.removed_singular_value)};

    % Known branches: the six held-out daughters and the road map's BD1
    % gallops GE/GG, each in all four left/right labelings (swap the hind
    % pair, the front pair, both). Relabelled orbits are distinct solutions
    % with the same body motion, so a branch may be found in any labeling.
    names = {'BE','BG','FE','FG','HE','HG'};
    files = [cellfun(@(n) fullfile(legacy,'data','held_out_daughter_branches',['BD1_20_2_' n '.mat']), ...
        names, 'UniformOutput', false), ...
        cellfun(@(n) fullfile(root,'P2_All_Common_Quadrupedal_Gaits','0_Road_Map_v2_Canonical',['BD1_10_20_2_' n '.mat']), ...
        {'GE','GG'}, 'UniformOutput', false)];
    labels = [names, {'map GE', 'map GG'}];
    swaps = {'', 'hind', 'front', 'both'};
    known = struct('name', {}, 'class', {}, 'sig', {}, 'heldout', {});
    for i = 1:numel(files)
        L = load(files{i}, 'results');
        for w = 1:4
            known(end+1) = struct('name', strtrim([labels{i} ' ' swaps{w}]), 'class', labels{i}, ...
                'sig', OrbitSignature(Relabel(L.results, swaps{w})), 'heldout', i <= 6); %#ok<AGROW>
        end
    end
    sigC = OrbitSignature([Zc; Para]);
    nr = size(X2,2); match = zeros(1,nr); relative = NaN(1,nr);
    for r = 1:nr
        s2 = OrbitSignature([X2(:,r); Para]);
        d = arrayfun(@(K) PolylineDistance(s2, K.sig), known);
        [dmin, match(r)] = min(d);
        relative(r) = dmin / norm(s2 - sigC);
    end
    onKnown = relative <= 0.1;
    heldFound = unique({known(match(onKnown & [known(match).heldout])).class});
    gaits = cellfun(@(g) g{2}, {sinfo.rays.gait}, 'UniformOutput', false);
    unknown = find(~onKnown);
    pass = numel(heldFound) == 6;
    rows(end+1,:) = {'V4.1c held-out daughters found', pass, numel(heldFound), 6, sprintf([ ...
        '%d rays: %s | relative distance %s | gaits at 2r %s | not in the road map: rays %s | ' ...
        '%d trials, %d accepted | %.0f s'], nr, ...
        strjoin(arrayfun(@(r) RayLabel(known(match(r)).name, onKnown(r)), 1:nr, 'UniformOutput', false), ', '), ...
        mat2str(relative, 2), strjoin(gaits, ' '), mat2str(unknown), height(sinfo.trials), ...
        nnz(sinfo.trials.accepted), toc(t0))};
    save(fullfile(work, 'phase4_switch.mat'), 'Zc', 'rinfo', 'X1', 'X2', ...
        'sinfo', 'match', 'relative', 'rec', 'known');

    %% V4.1d continuation along each ray stays on its branch
    t0 = tic;
    run = struct('ResetFigureOnStart', false, 'ClearCommandWindow', false, 'SaveTempSol', false, ...
        'IlluSols', false, 'DisplayCommandStatus', false, 'DirectionPauseSeconds', 0, ...
        'FailurePauseSeconds', 0, 'RadiusReductionPauseSeconds', 0, 'PromptVelocityZeroCrossing', false, ...
        'PreserveSeedOrder', true, 'DirectionCount', 1, 'MaxIterationsPerDirection', 15, ...
        'CoupletChangeGraceSteps', 15);
    ok = true; notes = strings(0); worst = 0; rays = cell(1,nr);
    for r = 1:nr
        Rr = NumericalContinuation1D_Quadruped_v2(X1(:,r), X2(:,r), Para, 0.05, numOPTS, run);
        rays{r} = Rr;
        sr = OrbitSignature(Rr(:,3:end));    % the continued orbits (columns 1-2 are the seeds, V4.1c)
        if onKnown(r)
            own = arrayfun(@(j) PolylineDistance(sr(:,j), known(match(r)).sig), 1:size(sr,2));
            moved = vecnorm(sr - sigC);
            others = find(~strcmp({known.class}, known(match(r)).class));
            nearEnd = min(arrayfun(@(k) PolylineDistance(sr(:,end), known(k).sig), others));
            onBranch = own <= max(1e-4, 0.1*moved);
            good = all(onBranch) && own(end) < nearEnd;
            ok = ok && good;
            ratio = max([0, own(own > 1e-4)./moved(own > 1e-4)]);
            worst = max(worst, ratio);
            notes(end+1) = sprintf('%s %d cols dx %.3f-%.3f own/moved max %.2g, end: own %.1e other %.1e%s', ...
                known(match(r)).name, size(Rr,2), min(Rr(1,:)), max(Rr(1,:)), ratio, own(end), ...
                nearEnd, ternary(good, '', ' FAIL')); %#ok<AGROW>
        else
            notes(end+1) = sprintf('new ray %d (%s) %d cols dx %.3f-%.3f', r, gaits{r}, size(Rr,2), ...
                min(Rr(1,:)), max(Rr(1,:))); %#ok<AGROW>
        end
    end
    save(fullfile(work, 'phase4_switch.mat'), 'rays', '-append');
    rows(end+1,:) = {'V4.1d continued rays on their branches', ok, worst, 0.1, ...
        sprintf('%s | %.0f s', strjoin(notes, ' ; '), toc(t0))};
    T = Finish(rows);
end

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

function text = RayLabel(name, known)
    if known
        text = name;
    else
        text = '(not in road map)';
    end
end

function out = ternary(condition, a, b)
    if condition, out = a; else, out = b; end
end

function T = Finish(rows)
    T = cell2table(rows, 'VariableNames', {'ID','Pass','Value','Limit','Note'});
    disp(T)
    fprintf('Phase 4: %d/%d checks passed.\n', nnz(T.Pass), height(T));
end

function d = PolylineDistance(p, Q)
    A = Q(:,1:end-1); V = diff(Q, 1, 2); VV = max(sum(V.^2, 1), realmin);
    W = p - A;
    s = min(max(sum(W.*V, 1)./VV, 0), 1);
    d = min(vecnorm(W - V.*s));
end
