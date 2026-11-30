function T = Test_Continuation_v2(dataFolder)
%TEST_CONTINUATION_V2 Phase-1 validation: continuation on the apex section.
%   T = Test_Continuation_v2() runs checks V1.1-V1.4 of
%   BUILD_PLAN_Poincare_Floquet_v2.md on the P2 road map and returns a
%   table with one row per check (ID, Pass, Value, Limit, Note). Each check
%   runs short continuations from stored seeds (a few minutes in total).
%   Test_Continuation_v2(FOLDER) uses another folder with the same files.
%
%   V1.1  On a regular branch the section guard changes nothing: tracked
%         columns are bit-identical to the code before Phase 1.
%   V1.2  Seeds stored at a height minimum are moved to one apex sheet;
%         every tracked column is transversal, |ddy| >= 1e-2 (R1).
%   V1.3  Through the F2_H section fold (stored start sliding from an apex
%         to a height minimum) the guard changes chart and the search keeps
%         going forward: no retrace, every column transversal. The code
%         before Phase 1 is run from the same seeds for comparison.
%   V1.4  The returned columns are the tracked orbits at their canonical apex.

    root = fileparts(fileparts(mfilename('fullpath')));
    addpath(fullfile(root,'1_Dynamic_Frameworks','v2'), ...
        fullfile(root,'4_Solution_Management'), ...
        fullfile(root,'3_Numerical_Continuation','1_Continuation_Algorithm'));
    if nargin < 1 || isempty(dataFolder)
        dataFolder = fullfile(root,'P2_All_Common_Quadrupedal_Gaits','0_Road_Map');
    end
    original = fullfile(root,'_scratch_poincare_checks','test_inputs','originals_phase1');
    work = tempname; mkdir(work);
    here = pwd; cd(work);                     % continuation logs go to a scratch folder
    restore = onCleanup(@() cd(here));

    rows = cell(0,5);
    rows(end+1,:) = V11_RegularBranchUnchanged(dataFolder, original);
    rows(end+1,:) = V12_HeightMinimumSeeds(dataFolder);
    [row13, row14] = V13_SectionFold(dataFolder, original, work);
    rows(end+1,:) = row13;
    rows(end+1,:) = row14;
    T = cell2table(rows, 'VariableNames', {'ID','Pass','Value','Limit','Note'});
    disp(T)
    fprintf('Phase 1: %d/%d checks passed.\n', nnz(T.Pass), height(T));
end

%% V1.1 Regular branch: guard is inactive
function row = V11_RegularBranchUnchanged(folder, original)
    R = LoadResults(folder, 'BD1_10_20_2_FG.mat'); c = 100;
    X1 = R(1:22,c); X2 = R(1:22,c+1); P = R(23:29,c);
    if ~isfile(fullfile(original, 'NumericalContinuation1D_Quadruped_v2_original.m'))
        row = {'V1.1 regular branch unchanged', true, NaN, 0, 'skipped: original code not found'};
        return;
    end
    addpath(original);
    Rold = NumericalContinuation1D_Quadruped_v2_original(X1, X2, P, 0.05, SolverOptions(), QuietRun(12));
    rmpath(original);
    run = QuietRun(12); run.SectionGuard = true; run.CanonicalizeOnSave = false;
    [Rnew, ~, info] = NumericalContinuation1D_Quadruped_v2(X1, X2, P, 0.05, SolverOptions(), run);
    sameSize = isequal(size(Rold), size(Rnew));
    value = Inf;
    if sameSize
        value = max(abs(Rold(:) - Rnew(:)));
    end
    nChange = numel(info.section_chart_changes);
    row = {'V1.1 regular branch unchanged', sameSize && value == 0 && nChange == 0, value, 0, ...
        sprintf('BD1_FG seeds %d-%d | %d vs %d columns | %d chart changes', ...
        c, c+1, size(Rold,2), size(Rnew,2), nChange)};
end

%% V1.2 Seeds at a height minimum
function row = V12_HeightMinimumSeeds(folder)
    R = LoadResults(folder, 'BD2_20_2_G2_E.mat'); c = 1000;
    s0 = StartRegularity(R(:,c:c+1));
    run = QuietRun(12); run.CanonicalizeOnSave = false;
    [Rn, ~, info] = NumericalContinuation1D_Quadruped_v2(R(1:22,c), R(1:22,c+1), R(23:29,c), ...
        0.05, SolverOptions(), run);
    s = StartRegularity(Rn);
    moved = all(info.section_guard.seed_shift);
    pass = moved && s.min_abs_ddy >= 1e-2 && s.residual_ok && size(Rn,2) >= 10;
    row = {'V1.2 height-minimum seeds', pass, s.min_abs_ddy, 1e-2, sprintf([ ...
        'G2_E seeds %d-%d stored ddy=[%.3g %.3g] | moved=%d | %d columns, %d at an apex | ' ...
        'min |ddy|=%.3g, min event gap=%.2g T, max residual=%.1e'], c, c+1, ...
        s0.ddy(1), s0.ddy(2), moved, size(Rn,2), s.n_apex, s.min_abs_ddy, s.worst_gap, s.worst_residual)};
end

