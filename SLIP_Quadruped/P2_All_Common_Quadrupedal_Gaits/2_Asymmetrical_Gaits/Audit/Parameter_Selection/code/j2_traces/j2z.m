function j2z()
% Where do the zero-speed ends of the J 2 traces sit?
N = '/private/tmp/claude-501/s/958974890817/scratchpad/';
G = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/';
P = [10;20;2;1;0;0.5;1];
ref = struct();
b = load([N 'j2/bg2_down.mat']); ref.BG2down = b.res;
bt = load([N 'j2/bip_traces.mat']); for f = string(fieldnames(bt)).', if isnumeric(bt.(f)) && size(bt.(f),1) >= 22, ref.("bip_" + f) = bt.(f); end, end
t = load([G 'C0/C0_PKIP1_10_20_2.mat']); ref.PIP = t.results;
t = load([G 'Audit/Parameter_Selection/bounding_in_place_orbits.mat'], 'BIP_10_20_2_ll1'); ref.BIParc = t.BIP_10_20_2_ll1;
for f = string(fieldnames(ref)).', ref.(f) = ref.(f)(1:22,:); end
ends = {'HG2_L',1,'end'; 'HG2_L',2,'end'; 'FG2',1,'end'; 'HG2_H',1,'end'; 'HG2_H',2,'end'};
E = zeros(22,0);
for i = 1:size(ends,1)
    s = load(sprintf('%sj2/trace_%s_%d.mat', N, ends{i,1}, ends{i,2})); r = s.res; a = ContactAdmissibility([r(1:22,end); P]);
    E(:,end+1) = r(1:22,end);
    fprintf('%s dir %d end: E %.4f T %.4f speed %.3g push %d\n', ends{i,1}, ends{i,2}, a.energy, r(22,end), a.meanSpeed, a.push);
    se = OrbitSignature([r(1:22,end); P]);
    for f = string(fieldnames(ref)).'
        R = [ref.(f); repmat(P,1,size(ref.(f),2))]; d = vecnorm(OrbitSignature(R) - se); [dm,k] = min(d); ak = ContactAdmissibility(R(:,k));
        fprintf('   to %-14s col %4d dist %.3g (E %.4f T %.4f speed %.2g)\n', f, k, dm, ak.energy, R(22,k), ak.meanSpeed);
    end
end
fprintf('pairwise end distances:\n'); S = OrbitSignature([E; repmat(P,1,size(E,2))]);
disp(round(squareform(pdist(S.')),3));
% where FG2 dir 2 meets BG2 (old stored and the trace of BG2 high end)
s = load([N 'j2/trace_FG2_2.mat']); r = s.res; o = load([G 'C2/C2_BG2_10_20_2.mat']); B = o.results;
sb = OrbitSignature(B); sr = OrbitSignature([r(1:22,:); repmat(P,1,size(r,2))]); ar = ContactAdmissibility([r(1:22,:); repmat(P,1,size(r,2))]);
dmin = arrayfun(@(k) min(vecnorm(sb - sr(:,k))), 1:size(r,2));
k = find(dmin < 0.05, 1); fprintf('FG2 dir 2 first within 0.05 of stored BG2 at col %d (speed %.4f E %.4f), min distance before that %.3g\n', k, ar.meanSpeed(k), ar.energy(k), min(dmin(1:max(k-1,1))));
[~,kk] = min(dmin(1:max(k-1,1)) + 0); fprintf('   distance profile at cols %s: %s\n', mat2str(max(k-20,1):5:k), mat2str(round(dmin(max(k-20,1):5:k),3)));
end
