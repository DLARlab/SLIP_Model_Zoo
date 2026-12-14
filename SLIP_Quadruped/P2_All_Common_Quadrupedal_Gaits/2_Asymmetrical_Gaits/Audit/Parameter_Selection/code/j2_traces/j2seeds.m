function j2seeds()
% Write Audit/Parameter_Selection/candidate_orbits_10_20_2.mat from the stored J 2 branches.
N = '/private/tmp/claude-501/s/958974890817/scratchpad/';
G = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/';
P = [10;20;2;1;0;0.5;1];
pf = @(x) [x(1:22,:); repmat(P,1,size(x,2))];
sp = @(x) ContactAdmissibility(x).meanSpeed;
q = load([G 'C1/C1_PK1_10_20_2.mat']); R = q.results; v = sp(R); PK1 = R(:, v >= 0.02 & v <= 2.0);
[~, o] = sort(sp(PK1)); PK1 = PK1(:, o);
q = load([G 'C1/C1_BG2_10_20_2.mat']); R = q.results; v = sp(R); C1_BG_crossings = R(:, v >= 4.2 & v <= 5.9);
q = load([G 'C1/C1_BE2_10_20_2.mat']); R = q.results; v = sp(R); C1_BE_crossings = R(:, v >= 4.5 & v <= 6.5);
b = load([N 'j2/bg2_down.mat']); R = pf(b.res); v = sp(R); [~, top] = max(v);
k = top:size(R,2); k = k(v(k) >= -0.01 & v(k) <= 0.85); BG2_low = fliplr(R(:, k));
q = load([G 'C2/C2_BG2_10_20_2.mat']); R = q.results; v = sp(R); BG2_crossings = R(:, v >= 2.0 & v <= 3.2);
names = {'PK1','C1_BG_crossings','C1_BE_crossings','BG2_low','BG2_crossings'};
S = struct();
for n = names
    X = eval(n{1}); r = arrayfun(@(j) norm(Quadrupedal_ZeroFun_v2(X(1:22,j), P, 'skipSolve'), inf), 1:size(X,2));
    assert(all(X(23:29,:) == P, 'all'));
    v = sp(X); fprintf('%-16s %3d cols, speeds %.4f..%.4f, max residual %.2g, seed-relevant col speeds: first %.4f mid %.4f col5 %.4f\n', n{1}, size(X,2), min(v), max(v), max(r), v(1), v(ceil(end/2)), v(min(5,end)));
    S.(n{1}) = X;
end
[~, z] = min(abs(sp(BG2_low))); fprintf('BG2_low min |speed| col %d speed %.3g\n', z, sp(BG2_low(:,z)));
% retraction near Z on the trace
a = ContactAdmissibility(pf(b.res)); kk = find(abs(a.meanSpeed) < 0.2 & (1:numel(a.meanSpeed)) > top);
fprintf('trace near Z: speed/retract\n'); disp([round(a.meanSpeed(kk),4); a.retract(kk)]);
S.source = 'Claude, 2026-12-06: PK1, C1_BG_crossings, C1_BE_crossings and BG2_crossings are columns of the legacy J 2 branches C1_PK1, C1_BG2, C1_BE2 and C2_BG2 (10_20_2). BG2_low are columns of BG2 continued below its push boundary with pulling allowed, down to zero speed where it meets BIP.';
save([G 'Audit/Parameter_Selection/candidate_orbits_10_20_2.mat'], '-struct', 'S');
fprintf('saved\n');
end