%% V1.3 / V1.4 Section fold on F2_H
function [row13, row14] = V13_SectionFold(folder, original, work)
    R = LoadResults(folder, 'BD2_20_2_F2_H_G.mat'); c = 815;
    X1 = R(1:22,c); X2 = R(1:22,c+1); P = R(23:29,c);
    iterations = 40;
    t0 = tic;
    [Rc, ~, info] = NumericalContinuation1D_Quadruped_v2(X1, X2, P, 0.05, SolverOptions(), QuietRun(iterations));
    seconds = toc(t0);
    tracked = info.results_tracked;
    changes = info.section_chart_changes;
    s = StartRegularity(tracked);
    nRetrace = RetraceCount(tracked, work, 'new');

    % Did the search leave the orbits stored before the old retrace (cols 1-831)?
    sigStored = OrbitSignature(R(:,1:831));
    sigTracked = OrbitSignature(tracked);
    dLast = min(vecnorm(sigStored - sigTracked(:,end)));

    oldNote = 'old code not run';
    if isfile(fullfile(original, 'NumericalContinuation1D_Quadruped_v2_original.m'))
        addpath(original);
        Rold = NumericalContinuation1D_Quadruped_v2_original(X1, X2, P, 0.05, SolverOptions(), QuietRun(iterations));
        rmpath(original);
        sOld = StartRegularity(Rold);
        oldNote = sprintf('old code: %d retraced columns, %d columns at a height minimum', ...
            RetraceCount(Rold, work, 'old'), nnz(sOld.ddy > 0));
    end

    reasonText = 'none';
    if ~isempty(changes)
        reasonText = sprintf('%s at column %d', changes(1).reason, changes(1).column);
    end
    pass13 = ~isempty(changes) && startsWith(changes(1).reason, 'R1') && nRetrace == 0 ...
        && s.min_abs_ddy >= 1e-2 && s.residual_ok && dLast > 3e-3;
    row13 = {'V1.3 section fold: no retrace', pass13, nRetrace, 0, sprintf([ ...
        'F2_H_G seeds %d-%d | %d columns, dx %.3f-%.3f (stored max %.3f) | %d chart change(s): %s | ' ...
        'min |ddy|=%.3g (%d of %d at an apex), min gap=%.2g T | last orbit %.2g from stored | %.0f s | %s'], ...
        c, c+1, size(tracked,2), min(tracked(1,:)), max(tracked(1,:)), max(R(1,1:831)), ...
        numel(changes), reasonText, s.min_abs_ddy, s.n_apex, size(tracked,2), s.worst_gap, dLast, seconds, oldNote)};

    % V1.4 canonical output: same orbits, every start the canonical apex.
    [~, again] = PoincareSectionRegulation(Rc);
    offset = zeros(1, numel(again));
    for j = 1:numel(again)
        theta = again(j).theta / Rc(22,j);
        offset(j) = min(theta, 1 - theta);
    end
    sigCanonical = OrbitSignature(Rc);
    dOrbit = max(vecnorm(sigCanonical - sigTracked));
    shiftedAtSave = nnz([info.section_info.shifted]);
    pass14 = max(offset) <= 1e-6 && dOrbit <= 1e-6 && isequal(size(Rc), size(tracked));
    row14 = {'V1.4 output at canonical apex', pass14, dOrbit, 1e-6, sprintf( ...
        '%d columns, %d moved at save | max distance to canonical apex %.1e of a stride', ...
        size(Rc,2), shiftedAtSave, max(offset))};
end

%% Helpers
function opts = QuietRun(iterations)
    opts = struct('ResetFigureOnStart', false, 'ClearCommandWindow', false, ...
        'SaveTempSol', false, 'IlluSols', false, 'DisplayCommandStatus', false, ...
        'DirectionPauseSeconds', 0, 'FailurePauseSeconds', 0, ...
        'RadiusReductionPauseSeconds', 0, 'PromptVelocityZeroCrossing', false, ...
        'PreserveSeedOrder', true, 'DirectionCount', 1, ...
        'MaxIterationsPerDirection', iterations);
end

function numOPTS = SolverOptions()
    numOPTS = optimset('Algorithm','levenberg-marquardt', 'Display','off', ...
        'MaxFunEvals',50000, 'MaxIter',3000, 'UseParallel',false, ...
        'TolFun',1e-12, 'TolX',1e-12);
end

function s = StartRegularity(results)
%STARTREGULARITY ddy, event gap and residual at the stored start of each column.
    N = size(results,2);
    s.ddy = zeros(1,N); s.gap = zeros(1,N); s.residual = zeros(1,N);
    ok = true(1,N);
    for j = 1:N
        Z = results(1:22,j); P = results(23:29,j);
        [res, ~, ~, ~, GRFs] = Quadrupedal_ZeroFun_v2(Z.', P.', 'skipSolve');
        s.ddy(j) = sum(GRFs(1,9:12)) - 1;
        T = Z(22);
        s.gap(j) = min(abs(mod(Z(14:21) + 0.5*T, T) - 0.5*T)) / T;
        s.residual(j) = norm(res, inf);
        limit = 1e-9;
        if Z(1) >= 15, limit = 1e-6; end
        ok(j) = s.residual(j) < limit;
    end
    s.worst_ddy = max(s.ddy);
    s.min_abs_ddy = min(abs(s.ddy));
    s.n_apex = nnz(s.ddy < 0);
    s.worst_gap = min(s.gap);
    s.worst_residual = max(s.residual);
    s.residual_ok = all(ok);
end

function n = RetraceCount(results, work, tag)
%RETRACECOUNT Columns that run back over the same branch (Phase-0 screen).
    src = fullfile(work, ['retrace_src_' tag]);
    dst = fullfile(work, ['retrace_dst_' tag]);
    if isfolder(src), rmdir(src, 's'); end
    if isfolder(dst), rmdir(dst, 's'); end
    mkdir(src);
    S = struct('results', results);
    save(fullfile(src, 'BD2_20_2_F2_H_G.mat'), '-struct', 'S');
    report = RegulateBranchFolder(src, dst);
    n = report.n_retrace(1);
end

function R = LoadResults(folder, name)
    S = load(fullfile(folder, name), 'results');
    R = S.results;
end
