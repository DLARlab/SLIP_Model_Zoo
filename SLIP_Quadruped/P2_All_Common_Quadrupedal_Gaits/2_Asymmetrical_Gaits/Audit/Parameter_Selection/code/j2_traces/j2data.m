function j2data()
N = '/private/tmp/claude-501/s/958974890817/scratchpad/';
G = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/';
P = [10;20;2;1;0;0.5;1];
s = load([G 'Audit/Parameter_Selection/candidate_orbits_10_20_0p85_ll0p7.mat']);
for f = string(fieldnames(s)).'
    v = s.(f); if isnumeric(v) && size(v,1) >= 22, a = ContactAdmissibility(v); fprintf('0.70 seed %-16s %dx%d speeds %s\n', f, size(v,1), size(v,2), mat2str(round(a.meanSpeed,4)));
    else, fprintf('0.70 seed %-16s class %s size %s\n', f, class(v), mat2str(size(v))); end
end
pf = @(x) [x(1:22,:); repmat(P,1,size(x,2))];
b = load([N 'j2/bg2_down.mat']); o = load([G 'C2/C2_BG2_10_20_2.mat']);
BG = pf([fliplr(b.res(1:22,3:end)), o.results(1:22,:)]); a = ContactAdmissibility(BG);
fprintf('BG2 (down trace + stored): %d cols, pulling %d (speeds %.4f..%.4f), non-retracting %d at speeds %s\n', size(BG,2), nnz(~a.push), min(a.meanSpeed(~a.push)), max(a.meanSpeed(~a.push)), nnz(~a.retract), mat2str(round(a.meanSpeed(~a.retract),4)));
fprintf('BG2 pushing part speed min %.4f\n', min(a.meanSpeed(a.push)));
for c = {'HG2_L',1,226; 'FG2',1,481; 'HG2_H',2,350; 'GG2',1,1502}.'
    t = load(sprintf('%sj2/trace_%s_%d.mat', N, c{1}, c{2})); r = pf(t.res(:,1:c{3})); a = ContactAdmissibility(r);
    fprintf('%s dir %d cols 1-%d: pulling %d, non-retracting %d at speeds %s\n', c{1}, c{2}, c{3}, nnz(~a.push), nnz(~a.retract), mat2str(round(a.meanSpeed(~a.retract),3)));
end
t = load(sprintf('%sj2/trace_HG2_H_1.mat', N)); r = pf(t.res(:,495:end)); a = ContactAdmissibility(r);
fprintf('HG2_H dir 1 from C1_BG: pulling %d, non-retracting %d\n', nnz(~a.push), nnz(~a.retract));
c1 = dir([G 'C1/C1_*_10_20_2.mat']);
for f = c1.'
    q = load([G 'C1/' f.name]); a = ContactAdmissibility(q.results);
    fprintf('%s: %d cols, push %d forward %d retract %d, speeds %.3f..%.3f\n', f.name, size(q.results,2), all(a.push), all(a.meanSpeed >= -1e-6), all(a.retract), min(a.meanSpeed), max(a.meanSpeed));
end
end
