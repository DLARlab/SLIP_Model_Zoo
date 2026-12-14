function dup3check(setName, file, cols)
f = ['P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/' setName '/S0/' file];
b = load(f); B = b.results; disp(fieldnames(b)');
n = size(B,2); if nargin < 3, cols = max(1,n-9):n; end
T = B(22,:); td = B([14 16 18 20],:); lo = B([15 17 19 21],:);
du = mod(lo - td, T)./T; m = td + mod(lo-td,T)/2;
o = mod(m(3,:) - m(1,:) + T/2, T)./T - 1/2;
E = arrayfun(@(j) SeedE(B(:,j)), 1:n);
for j = cols
  fprintf('col %3d E %.5f T %.4f duty %s o %.4f label %s\n', j, E(j), T(j), mat2str(du(:,j)',4), o(j), string(b.labels(j)));
end
if isfield(b,'polish_info'), disp(b.polish_info); end
end
function e = SeedE(X)
a = ContactAdmissibility(X); e = a.energy;
end
