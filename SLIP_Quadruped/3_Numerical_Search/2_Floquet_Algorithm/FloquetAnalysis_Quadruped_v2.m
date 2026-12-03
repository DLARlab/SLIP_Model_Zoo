function [floquet_results, flags, info] = FloquetAnalysis_Quadruped_v2(results, indices, fdmOPTS, runOptions)
%FLOQUETANALYSIS_QUADRUPED_V2 Floquet multipliers and their crossings along a branch.
%   [FLOQUET_RESULTS, FLAGS, INFO] = FloquetAnalysis_Quadruped_v2(RESULTS)
%   takes a 29xN branch (columns in continuation order). At every column it
%   computes the 8 physical Floquet multipliers of the full-stride apex map
%   (FiniteDifferenceMethod_Quadruped_v2), follows each multiplier from
%   column to column and reports where one crosses +1, -1 or the unit
%   circle (complex pair). Rejected columns are gaps: tracking restarts after
%   them and no crossing is reported across them.
%
%   FloquetAnalysis_Quadruped_v2(RESULTS, INDICES, FDMOPTS, RUNOPTIONS)
%     INDICES     columns to analyse, in this order (default 1:N)
%     FDMOPTS     options for FiniteDifferenceMethod_Quadruped_v2
%     RUNOPTIONS  fields (defaults):
%       Coordinate       1xN continuation coordinate (results(1,:) = dx; for
%                        a branch in place, where dx stays 0, the apex
%                        height results(2,:))
%       Detection        struct: PersistencePoints 1, CrossingTolerance 1e-6,
%                        ImaginaryTolerance 1e-6, MinimumExcursion 1e-6,
%                        TrivialCosine 0.95, TrivialTolerance 1e-3,
%                        JumpFactor 20
%       Spectra          precomputed spectra (skip the FDM): struct with
%                        lambda (m x n), optional V (12 x m x n), accepted (1 x n);
%                        m = 12 drops the 4 smallest |lambda| (structural zeros)
%       Callbacks        onStatus, onPoint, onFinish (each gets a state struct)
%       ControlCallback  returns 'run', 'pause' or 'stop'
%       TemporaryFile    '' (none); saves progress every SaveEvery points
%       SaveEvery        10
%       Resume           false; true reuses matching points in TemporaryFile
%       OutputFile       '' (none); saves results, floquet_results, flags, info
%       LogFile          '' -> next to OutputFile (<name>.log, as the GUI's
%                        <branch>_floquet.log), else floquet_debug_<time>.log
%                        in the current folder
%       Verbose          true
%
%   FLOQUET_RESULTS fields:
%       indices, coordinate        analysed columns and their coordinate
%       accepted, reasons          per column
%       multipliers                8 x n, tracked order (row = one mode)
%       eigenvectors               12 x 8 x n, tracked order, section coordinates
%       segment                    1 x n reliable-segment id (0 = rejected)
%       chart_change               1 x n, true where the stored apex jumps
%       trivial                    8 x n, mode = fixed-parameter family tangent
%       bifurcations               struct array: type ('+1','-1','complex'),
%                                  columns [a b], coordinate, mode, multiplier
%                                  [a b], direction (12x1 at the nearer side)
%       n_stance, rank_gap, seconds  per column diagnostics

    if nargin < 2 || isempty(indices), indices = 1:size(results,2); end
    if nargin < 3 || isempty(fdmOPTS), fdmOPTS = struct(); end
    if nargin < 4 || isempty(runOptions), runOptions = struct(); end
    if size(results,1) ~= 29
        error('FloquetAnalysis_Quadruped_v2:InvalidResults', 'results must be 29xN.');
    end
    runtime = AnalysisRuntimeSettings(runOptions, results);
    indices = indices(:).';
    n = numel(indices);
    log_path = runtime.LogFile;
    if isempty(log_path) && ~isempty(runtime.OutputFile)
        log_path = regexprep(char(string(runtime.OutputFile)), '\.mat$', '', 'ignorecase');
        log_path = [log_path '.log'];
    end
    if isempty(log_path), log_path = CreateFloquetLogPath(); end
    AppendFloquetLog(log_path, sprintf('Run start | columns=%d | spectra=%d', n, ~isempty(runtime.Spectra)));
    RunCallback(runtime.Callbacks.onStatus, State('start', 'Floquet analysis started.', 0, n, NaN, []));

    %% Point loop
    points = repmat(EmptyPoint(), 1, n);
    done = false(1, n);
    [points, done] = ResumePoints(runtime, results, indices, points, done);
    flags = "Completed.";
    t0 = tic;
    for k = 1:n
        if done(k), continue; end
        if ~isempty(runtime.ControlCallback) && WaitForControl(runtime.ControlCallback)
            flags = "Stopped by user.";
            AppendFloquetLog(log_path, sprintf('Stopped by user before point %d/%d.', k, n));
            break;
        end
        col = indices(k);
        points(k) = ComputePoint(results(:,col), fdmOPTS, runtime, k);
        done(k) = true;
        msg = sprintf('%4d/%d col %5d | %-8s | %s', k, n, col, ...
            ternary(points(k).accepted, 'accepted', 'rejected'), PointText(points(k)));
        AppendFloquetLog(log_path, msg);
        if runtime.Verbose, fprintf('%s\n', msg); end
        RunCallback(runtime.Callbacks.onPoint, State('point', msg, k, n, col, points(k)));
        if ~isempty(runtime.TemporaryFile) && (mod(k, runtime.SaveEvery) == 0 || k == n)
            SaveTemporary(runtime.TemporaryFile, results, indices, points, done);
        end
    end

    %% Tracking and detection
    floquet_results = AssembleResults(results, indices, points, done, runtime);
    info = struct('log_file', log_path, 'elapsed_s', toc(t0), 'fdm_options', fdmOPTS, ...
        'detection', runtime.Detection, 'n_rejected', nnz(done & ~floquet_results.accepted), ...
        'n_not_run', nnz(~done));
    AppendFloquetLog(log_path, sprintf('Run stop | %s | accepted=%d/%d | bifurcations=%d', ...
        char(flags), nnz(floquet_results.accepted), n, numel(floquet_results.bifurcations)));
    if ~isempty(runtime.OutputFile)
        S = struct('results', results, 'floquet_results', floquet_results, 'flags', flags, 'info', info);
        save(runtime.OutputFile, '-struct', 'S');
    end
    RunCallback(runtime.Callbacks.onFinish, State('finish', char(flags), n, n, NaN, floquet_results));
