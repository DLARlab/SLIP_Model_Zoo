function phase4fix(setNames)
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/';
for s = string(setNames)
  fprintf('\n===== %s (FromRaw) =====\n', s);
  ids = "PCIP"; if s == "10_20_1_ll0p8", ids = ["PCIP", "TLIP"]; end
  for id = ids
    t = tic; try BuildSymInPlace(char(s), char(id), 'FromRaw'); catch ME
      fprintf('FAILED %s %s: %s\n', s, id, getReport(ME,'extended','hyperlinks','off')); end
    fprintf('[%s %s %.1f min]\n', s, id, toc(t)/60);
  end
  groups = CoupletRays(char(s));
  for k = 1:numel(groups)
    names = unique([{groups(k).computedName}, {groups(k).members.name}], 'stable');
    for m = 1:numel(names)
      [~, stem] = fileparts(names{m});
      if ~isfile(fullfile(root, s, '_logs', [stem '_raw.mat'])), continue; end
      t = tic; try r = BuildCouplet(char(s), k, names{m}, 'FromRaw');
        if isfield(r,'status'), fprintf('-> %s\n', r.status); end
      catch ME, fprintf('FAILED %s group %d %s: %s\n', s, k, names{m}, getReport(ME,'extended','hyperlinks','off')); end
      fprintf('[%s group %d %s %.1f min]\n', s, k, names{m}, toc(t)/60);
    end
  end
end
end
