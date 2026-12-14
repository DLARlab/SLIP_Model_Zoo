function chartcheck()
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/';
b = load([root '10_20_1_ll0p8/S0/TLIP_10_20_1_ll0p8.mat']); B = b.results;
for j = [92 93 94 95]
  [~, info] = PoincareSectionRegulation(B(:,j));
  fprintf('col %d: phases %s chosen %d status %s heights %s\n', j, mat2str(info.apex.phase_to_BL_TD,4), info.chosen, info.status, mat2str(info.apex.y,6));
end
[~, i93] = PoincareSectionRegulation(B(:,93)); ph = i93.apex.phase_to_BL_TD(i93.chosen);
[X94, i94] = PoincareSectionRegulation(B(:,94), struct('Rule','target','TargetPhaseBL',ph));
fprintf('col 94 re-anchored to col 93 phase %.4f (%s): step %.4g vs raw step %.4g, neighbour step %.4g\n', ph, i94.status, norm(X94(1:13)-B(1:13,93),inf), norm(B(1:13,94)-B(1:13,93),inf), norm(B(1:13,93)-B(1:13,92),inf));
% APC1 offsets along the moving branches
for s = ["10_20_2","10_20_0p85_ll0p7"]
  a = load([root char(s) '/S1/APC1_' char(s) '.mat']); A = a.results; n = size(A,2);
  E = zeros(1,n); for j = 1:n, q = ContactAdmissibility(A(:,j)); E(j) = q.energy; end
  fprintf('%s APC1: end_type %s | %s\n', s, a.end_type, a.end_evidence);
  for j = unique([1:25:n n])
    T = A(22,j); td = mod(A([14 16 18 20],j),T); lo = mod(A([15 17 19 21],j),T); du = mod(lo-td,T)/T;
    fprintf('  col %3d v %.3f E %.2f o %.4f duty %s y %.3f label %s\n', j, a.speeds(j), E(j), a.offsets(j), mat2str(du',3), A(2,j), string(a.labels(j)));
  end
end
end
