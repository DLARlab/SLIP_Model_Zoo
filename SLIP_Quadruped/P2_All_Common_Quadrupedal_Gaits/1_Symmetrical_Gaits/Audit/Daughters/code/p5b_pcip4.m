function p5b_pcip4()
% Multipliers near +1 along the set 4 pace in place, and its critical entries.
base = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/10_20_2/S0/_Floquet/';
d = load([base 'PCIP_10_20_2_floquet.mat']);
F = d.floquet_results;
fprintf('indices %s, multipliers %s %s, trivial %s %s\n', mat2str(size(F.indices)), class(F.multipliers), ...
    mat2str(size(F.multipliers)), class(F.trivial), mat2str(size(F.trivial)));
c = load([base 'PCIP_10_20_2_critical.mat']);
cr = c.critical;
for k = 1:numel(cr)
    e = cr(k);
    fprintf('%2d key %s | type %s | columns %s | mode %s\n', k, strjoin(string(e.key), ' '), ...
        strjoin(string(e.type), ' '), mat2str(e.columns), strjoin(string(e.mode), ' '));
end
% Distance of the nontrivial multipliers to +1 per column.
M = F.multipliers;
if iscell(M)
    n = numel(M);
else
    n = size(M, 2);
end
idx = F.indices;
y = d.results(2, :);
fprintf('col  y   |mu-1| smallest three (nontrivial excluded by trivial field)\n');
for j = 1:n
    if iscell(M), mu = M{j}; else, mu = M(:, j); end
    if isempty(mu) || all(isnan(mu)), continue; end
    dist = sort(abs(mu - 1));
    col = idx(j);
    if col >= 150 && col <= 700 && mod(col, 6) == 0
        fprintf('%4d %.4f %s\n', col, y(col), mat2str(dist(1:min(4, end))', 3));
    end
end
end
