function e2proto(setName, targets, tag)
% e2proto: scratch prototype of one E2 evaluation.
%   Start at BG2's fore +1 crossing (edge BG2 -> FG2_H), carry it with
%   TrackCrossing_Quadruped_v2 (InPlace false) through the (J, ll) points in
%   TARGETS (2xK, visited in order), switch onto the sB+ sF- daughter and
%   follow it at fixed parameters until speed > 9 (FG3), a fore-split
%   return to zero (FG2 or other), a continuation stop, or a column limit.
T = '/private/tmp/claude-501/s/958974890817/scratchpad';
root = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits';
numOPTS = optimset('Algorithm', 'levenberg-marquardt', 'Display', 'off', ...
    'TolFun', 1e-12, 'TolX', 1e-12, 'MaxIter', 400, 'MaxFunEvals', 20000);
runOptions = struct('PreserveSeedOrder', true, 'DirectionCount', 1, ...
    'AdmissibilityPreset', 'search', 'RequireRetraction', false, ...
    'CoupletChangeGraceSteps', 60, 'ResetFigureOnStart', false, ...
    'ClearCommandWindow', false, 'IlluSols', false, 'DisplayCommandStatus', false, ...
    'DirectionPauseSeconds', 0, 'FailurePauseSeconds', 0, ...
    'RadiusReductionPauseSeconds', 0, 'SaveTempSol', false);
trackOpts = struct('InPlace', false, 'Radius', 0.02, 'Steps', 8, 'MaxSteps', 32, ...
    'CarrySteps', 2, 'numOPTS', numOPTS, 'runOptions', runOptions, 'Verbose', true);

t0 = tic;
state = StartState(root, setName);
fprintf('start %s: J %.4g ll %.4g, crossing energy %.6f, speed %.4f, mult %s (%.1f s)\n', setName, ...
    state.Para(3), state.Para(4), state.energy, Speed([state.Zc; state.Para]), mat2str(state.multiplier, 6), toc(t0));
out = struct([]);
for k = 1:size(targets, 2)
    ParaNew = state.Para; ParaNew(3:4) = targets(:, k);
    t1 = tic;
    [s2, tr] = TrackCrossing_Quadruped_v2(state, ParaNew, trackOpts);
    tTrack = toc(t1);
    fprintf('track to (%.4g, %.4g): %s %s | stretch %d | %.1f s\n', ParaNew(3), ParaNew(4), tr.status, tr.message, size(tr.stretch, 2), tTrack);
    if ~strcmp(tr.status, 'ok'), break; end
    state = s2;
    fprintf('  crossing energy %.6f, speed %.4f, dx %.4f, mult %s, cosine %.4f, cols %s\n', state.energy, ...
        Speed([state.Zc; state.Para]), state.Zc(4), mat2str(state.multiplier, 6), tr.candidates.cosine(1), mat2str(tr.chosen.columns));
    t2 = tic;
    [X1, X2, Para, sw] = BranchSwitching_Quadruped_v2(state.Zc, state.Para, tr.chosen, 0.05, numOPTS, ...
        struct('ParentBranch', tr.stretch, 'AdmissibilityPreset', 'search', 'RequireRetraction', false));
    tSwitch = toc(t2);
    sym = string({sw.rays.symmetry});
    fprintf('  switching: %s, %d rays [%s], kernel dim %g | %.1f s\n', sw.status, size(X1, 2), strjoin(sym, ' | '), sw.kernel.dimension, tSwitch);
    r = find(sym == "sB+ sF-", 1);
    if isempty(r), fprintf('  no sB+ sF- ray\n'); break; end
    t3 = tic;
    [R, res] = Follow(X1(:, r), X2(:, r), Para, 0.05, numOPTS, runOptions, 800);
    tFollow = toc(t3);
    fprintf('  follow: %s at column %d, speed %.4f, fore split %.3g, flag "%s" | %d columns, %.1f s (%.2f s/col)\n', ...
        res.outcome, res.column, res.speed, res.foreSplit, res.flag, size(R, 2), tFollow, tFollow/size(R, 2));
    fprintf('  speed min %.3f max %.3f, |fore split| max %.4f | total %.1f s\n', min(res.v), max(res.v), max(abs(res.fs)), tTrack + tSwitch + tFollow);
    out(k).target = ParaNew; out(k).state = state; out(k).res = res; out(k).R = R; %#ok<AGROW>
    out(k).times = [tTrack tSwitch tFollow]; out(k).sym = sym; out(k).ray = r; %#ok<AGROW>
    save(fullfile(T, 'e2', ['proto_' tag '.mat']), 'out');
