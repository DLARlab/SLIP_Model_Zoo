function s1inv2(L, out)
% Inventory of the legacy symmetrical branches: variables, size, parameters,
% current label, symmetry defect, residual, speed range.
f = dir(fullfile(L, '**', '*.mat'));
fid = fopen(out, 'w');
fprintf(fid, 'file,vars,rows,cols,kl,ks,J,ll,osa,lb,krl,param_varies,labels,sym_defect_max,fore_hind_phase_min,fore_hind_phase_max,res_max,speed_min,speed_max,flights,maxStance\n');
for k = 1:numel(f)
    p = fullfile(f(k).folder, f(k).name); rel = erase(p, [L '/']);
    try
        S = load(p); v = fieldnames(S);
    catch ME
        fprintf('%s: load failed %s\n', rel, ME.message); continue;
    end
    R = [];
    for j = 1:numel(v)
        x = S.(v{j}); if isnumeric(x) && size(x,1) >= 22 && size(x,2) >= 1, R = x; break; end
    end
    if isempty(R), fprintf(fid, '%s,%s,,,,,,,,,,,,,,,,,,,\n', rel, strjoin(v, ' ')); continue; end
    n = size(R, 2); P = NaN(7,1); varies = '';
    if size(R,1) >= 29
        P = R(23:29, 1); d = max(R(23:29,:), [], 2) - min(R(23:29,:), [], 2);
        names = {'kl','ks','J','ll','osa','lb','krl'}; varies = strjoin(names(d > 1e-12), ' ');
    end
    labs = strings(1,n); defect = NaN(1,n); ph = NaN(1,n); res = NaN(1,n); spd = NaN(1,n); fl = NaN(1,n); ms = NaN(1,n);
    for c = 1:n
        X = R(:, c);
        [~, a, ~, ~, inf1] = Gait_Identification(X(1:min(29,end)));
        labs(c) = a; fl(c) = inf1.flights; ms(c) = inf1.maxStance;
        T = X(22); t = mod(X(14:21), T);
        dist = @(a1, b1) min(mod(a1-b1, T), T - mod(a1-b1, T))/T;
        defect(c) = max(abs([dist(t(1),t(5)) dist(t(2),t(6)) dist(t(3),t(7)) dist(t(4),t(8))] - 0.5));
        % hind-to-fore phase: midstance of FL minus midstance of BL, mod 1
        mid = @(td, lo) mod(td + mod(lo - td, T)/2, T);
        ph(c) = mod(mid(t(3),t(4)) - mid(t(1),t(2)) + T/2, T)/T - 0.5;
        if size(R,1) >= 29
            try
                [r0, tt, Y] = Quadrupedal_ZeroFun_v2(X(1:22).', X(23:29).', 'skipSolve');
                res(c) = norm(r0, inf); spd(c) = (Y(end,1)-Y(1,1))/(tt(end)-tt(1));
            catch
            end
        end
    end
    [u, ~, w] = unique(labs); cnt = accumarray(w(:), 1);
    lab = strjoin(compose('%s:%d', u(:), cnt(:)), ' ');
    fprintf(fid, '%s,%s,%d,%d,%g,%g,%g,%g,%g,%g,%g,%s,%s,%.3g,%.4f,%.4f,%.3g,%.4g,%.4g,%s,%s\n', rel, strjoin(v, ' '), size(R,1), n, P, varies, lab, max(defect), min(ph), max(ph), max(res), min(spd), max(spd), mat2str(unique(fl(isfinite(fl)))), mat2str(unique(ms(isfinite(ms)))));
end
fclose(fid);
end
