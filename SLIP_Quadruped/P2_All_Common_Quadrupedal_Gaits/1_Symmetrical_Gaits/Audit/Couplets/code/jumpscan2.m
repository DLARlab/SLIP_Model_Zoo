function jumpscan2(setNames)
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/';
for s = string(setNames)
  for c = ["S0","S1"]
    L = [dir(fullfile(root, s, c, 'APC*.mat')); dir(fullfile(root, s, c, 'ATR*.mat')); dir(fullfile(root, s, c, '*IP_*.mat'))];
    L = L(~contains({L.name}, '_hind'));
    for k = 1:numel(L)
      b = load(fullfile(L(k).folder, L(k).name), 'results'); B = b.results; n = size(B,2);
      if n < 4, continue; end
      E = zeros(1,n); for j = 1:n, a = ContactAdmissibility(B(:,j)); E(j) = a.energy; end
      st = vecnorm(diff(B(1:13,:),1,2), inf, 1); m = numel(st); r = zeros(1,m);
      for j = 1:m, nb = st(setdiff(max(1,j-3):min(m,j+3), j)); r(j) = st(j)/max(median(nb), eps); end
      J = find(r > 5);
      fprintf('%s/%s/%s (n=%d): local jumps %s | ratio %s | dE %s | E %s\n', s, c, L(k).name, n, mat2str(J), mat2str(r(J),3), mat2str(abs(E(J+1)-E(J)),3), mat2str(E(J),5));
    end
  end
end
end
