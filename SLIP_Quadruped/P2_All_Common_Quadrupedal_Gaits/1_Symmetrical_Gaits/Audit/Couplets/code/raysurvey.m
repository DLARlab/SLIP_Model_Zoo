function raysurvey()
sets = ["10_20_2","10_20_1_ll0p8","10_20_0p85_ll0p7","10_20_0p85_ll0p65"];
root = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits';
first = true;
for s = sets
  for c = ["C0","C1"]
    d = dir(fullfile(root, s, c, '_Rays', 'A*.mat'));
    for k = 1:numel(d)
      f = fullfile(d(k).folder, d(k).name);
      v = load(f);
      if first
        disp(fieldnames(v)'); if isfield(v,'ray'), disp(v.ray); end
        first = false;
      end
      R = v.results;
      ca = ContactAdmissibility(R);
      T = R(22,:); tm = mod(R(14:21,:), T);
      mid = @(l) tm(2*l-1,:) + mod(tm(2*l,:)-tm(2*l-1,:),T)/2;
      hs = mod((mid(3)-mid(1))./T + 0.5, 1) - 0.5;
      fs = mod((mid(4)-mid(2))./T + 0.5, 1) - 0.5;
      lab1 = Gait_Identification(R(:,1)); labN = Gait_Identification(R(:,end));
      par = ''; num = NaN; sym = '';
      if isfield(v,'ray'), par = v.ray.parent; num = v.ray.number; sym = v.ray.symmetry; end
      fprintf('%s %s %-28s n=%3d par=%s #%g sym=%s | spd %.4g..%.4g | E %.4g..%.4g | hs %.3g->%.3g fs %.3g->%.3g | %s -> %s\n', ...
        s, c, d(k).name, size(R,2), par, num, sym, ca.meanSpeed(1), ca.meanSpeed(end), ca.energy(1), ca.energy(end), ...
        hs(1), hs(end), fs(1), fs(end), char(string(lab1)), char(string(labN)));
    end
  end
end
end
