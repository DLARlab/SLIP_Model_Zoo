function p5a_pip3m()
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits';
cases = {'10_20_1_ll0p8', 84:95; '10_20_0p85_ll0p65', 64:75; '10_20_0p85_ll0p7', 68:79};
for c = 1:size(cases, 1)
    set = cases{c, 1};
    B = load(fullfile(root, set, 'S0', ['PCIP_' set '.mat']));
    F = load(fullfile(root, set, 'S0', '_Floquet', ['PCIP_' set '_floquet.mat']));
    fr = F.floquet_results;
    fprintf('\n%s PCIP\n', set);
    for col = cases{c, 2}
        k = find(fr.indices == col, 1);
        line = sprintf('  %3d  y %.5f  T %.5f', col, B.results(2, col), B.results(22, col));
        if ~isempty(k) && fr.accepted(k)
            m = fr.multipliers(:, k); m = m(~fr.trivial(:, k));
            [~, o] = sort(abs(m - 1)); m = m(o(1:min(4, end)));
            line = [line sprintf('  %s', strjoin(compose('%.5f%+.4fi', real(m), imag(m)), '  '))]; %#ok<AGROW>
        else
            line = [line '  rejected']; %#ok<AGROW>
        end
        fprintf('%s\n', line);
    end
    for b = fr.bifurcations(string({fr.bifurcations.type}) == "+1")
        if any(ismember(b.columns, cases{c, 2}))
            fprintf('  +1 record [%d %d] mode %d  %.5f / %.5f\n', b.columns, b.mode, real(b.multiplier));
        end
    end
end
end
