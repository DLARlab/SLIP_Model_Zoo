function report = RegulateBranchFolder(srcFolder, dstFolder, regOPTS)
%REGULATEBRANCHFOLDER Write every branch of a folder at its canonical apex, each orbit once.
%   REPORT = RegulateBranchFolder(SRC, DST) reads every .mat file in SRC that
%   holds a numeric 29xN `results`, removes columns whose orbit already
%   appears (on a branch kept earlier, or earlier in the same file when the
%   continuation turned back and retraced itself), writes the remaining
%   columns at their canonical apex (PoincareSectionRegulation) and saves
%   them in DST. Orbits that differ only by relabelling left and right legs
%   are distinct solutions and are kept.
%   Files are visited in priority order C0_* > C1_* (or earlier BD1*) > C2_* (or
%   the earlier road map's gathered-apex views *_G) > others, and within a
%   group a branch named by the convention (BranchNameParts) with more
%   columns first, so the most complete coverage of a family is kept and
%   only the extra coverage of later files survives (files with earlier
%   names keep their alphabetical order, so 0_Road_Map is regulated as
%   before). A column repeats its own file when it lies on the file's
%   earlier path while moving the opposite way, or lies on a part of the
%   path more than RetraceGap behind it. A file split by the removal is
%   saved as one file per run so plots never bridge a gap; removals shorter
%   than five median steps do not split a file. The runs of a file named by
%   the convention get a speed tag after the abbreviation, in order of
%   their mean speed: _L, _H for two runs, _L, _M, _H for three, _L, _M1,
%   _M2, ..., _H for more (HG2_10_20_2 -> HG2_L_10_20_2, HG2_H_10_20_2); a
%   file that has a tag already numbers it (HG2_H -> HG2_H1, HG2_H2). Files
%   with earlier names get <name>_seg01.mat, ... SRC is never modified.
%
%   RegulateBranchFolder(SRC, DST, REGOPTS) passes options to
%   PoincareSectionRegulation. One extra field is read here:
%       DuplicateTolerance  3e-3  (distance in OrbitSignature space; same-orbit
%                                  columns of the P2 road map lie within 5e-4,
%                                  different orbits >= 9e-3)
%       RetraceGap          0.06  (path length in OrbitSignature space)
%       ForwardOnly         true  for a hind/fore symmetric body (lb = 0.5,
%                                 krl = 1, osa = 0) a column moving backwards
%                                 (mean speed < -1e-6) is replaced by its
%                                 forward mirror (MirrorOrbit) before the
%                                 duplicate screening, so a branch through
%                                 zero speed keeps one half and a backward
%                                 orbit is stored once, as forward motion
%
%   Each output file holds results, section_info, source_file and
%   source_columns. REPORT is a table, also written to
%   DST/regulation_report.csv; progress goes to DST/regulation_progress.txt.

    if nargin < 3 || isempty(regOPTS), regOPTS = struct(); end
    dupTol = 3e-3; retraceGap = 0.06;
    if isfield(regOPTS, 'DuplicateTolerance')
        dupTol = regOPTS.DuplicateTolerance;
        regOPTS = rmfield(regOPTS, 'DuplicateTolerance');
    end
    if isfield(regOPTS, 'RetraceGap')
        retraceGap = regOPTS.RetraceGap;
        regOPTS = rmfield(regOPTS, 'RetraceGap');
    end
    forwardOnly = true;
    if isfield(regOPTS, 'ForwardOnly')
        forwardOnly = logical(regOPTS.ForwardOnly);
        regOPTS = rmfield(regOPTS, 'ForwardOnly');
    end
    if strcmp(CanonicalPath(srcFolder), CanonicalPath(dstFolder))
        error('RegulateBranchFolder:SameFolder', 'DST must differ from SRC.');
    end
    if ~isfolder(dstFolder), mkdir(dstFolder); end
    progress = fullfile(dstFolder, 'regulation_progress.txt');
    WriteLine(progress, sprintf('start %s | src %s', datestr(now), srcFolder), 'w');

    files = PriorityOrder(dir(fullfile(srcFolder, '*.mat')));
    kept = struct('Para', {}, 'sig', {});              % registry of kept branches
    rows = cell(0, 12);
    t0 = tic;
    for f = 1:numel(files)
        name = files(f).name;
        S = load(fullfile(srcFolder, name));
        if ~isfield(S, 'results') || ~isnumeric(S.results) || size(S.results,1) ~= 29
            continue;
        end
        R = S.results; N = size(R,2);

        %% Backward columns as their forward mirror (D4)
        nMirrored = 0;
        symmetric = abs(R(28,:) - 0.5) < 1e-12 & abs(R(29,:) - 1) < 1e-12 & abs(R(27,:)) < 1e-12;
        if forwardOnly && any(symmetric)
            adm = ContactAdmissibility(R(:, symmetric));
            backward = false(1, N);
            backward(symmetric) = adm.meanSpeed < -1e-6;
            R(:, backward) = MirrorOrbit(R(:, backward));
            nMirrored = nnz(backward);
        end

        %% Duplicate screening (phase-invariant)
        sig = OrbitSignature(R);
        duplicate = false(1, N);
        for b = 1:numel(kept)
            same = all(abs(R(23:29,:) - kept(b).Para) <= 1e-12*max(1, abs(kept(b).Para)), 1);
            if ~any(same), continue; end
            d = PolylineDistance(sig(:, same), kept(b).sig);
            idx = find(same); duplicate(idx(d <= dupTol)) = true;
        end
        repeat = SelfRepeats(sig, dupTol, retraceGap);
        keepCols = find(~duplicate & ~repeat & all(isfinite(sig), 1));
        steps = vecnorm(diff(sig, 1, 2)); joinTol = 5*median(steps(isfinite(steps) & steps > 0));

        %% Canonical apex
        nShift = 0; nFail = 0; nIrr = 0; worstRes = NaN; runs = 0;
        if ~isempty(keepCols)
            [Rc, info] = PoincareSectionRegulation(R(:, keepCols), regOPTS);
            nShift = nnz(strcmp({info.status}, 'shifted'));
            nFail = nnz(~ismember({info.status}, {'canonical','shifted'}));
            nIrr = nnz(~[info.regular]);
            worstRes = max([info.residual_after]);

            %% Save contiguous runs
            jump = vecnorm(diff(sig(:, keepCols), 1, 2));
            breaks = [0, find(diff(keepCols) > 1 & ~(jump <= joinTol)), numel(keepCols)];
            runs = numel(breaks) - 1;
            runNames = RunNames(name, Rc, breaks);
            for r = 1:runs
                idx = breaks(r)+1:breaks(r+1);
                out = struct();
                out.results = Rc(:, idx);
                out.section_info = info(idx);
                out.source_file = fullfile(srcFolder, name);
                out.source_columns = keepCols(idx);
                save(fullfile(dstFolder, runNames{r}), '-struct', 'out');
                kept(end+1) = struct('Para', R(23:29, keepCols(idx(1))), ...
                    'sig', sig(:, keepCols(idx))); %#ok<AGROW>
            end
        end
        rows(end+1,:) = {name, N, nMirrored, nnz(duplicate), nnz(repeat & ~duplicate), numel(keepCols), nShift, nFail, ...
            nIrr, runs, worstRes, toc(t0)}; %#ok<AGROW>
        WriteLine(progress, sprintf('%2d/%d %-26s in=%5d dup=%5d retrace=%5d kept=%5d shifted=%5d failed=%3d irregular=%3d runs=%d maxres=%.1e  %.0fs', ...
            f, numel(files), name, N, nnz(duplicate), nnz(repeat & ~duplicate), numel(keepCols), nShift, nFail, nIrr, runs, worstRes, toc(t0)), 'a');
    end
    report = cell2table(rows, 'VariableNames', {'file','n_in','n_mirrored','n_duplicate','n_retrace','n_kept', ...
        'n_shifted','n_failed','n_irregular','n_runs','max_residual','elapsed_s'});
    writetable(report, fullfile(dstFolder, 'regulation_report.csv'));
    WriteLine(progress, sprintf('done %s', datestr(now)), 'a');
end

%% Duplicate Helpers
function repeat = SelfRepeats(sig, tol, gap)
    % Column j repeats its file if it lies within tol of an earlier segment
    % of the file's own path that runs the opposite way (the continuation
    % turned back) or that is more than gap behind along the path.
    n = size(sig, 2); repeat = false(1, n);
    if n < 3, return; end
    A = sig(:, 1:end-1); V = diff(sig, 1, 2);
    VV = max(sum(V.^2, 1), realmin);
    arc = [0, cumsum(vecnorm(V))];
    for j = 3:n
        t = sig(:, j) - sig(:, j-1);
        if ~all(isfinite(t)) || ~any(t), continue; end
        m = j - 2;                                    % segments ending at or before column j-1
        W = sig(:, j) - A(:, 1:m);
        s = min(max(sum(W.*V(:, 1:m), 1)./VV(1:m), 0), 1);
        d = vecnorm(W - V(:, 1:m).*s);
        near = find(d <= tol);
        if isempty(near), continue; end
        repeat(j) = any((t.' * V(:, near)) < 0 | (arc(j) - arc(near + 1)) > gap);
    end
end

%% Helpers
function files = PriorityOrder(files)
    names = {files.name};
    rank = 3*ones(1, numel(names));
    rank(startsWith(names, 'C2_') | endsWith(names, '_G.mat')) = 2;
    rank(startsWith(names, 'BD1') | startsWith(names, 'C1_')) = 1;
    rank(startsWith(names, 'C0_')) = 0;            % gaits in place: the roots
    columns = zeros(1, numel(names));              % longer convention branches first
    for i = 1:numel(names)
        parts = BranchNameParts(names{i});
        if parts.valid
            columns(i) = ResultColumns(fullfile(files(i).folder, names{i}));
        end
    end
    [~, order] = sortrows([rank(:), -columns(:), (1:numel(names)).']);
    files = files(order);
end

function n = ResultColumns(file)
    n = 0;
    try
        variables = whos('-file', file);
        v = variables(strcmp({variables.name}, 'results'));
        if ~isempty(v) && numel(v.size) == 2
            n = v.size(2);
        end
    catch
    end
end

function names = RunNames(name, Rc, breaks)
    % one file name per run: the name itself for one run; a speed tag
    % after the abbreviation for a name of the convention; _seg01, ...
    % for earlier names
    runs = numel(breaks) - 1;
    [~, base] = fileparts(name);
    if runs == 1
        names = {[base '.mat']};
        return;
    end
    parts = BranchNameParts(name);
    if ~parts.valid
        names = arrayfun(@(r) sprintf('%s_seg%02d.mat', base, r), 1:runs, 'UniformOutput', false);
        return;
    end
    speed = arrayfun(@(r) mean(Rc(1, breaks(r)+1:breaks(r+1))), 1:runs);
    [~, order] = sort(speed);
    if ~isempty(parts.tag)
        tags = arrayfun(@(k) sprintf('%s%d', parts.tag, k), 1:runs, 'UniformOutput', false);
    elseif runs == 2
        tags = {'L', 'H'};
    else
        tags = [{'L'}, arrayfun(@(k) sprintf('M%d', k), 1:runs-2, 'UniformOutput', false), {'H'}];
        if runs == 3, tags{2} = 'M'; end
    end
    head = [parts.prefix parts.family];          % [C<k>_]<abbr>[_<tag>]
    tail = base(numel(head)+1:end);              % _<kl>_<ks>_<J>[_...]
    names = cell(1, runs);
    for k = 1:runs
        names{order(k)} = sprintf('%s%s_%s%s.mat', parts.prefix, parts.abbr, tags{k}, tail);
    end
end

function d = PolylineDistance(P, B)
    if size(B,2) == 1
        d = vecnorm(P - B); return;
    end
    A = B(:,1:end-1); V = diff(B, 1, 2); VV = max(sum(V.^2, 1), realmin);
    d = inf(1, size(P,2));
    for i = 1:size(P,2)
        W = P(:,i) - A;
        s = min(max(sum(W.*V, 1)./VV, 0), 1);
        d(i) = min(vecnorm(W - V.*s));
    end
end

function p = CanonicalPath(p)
    p = char(java.io.File(char(p)).getCanonicalPath());
end

function WriteLine(file, txt, mode)
    fid = fopen(file, mode); fprintf(fid, '%s\n', txt); fclose(fid);
end
