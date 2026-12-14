function tdbreaks()
S = '/private/tmp/claude-501/s/053586006042/scratchpad';
A = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits';
T = readtable(fullfile(S, 'tdsummary.csv'), 'Delimiter', ',', 'TextType', 'string', 'ReadVariableNames', false);
names = {'dx','y','dy','phi','dphi','aBL','daBL','aFL','daFL','aBR','daBR','aFR','daFR'};
fid = fopen(fullfile(S, 'td_breaks.csv'), 'w');
fprintf(fid, 'file,column,largest_state,change,crossing_event,phase_before,phase_after\n');
for i = 1:height(T)
    f = T.Var1(i);
    L = load(fullfile(S, 'td', strrep(strrep(f, '/', '__'), '.mat', '_BLTD.mat')));
    R = L.results;
    [b, info] = BranchBreaks(R);
    if any(b)
        for k = info.columns
            dv = R(1:13, k+1) - R(1:13, k); [~, w] = max(abs(dv));
            ph = R(14:21, k:k+1) ./ R(22, k:k+1);
            cr = find(abs(diff(ph, 1, 2)) > 0.5);
            ev = {'BL_TD','BL_LO','FL_TD','FL_LO','BR_TD','BR_LO','FR_TD','FR_LO'};
            cs = strjoin(ev(cr), '+'); if isempty(cs), cs = 'none'; end
            fprintf('%-50s col %5d: largest change %s %.3g (step %.3g, median %.3g) | crossing %s\n', f, k, names{w}, dv(w), info.steps(k), info.medianStep, cs);
            fprintf(fid, '%s,%d,%s,%.4g,%s,%s,%s\n', f, k, names{w}, dv(w), cs, mat2str(round(ph(cr,1).',4)), mat2str(round(ph(cr,2).',4)));
        end
    end
    % residual outliers: compare with the stored-apex residual
    d = L.diagnostics;
    if max(d.residual) > 1e-7
        O = load(fullfile(A, f), 'results'); [~, j] = max(d.residual);
        r0 = Quadrupedal_ZeroFun_v2(O.results(1:13,j).', O.results(14:22,j).', O.results(23:29,j).', 'skipSolve');
        fprintf('%-50s residual at BL TD %.2e (col %d); stored apex residual %.2e; columns above 1e-7: %d\n', f, max(d.residual), j, norm(r0, inf), nnz(d.residual > 1e-7));
    end
end
fclose(fid);
end
