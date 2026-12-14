function jumpscan(setNames)
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/';
for s = string(setNames)
  for c = ["S0","S1"]
    L = [dir(fullfile(root, s, c, 'APC*.mat')); dir(fullfile(root, s, c, 'ATR*.mat')); dir(fullfile(root, s, c, '*IP_*.mat'))];
    for k = 1:numel(L)
      b = load(fullfile(L(k).folder, L(k).name), 'results'); B = b.results; n = size(B,2);
      if n < 3, continue; end
      E = zeros(1,n); for j = 1:n, a = ContactAdmissibility(B(:,j)); E(j) = a.energy; end
      st = vecnorm(diff(B(1:13,:),1,2), inf, 1); dE = abs(diff(E));
      ms = median(st); mE = median(dE);
      J = find(st > 10*ms | dE > 10*max(mE, 1e-6));
      if ~isempty(J)
        fprintf('%s/%s/%s (n=%d): jumps at %s | step/median %s | dE %s\n', s, c, L(k).name, n, mat2str(J), mat2str(st(J)/ms,3), mat2str(dE(J),3));
      end
    end
  end
end
end
