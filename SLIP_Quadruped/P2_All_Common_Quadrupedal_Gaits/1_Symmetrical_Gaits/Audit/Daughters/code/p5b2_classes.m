function p5b2_classes()
% Print group, class, file and end type of every built 5b.2 branch.
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits';
for set = ["10_20_0p85_ll0p65","10_20_0p85_ll0p7","10_20_1_ll0p8","10_20_2"]
    f = fullfile(root, set, '_logs', "daughter_branches_" + set + ".mat");
    if ~isfile(f), fprintf('%s: no log\n', set); continue; end
    d = load(f, 'T'); T = d.T;
    for k = 1:height(T)
        fprintf('%s | g%d | %s | %s | %s | %s | %s\n', set, T.group(k), string(T.seed_label(k)), ...
            string(T.seed_class(k)), string(T.status(k)), string(T.file(k)), string(T.end_type(k)));
    end
end
end
