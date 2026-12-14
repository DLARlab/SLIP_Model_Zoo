function pushranges(setNames)
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/';
for s = string(setNames)
  for c = ["S0","S1"]
    L = [dir(fullfile(root, s, c, 'APC*.mat')); dir(fullfile(root, s, c, 'ATR*.mat')); dir(fullfile(root, s, c, '*IP_*.mat'))];
    L = L(~contains({L.name}, '_hind'));
    for k = 1:numel(L)
      b = load(fullfile(L(k).folder, L(k).name), 'results'); B = b.results;
      a = ContactAdmissibility(B); E = a.energy; ok = a.push; v = a.meanSpeed;
      runs = Runs(ok);
      txt = strings(1, size(runs,1));
      for r = 1:size(runs,1)
        J = runs(r,1):runs(r,2);
        txt(r) = sprintf('%s cols %d-%d E [%.4g, %.4g] v [%.3g, %.3g]', PushWord(ok(J(1))), J(1), J(end), min(E(J)), max(E(J)), min(v(J)), max(v(J)));
      end
      ret = ""; if c == "S1", ret = sprintf(' | retract %d/%d', nnz(a.retract), numel(a.retract)); end
      fprintf('%s/%s/%s (n=%d)%s: %s\n', s, c, L(k).name, size(B,2), ret, strjoin(txt, ' ; '));
    end
  end
end
end
function runs = Runs(x)
x = x(:)'; s = [1, find(diff(x) ~= 0) + 1]; e = [s(2:end)-1, numel(x)]; runs = [s' e'];
end
function w = PushWord(t)
if t, w = "push"; else, w = "PULL"; end
end
