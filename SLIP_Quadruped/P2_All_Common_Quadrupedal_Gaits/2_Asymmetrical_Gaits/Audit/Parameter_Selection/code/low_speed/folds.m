G='P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/';
for q={'10_20_0p85_ll0p65/C2/%s/C2_HG1_S_10_20_0p85_ll0p65','10_20_0p85_ll0p65/C2/%s/C2_FG2_S_10_20_0p85_ll0p65','10_20_0p85_ll0p7/C2/%s/C2_FG2_S_10_20_0p85_ll0p7'}
  D=load([G sprintf(q{1},'.') '.mat']); F=load([G sprintf(q{1},'_Floquet') '_floquet.mat']); F=F.floquet_results; a=ContactAdmissibility(D.results); E=a.energy; v=a.meanSpeed;
  ex=find(diff(sign(diff(E)))~=0)+1; ex=ex(a.retract(ex)); fprintf('%s\n  energy extrema (retracting) at columns %s, speeds %s\n',q{1},mat2str(ex),mat2str(v(ex),5));
  ac=find(F.accepted); d=NaN(size(ac)); for k=1:numel(ac), l=F.multipliers(:,ac(k)); [~,o]=sort(abs(l-1)); l(o(1))=[]; d(k)=real(prod(1-l)); end
  z=find(d(1:end-1).*d(2:end)<0); for k=z(:).', fprintf('  odd number of +1 between columns %d and %d, speed %.4f\n',F.indices(ac(k)),F.indices(ac(k+1)),v(F.indices(ac(k)))); end
end
