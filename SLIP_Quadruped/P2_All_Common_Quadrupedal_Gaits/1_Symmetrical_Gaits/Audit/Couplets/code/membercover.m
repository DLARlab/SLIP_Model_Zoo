function membercover()
sets = ["10_20_2","10_20_1_ll0p8","10_20_0p85_ll0p7","10_20_0p85_ll0p65"];
for s = sets
  g = CoupletRays(s);
  for k = 1:numel(g)
    c = load(g(k).computedFile, 'results'); C = c.results;
    refs = {C, RenameLegs(C,'both'), RenameLegs(C,'hind'), RenameLegs(C,'fore')};
    fprintf('%s group %d %s %s %s E %.4f v %.4f computed %s (edge %d)\n', s, k, g(k).continuum, g(k).parent, mat2str(g(k).columns), g(k).crossingEnergy, g(k).crossingSpeed, g(k).computedName, g(k).edgeReferenced);
    for m = g(k).members
      d = load(m.file, 'results'); R = d.results;
      n = min(size(R,2), size(C,2));
      pts = R(1:22, 2:min(15,n));
      best = inf(1,4);
      for r = 1:4
        V = refs{r}(1:22,:);
        dd = zeros(1,size(pts,2));
        for j = 1:size(pts,2)
          dd(j) = min(vecnorm(V - pts(:,j), inf, 1));
        end
        best(r) = max(dd);
      end
      fprintf('   %-34s #%2d n=%2d | vs computed %.2e both %.2e hind %.2e fore %.2e\n', m.name, m.number, size(R,2), best);
    end
  end
end
end
