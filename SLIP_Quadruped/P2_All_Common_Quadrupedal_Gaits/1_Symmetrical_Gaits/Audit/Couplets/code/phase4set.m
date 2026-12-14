function phase4set(setNames)
% Run the Phase 4 builds for each set in turn; one failure does not stop the rest.
for s = string(setNames)
  fprintf('\n===== %s =====\n', s);
  ids = "PCIP";
  if s == "10_20_1_ll0p8", ids = ["PCIP", "TLIP"]; end
  for id = ids
    t = tic;
    try
      BuildSymInPlace(char(s), char(id));
    catch ME
      fprintf('FAILED %s %s: %s\n', s, id, getReport(ME, 'extended', 'hyperlinks', 'off'));
    end
    fprintf('[%s %s %.1f min]\n', s, id, toc(t)/60);
  end
  groups = CoupletRays(char(s));
  for k = 1:numel(groups)
    names = [{groups(k).computedName}, {groups(k).members.name}];
    names = unique(names, 'stable');
    for m = 1:numel(names)
      t = tic;
      try
        r = BuildCouplet(char(s), k, names{m});
        if isfield(r, 'status'), fprintf('-> %s\n', r.status); end
      catch ME
        fprintf('FAILED %s group %d %s: %s\n', s, k, names{m}, getReport(ME, 'extended', 'hyperlinks', 'off'));
      end
      fprintf('[%s group %d %s %.1f min]\n', s, k, names{m}, toc(t)/60);
    end
  end
end
end
