function pcipshape(setName, file)
b = load(['P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/' setName '/S0/' file]); B = b.results; n = size(B,2); ll = B(26,1);
E = zeros(1,n); du = zeros(4,n); fl = zeros(1,n);
for j = 1:n, a = ContactAdmissibility(B(:,j)); E(j) = a.energy; [~,~,~,~,g] = Gait_Identification(B(:,j)); du(:,j) = g.duty(:); end
[~, jm] = min(E); fprintf('%s: n %d, ll %.3f, E(1) %.5f, E(end) %.5f, min E %.7f at column %d\n', file, n, ll, E(1), E(end), E(jm), jm);
for j = unique([1:round(n/12):n, jm-1:jm+1, n])
  if j < 1 || j > n, continue; end
  fprintf('  col %3d E %.5f T %.4f duty %s y %.4f label %s\n', j, E(j), B(22,j), mat2str(du(:,j)',3), B(2,j), string(b.labels(j)));
end
end
