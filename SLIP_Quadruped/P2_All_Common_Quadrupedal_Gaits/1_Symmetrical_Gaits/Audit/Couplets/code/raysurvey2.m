function raysurvey2()
sets = ["10_20_2","10_20_1_ll0p8","10_20_0p85_ll0p7","10_20_0p85_ll0p65"];
root = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits';
first = true;
for s = sets
  for c = ["C0","C1"]
    d = dir(fullfile(root, s, c, '_Rays', 'A*.mat'));
    for k = 1:numel(d)
      f = fullfile(d(k).folder, d(k).name);
      v = load(f);
      if first, disp(v.continuationInfo); first = false; end
      ci = v.continuationInfo; fl = '';
      if isfield(ci,'flags'), fl = strjoin(string(ci.flags), ' / '); elseif isfield(ci,'flag'), fl = string(ci.flag); end
      R = v.results; P = R(23:29,1);
      [~,~,~,~,inf1] = Gait_Identification(R(:,end));
      ca = ContactAdmissibility(R(:,end));
      fprintf('%s %-34s | end y %.4g dy %.3g E-ll %.3g T %.4g duty %s | %s\n', s, d(k).name, R(2,end), R(3,end), ca.energy - P(4), R(22,end), mat2str(inf1.duty', 3), fl);
    end
  end
end
end
