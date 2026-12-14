function p5b_sigcheck()
% Speed-aware signature distances of the hand-checked pace-in-place rays.
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits';
cases = { ...
    '10_20_0p85_ll0p65', {'PC-W_10_20_0p85_ll0p65.mat', 'PC-W_10_20_0p85_ll0p65_dup2.mat'}; ...
    '10_20_0p85_ll0p7', {'PC-W_10_20_0p85_ll0p7.mat', 'PC-W_10_20_0p85_ll0p7_dup2.mat'}; ...
    '10_20_1_ll0p8', {'PC-W_10_20_1_ll0p8.mat', 'PC-W_10_20_1_ll0p8_dup2.mat'}; ...
    '10_20_2', {'PC-W_10_20_2.mat', 'PC_10_20_2_dup5.mat', 'PC_10_20_2.mat', 'PC_10_20_2_dup2.mat'}};
for s = 1:size(cases, 1)
    set = cases{s, 1};
    known = {['S1/PC_' set '.mat'], ['S1/TR_' set '.mat'], ['S0/PCIP_' set '.mat'], ['S0/TRIP_' set '.mat']};
    curves = cell(size(known));
    for k = 1:numel(known)
        D = load(fullfile(root, set, known{k}), 'results');
        curves{k} = Sig(D.results);
    end
    for r = 1:numel(cases{s, 2})
        file = fullfile(root, set, 'S0', '_Rays', cases{s, 2}{r});
        if ~isfile(file), fprintf('%s %s missing\n', set, cases{s, 2}{r}); continue; end
        D = load(file, 'results', 'ray');
        X = D.results;
        fprintf('%s %s cols %s n=%d v_end %.4f\n', set, cases{s, 2}{r}, mat2str(D.ray.columns), size(X, 2), Sig1(X(:, end), 24));
        for img = 1:8
            Q = Sig(Image(X, img));
            line = sprintf('  img %d', img);
            for k = 1:numel(known)
                d = PolyDist(Q, curves{k});
                line = [line sprintf(' | %s med %.2e max %.2e', known{k}, median(d), max(d))]; %#ok<AGROW>
            end
            fprintf('%s | travel(1->end) %.3e\n', line, norm(Q(:, end) - Q(:, 1)));
        end
    end
end
end

function S = Sig(X)
S = OrbitSignature(X);
S(1:7, :) = 0;
adm = ContactAdmissibility(X);
S = [S; adm.meanSpeed];
end

function v = Sig1(x, row)
S = Sig(x);
v = S(row);
end

function d = PolyDist(Q, C)
C = C(:, all(isfinite(C), 1));
A = C(:, 1:end-1); V = C(:, 2:end) - A;
d = inf(1, size(Q, 2));
for j = 1:size(Q, 2)
    if ~all(isfinite(Q(:, j))), continue; end
    t = sum((Q(:, j) - A) .* V, 1) ./ max(sum(V .^ 2, 1), realmin);
    t = min(max(t, 0), 1);
    d(j) = min(vecnorm(A + V .* t - Q(:, j)));
end
end

function X = Image(X, img)
swaps = img - 1;
if bitget(swaps, 1)
    rows = [6:7 10:11 14:15 18:19];
    X(rows, :) = X(rows([3 4 1 2 7 8 5 6]), :);
end
if bitget(swaps, 2)
    rows = [8:9 12:13 16:17 20:21];
    X(rows, :) = X(rows([3 4 1 2 7 8 5 6]), :);
end
if bitget(swaps, 3)
    X = MirrorOrbit(X);
end
end