end

%% Configuration Helpers
function runtime = AnalysisRuntimeSettings(runOptions, results)
    coordinate = results(1,:);
    if max(abs(coordinate)) <= 1e-9, coordinate = results(2,:); end   % in place: apex height
    runtime = struct('Coordinate', coordinate, 'Detection', struct(), 'Spectra', [], ...
        'Callbacks', struct(), 'ControlCallback', [], 'TemporaryFile', '', 'SaveEvery', 10, ...
        'Resume', false, 'OutputFile', '', 'LogFile', '', 'Verbose', true);
    names = fieldnames(runOptions);
    for i = 1:numel(names)
        if ~isfield(runtime, names{i})
            error('FloquetAnalysis_Quadruped_v2:UnknownOption', 'Unknown run option ''%s''.', names{i});
        end
        runtime.(names{i}) = runOptions.(names{i});
    end
    det = struct('PersistencePoints', 1, 'CrossingTolerance', 1e-6, 'ImaginaryTolerance', 1e-6, ...
        'MinimumExcursion', 1e-6, 'TrivialCosine', 0.95, 'TrivialTolerance', 1e-3, 'JumpFactor', 20);
    names = fieldnames(runtime.Detection);
    for i = 1:numel(names)
        if ~isfield(det, names{i})
            error('FloquetAnalysis_Quadruped_v2:UnknownOption', 'Unknown detection option ''%s''.', names{i});
        end
        det.(names{i}) = runtime.Detection.(names{i});
    end
    runtime.Detection = det;
    cb = struct('onStatus', [], 'onPoint', [], 'onFinish', []);
    names = fieldnames(runtime.Callbacks);
    for i = 1:numel(names), cb.(names{i}) = runtime.Callbacks.(names{i}); end
    runtime.Callbacks = cb;
    runtime.Coordinate = runtime.Coordinate(:).';
end

%% Point Helpers
function p = EmptyPoint()
    p = struct('accepted', false, 'reason', '', 'lambda', complex(NaN(8,1)), ...
        'V', complex(NaN(12,8)), 'M', NaN(8), 'n_stance', NaN, 'rank_gap', NaN, ...
        'seconds', NaN, 'Z', NaN(29,1));
end

