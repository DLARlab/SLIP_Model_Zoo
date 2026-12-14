function tdanalyze(files)
%TDANALYZE Per-column section quality: flight, apexes, all four touchdowns, liftoffs, suspension letter.
%   Writes td/<name>_columns.csv and prints one summary line per file.
S = '/private/tmp/claude-501/s/053586006042/scratchpad';
A = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits';
legs = {'BL','FL','BR','FR'};
for f = 1:numel(files)
    L = load(fullfile(A, files{f}), 'results'); R = L.results; N = size(R, 2);
    TDd = load(fullfile(S, 'td', strrep(strrep(files{f}, '/', '__'), '.mat', '_BLTD.mat')), 'diagnostics');
    nf = TDd.diagnostics.n_flight;
    vTD = NaN(4, N); vLO = NaN(4, N); nA = NaN(1, N); bestA = NaN(1, N); startA = NaN(1, N);
    susp = strings(1, N); suspAll = strings(1, N); suspTD = strings(1, N);
    for j = 1:N
        c = R(:, j); Para = c(23:29); l = Para(4); lb = Para(6);
        try
            [apex, st] = ApexStructure(c(1:22), Para);
        catch
            continue;
        end
        nA(j) = numel(apex);
        if ~isempty(apex)
            bestA(j) = max(-[apex.ddy]);
            s = find([apex.is_start], 1); if ~isempty(s), startA(j) = -apex(s).ddy; end
            letters = arrayfun(@(a) Letter(a.state), apex);
            suspAll(j) = strjoin(letters, '');
            if ~isempty(s), susp(j) = letters(s); end
        end
        P = st.P(1:8); P = P(:);
        for k = 1:4
            ai = 4 + 2*k; % alpha index in the 13-state: BL 6, FL 8, BR 10, FR 12
            off = [-lb, 1-lb, -lb, 1-lb];
            rTD = find(abs(st.T - P(2*k-1)) < 1e-12, 1, 'first');
            rLO = find(abs(st.T - P(2*k)) < 1e-12, 1, 'first');
            x = st.Y(rTD, 2:14).';
            vTD(k, j) = FootRate(x, ai, off(k), l);
            if k == 1, suspTD(j) = Letter(x); end
            x = st.Y(rLO, 2:14).';
            vLO(k, j) = LegRate(x, ai, off(k));       % leg-length rate at liftoff (transversality of LO)
        end
    end
    fl = nf > 0; nofl = nf == 0;
    best = max(abs(vTD), [], 1);
    T = table((1:N).', nf(:), nA(:), startA(:), bestA(:), vTD(1,:).', vTD(2,:).', vTD(3,:).', vTD(4,:).', best(:), ...
        vLO(1,:).', vLO(2,:).', vLO(3,:).', vLO(4,:).', susp(:), suspAll(:), suspTD(:), ...
        'VariableNames', {'col','flights','n_apex','stored_apex_minus_ddy','best_apex_minus_ddy', ...
        'vfoot_BL_TD','vfoot_FL_TD','vfoot_BR_TD','vfoot_FR_TD','best_TD_abs_vfoot', ...
        'legrate_BL_LO','legrate_FL_LO','legrate_BR_LO','legrate_FR_LO','suspension_stored','suspension_all_apexes','suspension_at_BL_TD'});
    writetable(T, fullfile(S, 'td', strrep(strrep(files{f}, '/', '__'), '.mat', '_columns.csv')));
    mixed = nnz(arrayfun(@(s) numel(unique(char(s))) > 1, suspAll));
    fprintf('%-52s N %4d | no-flight %4d | min stored |ddy| flight %.3g no-flight %.3g | min best |ddy| %.3g | min |v_BL TD| flight %.3g no-flight %.3g | min best TD %.3g (leg %s) | apex letters differ %d, stored vs BL TD letter differ %d\n', ...
        files{f}, N, nnz(nofl), MinOr(startA(fl)), MinOr(startA(nofl)), MinOr(bestA), MinOr(abs(vTD(1,fl))), MinOr(abs(vTD(1,nofl))), ...
        min(best), legs{BestLeg(vTD)}, mixed, nnz(susp ~= suspTD & susp ~= ""));
end
end

function v = FootRate(x, ai, off, l)
    % d/dt of foot height  y + off*sin(phi) - l*cos(phi + alpha)  (off = -lb hind, 1-lb fore)
    v = x(3) + off*cos(x(4))*x(5) + l*sin(x(4) + x(ai))*(x(5) + x(ai+1));
end

function v = LegRate(x, ai, off)
    yh = x(2) + off*sin(x(4)); dyh = x(3) + off*cos(x(4))*x(5);
    th = x(4) + x(ai); dth = x(5) + x(ai+1);
    v = (dyh*cos(th) + yh*sin(th)*dth)/cos(th)^2;
end

function s = Letter(x)
    sB = (sin(x(6)) + sin(x(10)))/2; sF = (sin(x(8)) + sin(x(12)))/2;
    if sF < sB - 0.05, s = "G"; elseif sF > sB + 0.05, s = "E"; else, s = "N"; end
end

function m = MinOr(v)
    v = v(isfinite(v)); if isempty(v), m = NaN; else, m = min(v); end
end

function k = BestLeg(vTD)
    m = min(abs(vTD), [], 2); [~, k] = max(m);
end
