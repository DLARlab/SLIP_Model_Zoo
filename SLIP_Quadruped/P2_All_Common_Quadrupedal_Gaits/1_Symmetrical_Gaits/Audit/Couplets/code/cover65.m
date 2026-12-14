function cover65()
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/10_20_0p85_ll0p65/S0/';
d = load([root '_Rays/ATRIPE1_10_20_0p85_ll0p65.mat'], 'results'); [ray, sec] = PoincareSectionRegulation(d.results);
n = size(ray,2); fprintf('member n %d, statuses %s\n', n, strjoin(unique(string({sec.status})), ','));
for j = 1:n, ray(1:22,j) = EventTimingRegulation(ray(1:22,j)); end
E = ContactAdmissibility(ray); E = E.energy; T = ray(22,:);
st = vecnorm(diff(ray(1:13,:),1,2), inf, 1);
b = load([root 'ATRIPE1_10_20_0p85_ll0p65_hind.mat'], 'results'); V = b.results(1:22,:); Vm = RenameLegs(b.results, 'both'); Vm = Vm(1:22,:);
Eb = ContactAdmissibility(b.results); Eb = Eb.energy; fprintf('stored image n %d E [%.6f .. %.6f]\n', size(V,2), Eb(1), Eb(end));
for j = 1:n
  [d1, s1, f1] = PD(ray(1:22,j), V); [d2, s2, f2] = PD(ray(1:22,j), Vm);
  du = mod(ray([15 17 19 21],j)-ray([14 16 18 20],j), T(j))/T(j);
  stp = NaN; if j < n, stp = st(j); end
  fprintf('col %2d E %.6f T %.4f duty %s step %.3g | stored %.3g seg %d f %.2f | mirror %.3g seg %d f %.2f\n', j, E(j), T(j), mat2str(du',3), stp, d1, s1, f1, d2, s2, f2);
end
end
function [d, s, f] = PD(p, V)
E = diff(V,1,2); O = p - V(:,1:end-1); L = sum(E.^2,1); L(L==0)=1;
t = max(0,min(1,sum(O.*E,1)./L)); dd = vecnorm(O - E.*t); [d, s] = min(dd); f = t(s);
end
