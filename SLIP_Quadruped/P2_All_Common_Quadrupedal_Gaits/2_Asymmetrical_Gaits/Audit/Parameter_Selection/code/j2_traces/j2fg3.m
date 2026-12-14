function j2fg3()
N = '/private/tmp/claude-501/s/958974890817/scratchpad/';
G = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/';
P = [10;20;2;1;0;0.5;1];
o = load([G 'C2/C2_BG2_10_20_2.mat']); t = load([N 'j2/trace_BG2_1.mat']);
BG = [o.results(1:22,:), t.res(1:22,:)]; BG = [BG; repmat(P,1,size(BG,2))]; sb = OrbitSignature(BG); ab = ContactAdmissibility(BG);
s = load([N 'j2/trace_FG3_2.mat']); r = [s.res(1:22,:); repmat(P,1,size(s.res,2))];
a = ContactAdmissibility(r); sr = OrbitSignature(r);
period = r(22,:); timing = mod(r(14:21,:), period); mid = @(leg) timing(2*leg-1,:) + mod(timing(2*leg,:) - timing(2*leg-1,:), period)/2;
w = @(p) p - round(p); hs = w((mid(3)-mid(1))./period); fs = w((mid(4)-mid(2))./period);
for k = [1:40:size(r,2), 330:4:375, size(r,2)]
    [d, j] = min(vecnorm(sb - sr(:,k)));
    fprintf('col %4d speed %7.4f E %8.3f hind %8.1e fore %8.1e | nearest BG2 speed %7.4f dist %.3g\n', k, a.meanSpeed(k), a.energy(k), hs(k), fs(k), ab.meanSpeed(j), d);
end
f = load([G 'C2/C2_FN2_10_20_2.mat']); F = f.results; sf = OrbitSignature(F); af = ContactAdmissibility(F);
d = arrayfun(@(k) min(vecnorm(sr - sf(:,k))), 1:size(F,2));
fprintf('FN2: %d cols, speed %.4f..%.4f, max distance to FG3 dir-2 loop %.3g, median %.3g\n', size(F,2), min(af.meanSpeed), max(af.meanSpeed), max(d), median(d));
g = load([G 'C2/C2_FG3_10_20_2.mat']); Fg = g.results; ag = ContactAdmissibility(Fg); sg = OrbitSignature(Fg);
d2 = arrayfun(@(k) min(vecnorm(sr - sg(:,k))), 1:size(Fg,2));
fprintf('old FG3: %d cols, speed %.4f..%.4f, max distance to FG3 dir-2 loop %.3g\n', size(Fg,2), min(ag.meanSpeed), max(ag.meanSpeed), max(d2));
fprintf('FG3 dir-2: retract all %d, pulling %d\n', all(a.retract), nnz(~a.push));
end
