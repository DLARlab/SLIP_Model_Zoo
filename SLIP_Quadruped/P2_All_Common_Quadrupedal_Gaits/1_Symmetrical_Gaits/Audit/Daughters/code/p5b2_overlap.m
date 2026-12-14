function p5b2_overlap()
% Image-1 signature overlap among set 4's pace-in-place branches (from the signature cache).
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/10_20_2/';
names = ["PCIP_10_20_2", "PCIP-W_10_20_2", "PCIP_10_20_2_dup2", "PCIP_10_20_2_dup3", "PCIP_10_20_2_dup4", ...
    "PCIP_10_20_2_dup5", "PCIP_10_20_2_dup6"];
V = cell(size(names));
for k = 1:numel(names)
    c = load(root + "_logs/signatures/1_Symmetrical_Gaits__10_20_2__S0__" + names(k) + ".mat.mat");
    V{k} = c.signature;
    d = load(root + "S0/" + names(k) + ".mat", 'results');
    R = d.results;
    fprintf('%-20s %5d columns, apex y [%.4g %.4g], T [%.4g %.4g]\n', names(k), size(R, 2), ...
        min(R(2, :)), max(R(2, :)), min(R(22, :)), max(R(22, :)));
end
fprintf('\nrow A, column B: fraction of A columns within 1e-3 of B vertices (min distance)\n');
fprintf('%-20s', ''); fprintf('%14s', extractAfter(names, "PCIP")); fprintf('\n');
for a = 1:numel(names)
    fprintf('%-20s', names(a));
    for b = 1:numel(names)
        if a == b, fprintf('%14s', '-'); continue; end
        A = V{a}; B = V{b};
        D = inf(1, size(A, 2));
        for k = 1:size(A, 2)
            D(k) = min(vecnorm(B - A(:, k)));
        end
        fprintf('%6.2f (%5.0e)', mean(D <= 1e-3), min(D));
    end
    fprintf('\n');
end
end
