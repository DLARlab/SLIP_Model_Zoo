function coverdiag(setName, memberName, storedName, useMirror)
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/';
g = CoupletRays(setName); f = '';
for k = 1:numel(g), m = g(k).members(strcmp({g(k).members.name}, memberName)); if ~isempty(m), f = m.file; cont = g(k).continuum; end, end
d = load(f, 'results'); [ray, ~] = PoincareSectionRegulation(d.results);
for j = 1:size(ray,2), ray(1:22,j) = EventTimingRegulation(ray(1:22,j)); end
b = load(fullfile(root, setName, cont, storedName), 'results'); V = b.results;
if useMirror, V = RenameLegs(V, 'both'); end
V = V(1:22,:); n = size(ray,2);
[dist, seg, frac] = deal(zeros(1,n));
for j = 1:n
  O = ray(1:22,j) - V(:,1:end-1); E = diff(V,1,2); L = sum(E.^2,1); L(L==0)=1;
  t = max(0,min(1,sum(O.*E,1)./L)); dd = vecnorm(O - E.*t); [dist(j), seg(j)] = min(dd); frac(j) = t(seg(j));
end
Er = zeros(1,n); for j=1:n, a = ContactAdmissibility(d.results(:,j)); Er(j) = a.energy; end
Ev = ContactAdmissibility(b.results); Ev = Ev.energy;
bad = find(dist > 1e-3);
fprintf('%s vs %s%s: ray n=%d E[%.5f %.5f], stored n=%d E[%.5f %.5f]\n', memberName, storedName, char(repmat(" (mirror)", 1, double(useMirror))), n, Er(1), Er(end), size(V,2), Ev(1), Ev(end));
for j = bad
  fprintf('  ray col %d E %.6f dist %.4g -> stored seg %d frac %.3f\n', j, Er(j), dist(j), seg(j), frac(j));
  [~, ir] = PoincareSectionRegulation(d.results(:,j)); 
  fprintf('     ray apex phases %s chosen %d heights %s\n', mat2str(ir.apex.phase_to_BL_TD,4), ir.chosen, mat2str(ir.apex.y,7));
end
end
