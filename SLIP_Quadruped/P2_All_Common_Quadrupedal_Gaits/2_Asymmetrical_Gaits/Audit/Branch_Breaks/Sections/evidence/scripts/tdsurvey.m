function tdsurvey(part, nparts)
%TDSURVEY Re-anchor every stored branch at BL touchdown and measure what changes.
%   Writes, per branch file, a shifted copy (state just before BL touchdown,
%   events from BL touchdown, E(1) = 0) and per-column diagnostics, then a
%   per-file summary line. Files are split into NPARTS interleaved parts.
S = '/private/tmp/claude-501/s/053586006042/scratchpad';
A = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits';
files = strtrim(splitlines(fileread(fullfile(S, 'files.txt'))));
files = files(~cellfun(@isempty, files));
files = files(part:nparts:end);
out = fullfile(S, 'td');
if ~exist(out, 'dir'), mkdir(out); end
fid = fopen(fullfile(S, sprintf('tdsummary_%d.csv', part)), 'w');
fprintf(fid, ['file,N,apex_breaks,td_breaks,td_breaks_body,max_td_residual,min_vfoot,' ...
    'min_td_gap,min_lo_gap,td_crossings,lo_crossings,cols_no_flight,cols_multi_apex,' ...
    'min_apex_ddy,apex_irregular,seconds\n']);
for f = 1:numel(files)
    t0 = tic;
    L = load(fullfile(A, files{f}), 'results');
    R = L.results; N = size(R, 2);
    Rtd = NaN(29, N);
    d = struct('vfoot', NaN(1,N), 'td_gap', NaN(1,N), 'lo_gap', NaN(1,N), ...
        'residual', NaN(1,N), 'n_flight', NaN(1,N), 'n_apex', NaN(1,N), ...
        'start_ddy', NaN(1,N), 'start_regular', false(1,N), 'theta', NaN(1,N));
    for j = 1:N
        c = R(:, j);
        try
            [apex, st] = ApexStructure(c(1:22), c(23:29));
        catch
            continue;
        end
        d.n_apex(j) = numel(apex);
        s = find([apex.is_start], 1);
        if ~isempty(s), d.start_ddy(j) = apex(s).ddy; d.start_regular(j) = apex(s).regular; end
        [z, vf, gTD, gLO, nf] = AtTouchdown(c, st);
        Rtd(:, j) = [z; c(23:29)];
        d.vfoot(j) = vf; d.td_gap(j) = gTD; d.lo_gap(j) = gLO; d.n_flight(j) = nf;
        d.theta(j) = st.P(1);
        r = Quadrupedal_ZeroFun_v2(z(1:13).', z(14:22).', c(23:29).', 'skipSolve');
        r = r(:); r(9) = 0;                                % dy = 0 is the apex section's row
        d.residual(j) = norm(r, inf);
    end
    % Continuity: same metric as BranchBreaks (rows [1:13 22]) on both charts
    bA = BranchBreaks(R); bT = BranchBreaks(Rtd);
    body = Rtd; body(6:13, :) = 0;                         % leg coordinates removed
    bB = BranchBreaks(body);
    [cTD, cLO] = Crossings(Rtd);
    name = strrep(files{f}, '/', '__');
    section = struct('type', 'BL_touchdown', 'state', 'limit just before BL touchdown (all resets at t = 0 applied by the integrator)', ...
        'events', 'E(1:8) from BL touchdown, E(1) = 0, E(9) = T');
    source_file = files{f};
    results = Rtd; diagnostics = d; %#ok<NASGU>
    save(fullfile(out, strrep(name, '.mat', '_BLTD.mat')), 'results', 'diagnostics', 'section', 'source_file');
    fprintf(fid, '%s,%d,%d,%d,%d,%.2e,%.4g,%.3g,%.3g,%d,%d,%d,%d,%.4g,%d,%.0f\n', files{f}, N, nnz(bA), nnz(bT), nnz(bB), ...
        max(d.residual), min(abs(d.vfoot)), min(d.td_gap), min(d.lo_gap), cTD, cLO, nnz(d.n_flight == 0), ...
        nnz(d.n_apex > 1), max(d.start_ddy), nnz(~d.start_regular), toc(t0));
    fprintf('%-58s N %5d | breaks apex %d -> BL TD %d (body %d) | res %.1e | |vfoot| >= %.3g | TD gap %.2g LO gap %.2g | crossings TD %d LO %d | no-flight %d | %.0fs\n', ...
        files{f}, N, nnz(bA), nnz(bT), nnz(bB), max(d.residual), min(abs(d.vfoot)), min(d.td_gap), min(d.lo_gap), cTD, cLO, nnz(d.n_flight == 0), toc(t0));
end
fclose(fid);
end

function [z, vfoot, gapTD, gapLO, nFlight] = AtTouchdown(c, st)
    Para = c(23:29); l = Para(4); lb = Para(6);
    P = st.P(1:8); P = P(:); Tp = c(22);
    td = P(1);
    rel = mod(P - td + Tp/2, Tp) - Tp/2;                % signed time from BL touchdown
    tie = abs(rel) <= 1e-8*Tp;                          % simultaneous with BL touchdown (as Gait_Identification)
    t0 = td + min(rel(tie));                            % earliest event of the cluster
    r = find(abs(st.T - t0) < 1e-12, 1, 'first');      % row before any reset of the cluster
    x = st.Y(r, 2:14).';
    ev = mod(P - td, Tp); ev(tie) = 0;                  % the cluster is applied at t = 0
    z = [x; ev; Tp];
    % foot height rate of BL just before touchdown (swing leg rate)
    vfoot = x(3) - lb*cos(x(4))*x(5) + l*sin(x(4) + x(6))*(x(5) + x(7));
    g = abs(mod(ev(2:8) + Tp/2, Tp) - Tp/2)/Tp;         % circular distance to t = 0
    gapTD = min(g([2 4 6]));                            % FL, BR, FR touchdowns (rate resets)
    gapLO = min(g([1 3 5 7]));                          % liftoffs
    % flight phases: gaps in the union of stance intervals
    tt = linspace(0, Tp, 4001); tt(end) = [];
    on = false(4, numel(tt));
    for L = 1:4
        a = ev(2*L-1); b = ev(2*L);
        if a < b, on(L,:) = tt > a & tt < b; else, on(L,:) = tt > a | tt < b; end
    end
    air = ~any(on, 1);
    if all(air), nFlight = 1; else
        nFlight = nnz(diff([air air(1)]) == 1);
    end
end

function [cTD, cLO] = Crossings(Rtd)
    ph = Rtd(14:21, :) ./ Rtd(22, :);
    w = abs(diff(ph, 1, 2)) > 0.5;                      % phase wrapped across BL touchdown
    cTD = nnz(any(w([3 5 7], :), 1));
    cLO = nnz(any(w([2 4 6 8], :), 1));
end
