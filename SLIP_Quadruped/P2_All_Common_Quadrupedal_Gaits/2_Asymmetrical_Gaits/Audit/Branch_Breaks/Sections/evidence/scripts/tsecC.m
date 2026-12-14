function tsecC(names)
%TSECC Re-test the shift (failed-polish columns stay on section) and the live-coordinate break check.
A = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits';
for f = 1:numel(names)
    name = names{f};
    L = load(fullfile(A, name), 'results'); R = L.results; N = size(R, 2);
    t = tic; [Rt, it] = PoincareSectionShift(R, 'touchdown/BL'); ts = toc(t);
    s = {it.status}; [u, ~, k] = unique(s); c = accumarray(k(:), 1);
    fprintf('\n===== %s (N = %d) shift %.0fs |', name, N, ts); for i = 1:numel(u), fprintf(' %s %d', u{i}, c(i)); end; fprintf('\n');
    pf = find(strcmp(s, 'polish-failed'));
    for j = pf, fprintf('   polish-failed col %d: E_BL %.3g, residual %.1e (candidate %.1e)\n', j, Rt(14, j), it(j).residual_after, it(j).residual_candidate); end
    [T, sm] = PoincareSectionCheck(Rt, 'touchdown/BL');
    fprintf('off_section %d | breaks state %s | body %s | live %s | reset crossings %s | NaN live steps %d of %d\n', sm.off_section, ...
        mat2str(find(T.break_state).'), mat2str(find(T.break_body).'), mat2str(find(T.break_live).'), ...
        mat2str(find(T.reset_crossing).'), nnz(isnan(T.step_live(1:end-1))), N - 1);
    med = median(T.step_live(1:end-1), 'omitnan');
    for j = find(T.break_live).', fprintf('   live break col %d: step %.3g = %.1f x median\n', j, T.step_live(j), T.step_live(j)/med); end
    [Ta, sa] = PoincareSectionCheck(R, 'apex/option2');
    fprintf('apex chart: breaks state %s | live %s | NaN live steps %d\n', mat2str(find(Ta.break_state).'), mat2str(find(Ta.break_live).'), nnz(isnan(Ta.step_live(1:end-1))));
end
end
