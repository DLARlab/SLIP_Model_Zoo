function p5b2_hand4()
% Hand checks of the six set 4 VS5 crossing failures on 5b.2 parents (read-only).
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits';
checks = {
    '10_20_2', 'S1', 'GE0_10_20_2',       126:137
    '10_20_2', 'S1', 'APC2_10_20_2',      329:340
    '10_20_2', 'S1', 'APC2_10_20_2',      481:490
    '10_20_2', 'S1', 'PC_10_20_2_dup3',   249:260
    '10_20_2', 'S1', 'PC_10_20_2_dup5',   377:386
    '10_20_2', 'S1', 'PC_10_20_2_dup6',   355:364
    };
for c = 1:size(checks, 1)
    [set, cont, stem, cols] = checks{c, :};
    B = load(fullfile(root, set, cont, [stem '.mat']));
    F = load(fullfile(root, set, cont, '_Floquet', [stem '_floquet.mat']));
    fr = F.floquet_results;
    fprintf('\n%s/%s/%s\n', set, cont, stem);
    fprintf('  col  acc     dx         y        T      label        nontrivial multipliers nearest +1 | reason\n');
    for col = cols
        k = find(fr.indices == col, 1);
        x = B.results(:, col);
        [~, abbr] = Gait_Identification(x);
        line = sprintf('  %3d  %d  %9.5f %9.5f %8.5f  %-10s', col, ~isempty(k) && fr.accepted(k), ...
            x(1), x(2), x(22), char(abbr));
        if ~isempty(k) && fr.accepted(k)
            m = fr.multipliers(:, k);
            m = m(~fr.trivial(:, k));
            [~, o] = sort(abs(m - 1));
            m = m(o(1:min(3, end)));
            line = [line sprintf('  %s', strjoin(compose('%.5f%+.5fi', real(m), imag(m)), '  '))]; %#ok<AGROW>
        elseif ~isempty(k)
            reason = fr.reasons{k};
            line = [line '  | ' reason(1:min(90, end))]; %#ok<AGROW>
        end
        fprintf('%s\n', line);
    end
    plus = fr.bifurcations(string({fr.bifurcations.type}) == "+1");
    for b = plus
        if any(ismember(b.columns, cols))
            fprintf('  +1 record columns [%d %d] mode %d multipliers %.5f / %.5f\n', ...
                b.columns, b.mode, real(b.multiplier));
        end
    end
end
end
