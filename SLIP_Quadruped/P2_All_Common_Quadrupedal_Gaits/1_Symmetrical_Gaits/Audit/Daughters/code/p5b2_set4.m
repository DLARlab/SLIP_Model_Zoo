function p5b2_set4()
% Speed, energy and label runs of the set 4 groups built so far, and the seed rows still to come.
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/10_20_2';
d = load(fullfile(root, '_logs', 'daughter_branches_10_20_2.mat'));
T = d.T;
for k = 1:height(T)
    fprintf('g%d | %s | %s | %d | %s | speed [%.3g %.3g] | E [%.4g %.4g] | %s | contained %s\n', T.group(k), ...
        string(T.seed_label(k)), string(T.seed_class(k)), T.columns(k), string(T.end_type(k)), ...
        T.speed_min(k), T.speed_max(k), T.energy_min(k), T.energy_max(k), string(T.label_runs(k)), string(T.contained_in(k)));
end
G = readtable(fullfile(root, 'symmetrical_ray_groups.csv'), 'TextType', 'string');
G = G(G.seed == 1 & ismember(G.action, ["continue", "extend"]), :);
disp(G(:, intersect({'group','label','class','speed','travel','nearest_branch','action'}, G.Properties.VariableNames, 'stable')));
end
