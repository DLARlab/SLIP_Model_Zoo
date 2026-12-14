function gal3(which)
% scratch daughter search on the gallop loop / GN2 at ll 0.70
S='/private/tmp/claude-501/-Users-nanyoujiayu-Documents-GitHub-SLIP-Model-Zoo-SLIP-Quadruped/142b30de-bf5e-4164-bdd1-20a9de036ab7/scratchpad/';
G='/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped/P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/10_20_0p85_ll0p7/';
fl=[S 'gal/br/C2/C2_GE2_scratch.mat']; fg=[S 'gal/br/C2/C2_GG2_H_scratch.mat'];
if ~isfile(fl) || ~isfile(fg)
  r=load([S 'gal/raw_loop.mat']); results=r.res(:,11:381); results=PoincareSectionRegulation(results); save(fl,'results');
  r=load([S 'gal/raw_gn2.mat']); y=load([G 'C2/_Rays/GN2_10_20_0p85_ll0p7.mat']);
  results=[y.results(:,1:19), r.res]; results=PoincareSectionRegulation(results); save(fg,'results');
end
known={[G 'C0'],[G 'C1'],[G 'C2'],[S 'gal/br/C2']};
o=struct('RequireRetraction',false,'Radius',0.02);
if strcmp(which,'loop'), f=fl; out=[S 'gal/outL/C2']; else, f=fg; out=[S 'gal/outG/C2']; end
[edges,info]=BranchDaughters_Quadruped_v2(f,known,out,o);
disp(edges(:,{'parent_columns','daughter','energy','status','evidence'}));
save([out '/edges.mat'],'edges','info');
end