function p = ComputePoint(column, fdmOPTS, runtime, k)
    p = EmptyPoint(); p.Z = column;
    t = tic;
    if ~isempty(runtime.Spectra)
        S = runtime.Spectra;
        lam = S.lambda(:,k);
        p.accepted = all(isfinite(lam)) && (~isfield(S,'accepted') || S.accepted(k));
        if p.accepted
            [~, keep] = sort(abs(lam), 'descend'); keep = keep(1:8);   % drop structural zeros
            p.lambda = lam(keep);
            if isfield(S, 'V') && ~isempty(S.V), p.V = S.V(:, keep, k); end
        else
            p.reason = 'spectrum not available';
        end
    else
        try
            [M, lam, V, fi] = FiniteDifferenceMethod_Quadruped_v2(column(1:22), column(23:29), fdmOPTS);
            p.accepted = fi.accepted; p.n_stance = fi.n_stance; p.rank_gap = fi.rank_gap;
            if fi.accepted
                p.lambda = lam; p.V = V; p.M = M;
            else
                p.reason = strjoin(fi.reasons, ' | ');
            end
        catch ME
            p.reason = ['FDM error: ' ME.message];
        end
    end
    p.seconds = toc(t);
end

function txt = PointText(p)
    if p.accepted
        [~, i] = sort(abs(p.lambda), 'descend');
        txt = sprintf('max|lambda| %.4f | %.1f s', abs(p.lambda(i(1))), p.seconds);
    else
        txt = p.reason;
    end
end

%% Tracking and Detection Helpers
function F = AssembleResults(results, indices, points, done, runtime)
    n = numel(indices); det = runtime.Detection;
    accepted = [points.accepted] & done;
    q = results([1 2 4:13], indices);
    para = results(23:29, indices);
    s = runtime.Coordinate(indices);

    % chart changes: stored point jumps (canonical apex switch) or parameters change
    step = vecnorm(diff(q, 1, 2));
    chart = false(1, n);
    if n > 2
        chart(2:end) = step > det.JumpFactor*median(step(step > 0)) | ...
            any(abs(diff(para, 1, 2)) > 1e-12*max(1, abs(para(:,2:end))), 1);
    end
    segment = zeros(1, n); id = 0;
    for k = 1:n
        if ~accepted(k), continue; end
        if k == 1 || ~accepted(k-1), id = id + 1; end
        segment(k) = id;
    end

    [L, V] = TrackModes(points, accepted, segment, chart);
    trivial = TrivialModes(L, V, q, para, segment, chart, det);
    bif = DetectCrossings(L, V, s, segment, trivial, indices, det);

    F = struct('indices', indices, 'coordinate', s, 'accepted', accepted, ...
        'reasons', {{points.reason}}, 'multipliers', L, 'eigenvectors', V, ...
        'segment', segment, 'chart_change', chart, 'trivial', trivial, ...
        'bifurcations', bif, 'n_stance', [points.n_stance], ...
        'rank_gap', [points.rank_gap], 'seconds', [points.seconds]);
end

