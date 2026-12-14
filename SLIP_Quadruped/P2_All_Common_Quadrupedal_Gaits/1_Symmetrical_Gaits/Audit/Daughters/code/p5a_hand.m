function p5a_hand()
% Hand checks for Phase 5a flagged crossings (scratch, read-only).
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits';

% 1. Set 4 PCIP crossing census.
F = load(fullfile(root, '10_20_2/S0/_Floquet/PCIP_10_20_2_floquet.mat'));
fr = F.floquet_results;
fprintf('set 4 PCIP: %d columns analysed, %d accepted\n', numel(fr.indices), nnz(fr.accepted));
types = string({fr.bifurcations.type});
[u, ~, j] = unique(types);
for k = 1:numel(u), fprintf('  type %s: %d\n', u(k), nnz(j == k)); end
plus = fr.bifurcations(types == "+1");
cols = reshape([plus.columns], 2, []).';
fprintf('  +1 crossings at columns:\n');
disp(cols.');
R = load(fullfile(root, '10_20_2/S0/PCIP_10_20_2.mat'));
res = R.results;
fprintf('  energy-ish rows: y range [%.4g %.4g], T range [%.4g %.4g]\n', ...
    min(res(2,:)), max(res(2,:)), min(res(22,:)), max(res(22,:)));
lam = abs(fr.multipliers);
fprintf('  max|lambda| by column decile:\n');
edges = round(linspace(1, numel(fr.indices), 11));
for k = 1:10
    block = lam(:, edges(k):edges(k+1));
    fprintf('    cols %4d-%4d  max|lambda| median %.4g\n', fr.indices(edges(k)), ...
        fr.indices(edges(k+1)), median(max(block, [], 1), 'omitnan'));
end
nearOne = sum(abs(fr.multipliers - 1) < 0.02 & ~fr.trivial, 1);
fprintf('  columns with a nontrivial multiplier within 0.02 of +1: %d of %d\n', ...
    nnz(nearOne > 0), numel(nearOne));

% 2. Flagged crossings in sets 1-3.
checks = {
    '10_20_0p85_ll0p65', 'S1', 'TL_10_20_0p85_ll0p65', 168:181
    '10_20_0p85_ll0p7',  'S1', 'TL_10_20_0p85_ll0p7',  170:183
    '10_20_1_ll0p8',     'S1', 'PC_10_20_1_ll0p8',     29:42
    '10_20_1_ll0p8',     'S1', 'PC_10_20_1_ll0p8',     145:158
    '10_20_1_ll0p8',     'S1', 'TL_10_20_1_ll0p8',     30:39
    '10_20_0p85_ll0p65', 'S0', 'PCIP_10_20_0p85_ll0p65', 124:131
    '10_20_0p85_ll0p7',  'S0', 'PCIP_10_20_0p85_ll0p7',  121:128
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
