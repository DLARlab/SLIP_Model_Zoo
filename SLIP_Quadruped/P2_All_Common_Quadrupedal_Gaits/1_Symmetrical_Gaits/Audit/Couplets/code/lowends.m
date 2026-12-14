function lowends()
sets = ["10_20_2","10_20_1_ll0p8","10_20_0p85_ll0p7","10_20_0p85_ll0p65"];
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits';
for s = sets
  for b = ["PC","TL"]
    v = load(fullfile(root, s, 'S1', b + "_" + s + ".mat"));
    R = v.results; n = size(R,2);
    for j = [1 2 3 n]
      [~,~,~,~,in] = Gait_Identification(R(:,j));
      ca = ContactAdmissibility(R(:,j));
      fprintf('%s %s col %4d/%d | v %.5g E %.5g T %.5g y %.4g | q %.4g duty %s | %s | %s\n', s, b, j, n, ca.meanSpeed, ca.energy, R(22,j), R(2,j), in.lateralPhase, mat2str(in.duty',3), char(string(v.labels(j))), in.footfallSequence);
    end
    disp(v.flags)
  end
end
end