function [L, V] = TrackModes(points, accepted, segment, chart)
    n = numel(points); m = 8;
    L = complex(NaN(m, n)); V = complex(NaN(12, m, n));
    prev = 0;
    for k = 1:n
        if ~accepted(k), prev = 0; continue; end
        lam = points(k).lambda; W = points(k).V;
        if prev == 0 || segment(prev) ~= segment(k)
            [~, order] = sort(abs(lam), 'descend');
        else
            cost = abs(L(:,prev) - lam.') ./ (1 + abs(L(:,prev)));
            if ~chart(k) && all(isfinite(W(:))) && all(all(isfinite(V(:,:,prev))))
                A = V(:,:,prev); overlap = abs(A' * W) ./ max(vecnorm(A).' * vecnorm(W), realmin);
                cost = cost + 0.5*(1 - overlap);
            end
            pairs = matchpairs(cost, 1e6);
            order = zeros(m, 1); order(pairs(:,1)) = pairs(:,2);
        end
        L(:,k) = lam(order); V(:,:,k) = W(:, order);
        prev = k;
    end
end

function trivial = TrivialModes(L, V, q, para, segment, chart, det)
    % The tangent of a fixed-parameter family is an eigenvector with multiplier 1.
    % chart(j) marks a jump between columns j-1 and j.
    [m, n] = size(L); trivial = false(m, n);
    for k = 1:n
        if segment(k) == 0, continue; end
        lo = k; hi = k;
        if k > 1 && segment(k-1) == segment(k) && ~chart(k), lo = k - 1; end
        if k < n && segment(k+1) == segment(k) && ~chart(k+1), hi = k + 1; end
        if lo == hi, continue; end
        if any(any(abs(para(:, hi) - para(:, lo)) > 1e-12*max(1, abs(para(:, k))))), continue; end
        t = q(:, hi) - q(:, lo);
        if norm(t) == 0, continue; end
        for i = 1:m
            v = V(:, i, k);
            if any(~isfinite(v)), continue; end
            c = abs(v' * t) / (norm(v) * norm(t));
            trivial(i, k) = c >= det.TrivialCosine && abs(L(i,k) - 1) <= det.TrivialTolerance;
        end
    end
end

function bif = DetectCrossings(L, V, s, segment, trivial, indices, det)
    bif = struct('type', {}, 'columns', {}, 'coordinate', {}, 'mode', {}, ...
        'multiplier', {}, 'direction', {});
    [m, n] = size(L); P = det.PersistencePoints;
    for b = 2:n
        a = b - 1;
        if segment(a) == 0 || segment(a) ~= segment(b), continue; end
        for i = 1:m
            la = L(i,a); lb = L(i,b);
            realPair = abs(imag(la)) <= det.ImaginaryTolerance && abs(imag(lb)) <= det.ImaginaryTolerance;
            if realPair
                for target = [1 -1]
                    if target == 1 && (trivial(i,a) || trivial(i,b)), continue; end
                    g = @(k) real(L(i,k)) - target;
                    if Crosses(g, a, b, segment, P, det)
                        bif(end+1) = Record(sprintf('%+d', target), g, a, b, i, L, V, s, indices); %#ok<AGROW>
                    end
                end
            elseif imag(la) > det.ImaginaryTolerance && imag(lb) > det.ImaginaryTolerance
                g = @(k) abs(L(i,k)) - 1;
                if Crosses(g, a, b, segment, P, det)
                    bif(end+1) = Record('complex', g, a, b, i, L, V, s, indices); %#ok<AGROW>
                end
            end
        end
    end
end

function tf = Crosses(g, a, b, segment, P, det)
    ga = g(a); gb = g(b);
    tf = ga*gb < 0 && abs(ga) > det.CrossingTolerance && abs(gb) > det.CrossingTolerance;
    if ~tf, return; end
    n = numel(segment);
    for j = 1:P-1                                     % persistence on both sides
        aj = a - j; bj = b + j;
        if aj >= 1 && segment(aj) == segment(a) && sign(g(aj)) ~= sign(ga), tf = false; return; end
        if bj <= n && segment(bj) == segment(b) && sign(g(bj)) ~= sign(gb), tf = false; return; end
    end
    tf = max(abs(ga), abs(gb)) >= det.MinimumExcursion;
end

function r = Record(type, g, a, b, i, L, V, s, indices)
    ga = g(a); gb = g(b); w = ga/(ga - gb);
    near = a; if abs(gb) < abs(ga), near = b; end
    r = struct('type', type, 'columns', indices([a b]), 'coordinate', s(a) + w*(s(b) - s(a)), ...
        'mode', i, 'multiplier', [L(i,a) L(i,b)], 'direction', V(:, i, near));
end

%% Temporary File Helpers
function SaveTemporary(file, results, indices, points, done) %#ok<INUSL>
    partial = struct('indices', indices, 'points', points, 'done', done); %#ok<NASGU>
    save(file, 'partial');
end

function [points, done] = ResumePoints(runtime, results, indices, points, done)
    if ~runtime.Resume || isempty(runtime.TemporaryFile) || ~isfile(runtime.TemporaryFile), return; end
    S = load(runtime.TemporaryFile, 'partial'); old = S.partial;
    for k = 1:numel(indices)
        j = find(old.indices == indices(k), 1);
        if ~isempty(j) && old.done(j) && isequal(old.points(j).Z, results(:, indices(k)))
            points(k) = old.points(j); done(k) = true;
        end
    end
end

%% Control, Callback and Logging Helpers
function stop = WaitForControl(control)
    stop = false;
    while true
        c = lower(char(control()));
        if strcmp(c, 'stop'), stop = true; return; end
        if ~strcmp(c, 'pause'), return; end
        pause(0.2);
    end
end

function RunCallback(fcn, state)
    if ~isempty(fcn), fcn(state); end
end

function state = State(phase, message, k, n, column, payload)
    state = struct('phase', phase, 'message', message, 'index', k, 'count', n, ...
        'column', column, 'payload', payload);
end

function log_path = CreateFloquetLogPath()
    ms = floor(mod(now*24*60*60*1000, 1000));
    log_path = fullfile(pwd, sprintf('floquet_debug_%s_%03d.log', datestr(now, 30), ms));
end

function AppendFloquetLog(log_path, message)
    fid = fopen(log_path, 'a');
    if fid < 0, return; end
    fprintf(fid, '%s | %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'), message);
    fclose(fid);
end

function out = ternary(c, a, b)
    if c, out = a; else, out = b; end
end
