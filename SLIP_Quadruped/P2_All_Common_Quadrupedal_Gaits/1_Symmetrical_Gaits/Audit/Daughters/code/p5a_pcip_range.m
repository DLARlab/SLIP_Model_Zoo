function p5a_pcip_range()
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits';
sets = {'10_20_0p85_ll0p65','10_20_0p85_ll0p7','10_20_1_ll0p8','10_20_2'};
for s = 1:4
    R = load(fullfile(root, sets{s}, 'S0', ['PCIP_' sets{s} '.mat']));
    y = R.results(2,:); T = R.results(22,:);
    fprintf('%s PCIP: %d columns, y [%.3f %.3f] (first %.3f last %.3f), T [%.3f %.3f]\n', ...
        sets{s}, numel(y), min(y), max(y), y(1), y(end), min(T), max(T));
end
R = load(fullfile(root, '10_20_2/S0/PCIP_10_20_2.mat')); y = R.results(2,:);
F = load(fullfile(root, '10_20_2/S0/_Floquet/PCIP_10_20_2_floquet.mat')); fr = F.floquet_results;
fprintf('set 4 y every 25 columns:\n'); fprintf('  %d:%.3f', [1:25:numel(y); y(1:25:end)]); fprintf('\n');
plus = fr.bifurcations(strcmp({fr.bifurcations.type}, '+1'));
c = unique(reshape([plus.columns], 2, []).', 'rows');
fprintf('set 4 unique +1 column pairs %d; y at each:\n', size(c,1));
fprintf('  [%d %d] y %.3f\n', [c y(c(:,1)).'].');
for cap = [1.6 2.0 2.5]
    fprintf('cap y <= %.1f: columns %d, +1 pairs %d\n', cap, nnz(y <= cap), nnz(all(y(c) <= cap, 2)));
end
end