end
fprintf('done %.1f s\n', toc(t0));
end

function state = StartState(root, setName)
setFolder = fullfile(root, setName);
edgeFile = fullfile(setFolder, 'bifurcation_tree_edges.csv');
io = detectImportOptions(edgeFile);
io = setvartype(io, {'parent', 'parent_columns', 'daughter'}, 'string');
edges = readtable(edgeFile, io);
match = edges.parent == "C2/C2_BG2_" + setName + ".mat" & startsWith(edges.daughter, "C2/C2_FG2_H");
assert(nnz(match) == 1, 'expected one BG2 -> FG2_H edge');
columns = str2double(split(edges.parent_columns(match), '-')).';
parentFile = fullfile(setFolder, edges.parent(match));
branch = load(parentFile, 'results');
pair = branch.results(:, columns);
[pf, pl, ext] = fileparts(char(parentFile));
files = BranchFloquetFiles(pf, [pl ext]);
saved = load(files.critical, 'critical');
m = arrayfun(@(e) strcmp(e.type, '+1') && isequal(e.columns(:).', columns), saved.critical);
assert(nnz(m) == 1, 'expected one critical entry');
entry = saved.critical(m);
record = entry.record;
direction = record.direction(:);
multiplier = real(record.multiplier(:).');
adm = ContactAdmissibility(pair);
orientation = sign(diff(multiplier) * diff(adm.energy));
c = ContactAdmissibility([entry.Zc(:); entry.Para(:)]);
state = struct('Para', entry.Para(:), 'pair', pair, 'Zc', entry.Zc(:), 'direction', direction / norm(direction), ...
    'multiplier', multiplier, 'orientation', orientation, 'energy', c.energy);
end

function [R, res] = Follow(X1, X2, Para, radius, numOPTS, runOptions, maxCols)
folder = tempname; mkdir(folder); cleanup = onCleanup(@() rmdir(folder, 's'));
runOptions.LogFolder = folder;
runOptions.TemporarySolutionFile = fullfile(folder, 'solution_tempo.mat');
runOptions.MaxIterationsPerDirection = 60;
R = [[X1; Para], [X2; Para]];
res = struct('outcome', '', 'column', NaN, 'speed', NaN, 'foreSplit', NaN, 'flag', "", 'v', [], 'fs', []);
while true
    [~, piece, flag] = evalc('NumericalContinuation1D_Quadruped_v2(R(1:22, end-1), R(1:22, end), Para, radius, numOPTS, runOptions)');
    R = [R(:, 1:end-2), piece];
    v = Speed(R); fs = ForeSplit(R);
    res.v = v; res.fs = fs; res.flag = string(flag);
    fast = find(v > 9, 1);
    before = fs(1:end-1); after = fs(2:end);
    crossing = before.*after < 0 & max(abs(before), abs(after)) > 1e-7 & abs(before) < 0.2;
    mag = abs(fs);
    returned = mag(1:end-1) > 1e-7 & mag(2:end) <= 1e-7 & cummax(mag(1:end-1)) > 1e-3;
    back = find(crossing | returned, 1);
    if ~isempty(back), back = back + 1; end
    first = min([fast, back]);
    if ~isempty(first)
        if ~isempty(fast) && first == fast
            res.outcome = 'FG3';
        elseif v(first) < 2
            res.outcome = 'FG2';
        else
            res.outcome = 'other';
        end
        res.column = first; res.speed = v(first); res.foreSplit = fs(first);
        return;
    end
    if string(flag) ~= "Maximum iteration count reached."
        res.outcome = 'stopped'; res.column = size(R, 2); res.speed = v(end); res.foreSplit = fs(end);
        return;
    end
    if size(R, 2) > maxCols
        res.outcome = 'limit'; res.column = size(R, 2); res.speed = v(end); res.foreSplit = fs(end);
        return;
    end
    fprintf('    %d columns, speed %.4f, fore split %.4f\n', size(R, 2), v(end), fs(end));
end
end

function v = Speed(R)
a = ContactAdmissibility(R); v = a.meanSpeed;
end

function fs = ForeSplit(R)
P = R(22, :); t = mod(R(14:21, :), P);
mid = @(l) t(2*l-1, :) + mod(t(2*l, :) - t(2*l-1, :), P)/2;
fs = (mid(4) - mid(2))./P; fs = fs - round(fs);
end
