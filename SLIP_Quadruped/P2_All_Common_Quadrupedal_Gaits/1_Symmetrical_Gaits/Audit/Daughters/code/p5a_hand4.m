function p5a_hand4()
% Hand checks for Phase 5a at set 4 (10_20_2): rejected runs, crossings with no ray,
% and column pairs that hold two +1 records (scratch, read-only).
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/10_20_2';
checks = {
    'S1', 'PC_10_20_2',      70:80
    'S1', 'TL_10_20_2',      1:4
    'S1', 'TL_10_20_2',      74:104
    'S0', 'APCIPE1_10_20_2', 41:50
    'S0', 'APCIPG1_10_20_2', 53:61
    'S0', 'ATRIPE1_10_20_2', 53:61
    'S0', 'ATRIPG1_10_20_2', 41:50
    'S0', 'PCIP_10_20_2',    194:197
    'S0', 'PCIP_10_20_2',    352:357
    'S0', 'PCIP_10_20_2',    590:603
    'S0', 'PCIP_10_20_2',    707:719
    };
for c = 1:size(checks, 1)
    [cont, stem, cols] = checks{c, :};
    B = load(fullfile(root, cont, [stem '.mat']));
    F = load(fullfile(root, cont, '_Floquet', [stem '_floquet.mat']));
    fr = F.floquet_results;
    fprintf('\n%s/%s columns %d-%d (branch has %d columns)\n', cont, stem, cols(1), cols(end), size(B.results, 2));
    fprintf('  col  acc     dx         y        T      label        nontrivial multipliers nearest +1 | reason\n');
    for col = cols
        if col > size(B.results, 2), break; end
        k = find(fr.indices == col, 1);
        x = B.results(:, col);
        [~, abbr] = Gait_Identification(x);
        line = sprintf('  %3d  %d  %9.5f %9.5f %8.5f  %-10s', col, ~isempty(k) && fr.accepted(k), ...
            x(1), x(2), x(22), char(abbr));
        if ~isempty(k) && fr.accepted(k)
            m = fr.multipliers(:, k);
            m = m(~fr.trivial(:, k));
            [~, o] = sort(abs(m - 1));
            m = m(o(1:min(4, end)));
            line = [line sprintf('  %s', strjoin(compose('%.5f%+.5fi', real(m), imag(m)), '  '))]; %#ok<AGROW>
        elseif ~isempty(k)
            reason = fr.reasons{k};
            line = [line '  | ' reason(1:min(90, end))]; %#ok<AGROW>
        else
            line = [line '  | not analysed']; %#ok<AGROW>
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
