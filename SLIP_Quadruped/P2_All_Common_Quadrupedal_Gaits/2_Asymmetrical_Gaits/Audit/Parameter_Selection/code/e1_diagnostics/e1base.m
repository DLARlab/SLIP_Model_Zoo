function e1base()
% Baseline of RuleBoundaryRefinement 'push' on BIP at J 2 (before the ContactMargins refactor).
G = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/10_20_2/C0/';
r = load([G 'C0_BIPE0_10_20_2.mat']); R = r.results; a = ContactAdmissibility(R);
k = find(a.push(1:end-1) ~= a.push(2:end));
fprintf('push changes between columns: %s\n', mat2str([k(:) k(:)+1]));
out = struct();
for j = 1:min(2, numel(k))
    [Zb, info] = RuleBoundaryRefinement_Quadruped_v2(R, [k(j) k(j)+1], 'push');
    fprintf('bracket %d-%d: status %s s %.12g g %.6g leg %d phase %.6g E %.12g res %.3g\n', k(j), k(j)+1, info.status, info.s, info.g, info.leg, info.phase, info.energy, info.residual);
    out(j).Zb = Zb; out(j).info = info;
end
% junction edge row
E = readtable('P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/10_20_2/bifurcation_tree_edges.csv', 'TextType', 'string');
row = E(contains(E.parent, "C0_BIP") & contains(E.daughter, "C2_BG2"), :); disp(row(:, 1:7));
save('/private/tmp/claude-501/s/958974890817/scratchpad/e1base.mat', 'out', 'k');
end
