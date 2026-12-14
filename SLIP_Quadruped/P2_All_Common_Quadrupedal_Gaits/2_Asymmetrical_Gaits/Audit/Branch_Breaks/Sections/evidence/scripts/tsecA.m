function tsecA(names)
%TSECA Test PoincareSectionShift/Check: BL touchdown shift, compare with scratch copy, round trip to apex.
A = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits';
S = '/private/tmp/claude-501/s/053586006042/scratchpad';
for f = 1:numel(names)
    name = names{f};
    L = load(fullfile(A, name), 'results'); R = L.results; N = size(R, 2);
    fprintf('\n===== %s (N = %d)\n', name, N);
    t = tic; [Rt, it] = PoincareSectionShift(R, 'touchdown/BL'); ts = toc(t);
    Status(it); rb = [it.residual_before]; ra = [it.residual_after]; pd = [it.polish_drift];
    fprintf('shift %.0fs | res before max %.1e | after max %.1e | after>1e-9: %d | drift max %.1e\n', ...
        ts, max(rb), max(ra), nnz(ra > 1e-9), max(pd));
    bad = find(ra > 1e-9 | ~strcmp({it.status}, 'shifted'));
    for j = bad(1:min(end, 8)), fprintf('   col %d %s res %.1e -> cand %.1e -> %.1e rate %.3g\n', j, it(j).status, ...
            it(j).residual_before, it(j).residual_candidate, it(j).residual_after, it(j).rate); end
    sc = load(fullfile(S, 'td', strrep(strrep(name, '/', '__'), '.mat', '_BLTD.mat')), 'results');
    d = abs(Rt(1:22, :) - sc.results(1:22, :));
    fprintf('vs scratch copy: max |diff| body %.1e, all rows %.1e, cols > 1e-6: %d\n', ...
        max(max(d([1:5 22], :))), max(d(:)), nnz(max(d, [], 1) > 1e-6));
    [Tt, st] = PoincareSectionCheck(Rt, 'touchdown/BL'); disp(st);
    fprintf('breaks state at %s | body at %s | reset crossings at %s\n', mat2str(find(Tt.break_state).'), ...
        mat2str(find(Tt.break_body).'), mat2str(find(Tt.reset_crossing).'));
    [Ta, sa] = PoincareSectionCheck(R, 'apex/option2'); disp(sa);
    fprintf('apex breaks at %s\n', mat2str(find(Ta.break_state).'));
    t = tic; [Rb, ib] = PoincareSectionShift(Rt, 'apex/option2'); tb = toc(t);
    [Ra, ia] = PoincareSectionShift(R, 'apex/option2');
    Status(ib); Status(ia);
    dX = max(abs(Rb([1:13 22], :) - Ra([1:13 22], :)), [], 1);
    Tp = Ra(22, :); dE = abs(mod(Rb(14:21, :) - Ra(14:21, :) + Tp/2, Tp) - Tp/2); dE = max(dE, [], 1);
    fprintf('round trip %.0fs | max |state diff| %.1e | max |event diff| %.1e | cols > 1e-6: %d\n', tb, max(dX), max(dE), nnz(max(dX, dE) > 1e-6));
    w = find(max(dX, dE) > 1e-6);
    for j = w(1:min(end, 8)), fprintf('   col %d: %s / %s diff %.1e apex t %.4g vs %.4g\n', j, ib(j).status, ia(j).status, max(dX(j), dE(j)), ib(j).theta, ia(j).theta); end
    save(fullfile(S, 'sec', strrep(strrep(name, '/', '__'), '.mat', '_test.mat')), 'Rt', 'it', 'Tt', 'Rb', 'ib', 'Ra', 'ia');
end
end
function Status(info)
s = {info.status}; [u, ~, k] = unique(s); c = accumarray(k(:), 1);
fprintf('status:'); for i = 1:numel(u), fprintf(' %s %d', u{i}, c(i)); end; fprintf('\n');
end
