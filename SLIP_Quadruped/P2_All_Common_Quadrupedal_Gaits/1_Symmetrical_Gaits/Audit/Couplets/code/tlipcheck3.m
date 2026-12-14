function tlipcheck3(setName, file)
f = ['P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/' setName '/S0/' file];
b = load(f); B = b.results; P = B(23:29,1);
X0 = [b.zero_speed_end.X0(1:22); P];
[~, info] = PoincareSectionRegulation(X0);
ph = info.apex.phase_to_BL_TD; fprintf('%s: X0 has %d apexes, phases %s, chosen %d, status %s, regime %s\n', file, numel(ph), mat2str(ph,4), info.chosen, info.status, string(info.regime));
for k = 1:numel(ph)
  [Xk, ik] = PoincareSectionRegulation(X0, struct('Rule','target','TargetPhaseBL',ph(k)));
  fprintf('  apex %d phase %.4f status %s distance %.4g\n', k, ph(k), ik.status, PolyDist(Xk(1:22), B(1:22,:)));
end
end
function d = PolyDist(p, V)
E = diff(V,1,2); O = p - V(:,1:end-1); L = sum(E.^2,1); L(L==0)=1;
t = max(0,min(1,sum(O.*E,1)./L)); d = min(vecnorm(O - E.*t));
end
