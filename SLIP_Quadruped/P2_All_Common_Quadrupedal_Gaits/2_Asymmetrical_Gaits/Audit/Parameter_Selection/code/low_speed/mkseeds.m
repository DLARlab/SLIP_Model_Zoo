% add the slow half-bounds to the candidate files: their retracting arcs, every second orbit
A='P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/Audit/Parameter_Selection/candidate_orbits_10_20_0p85_ll';
s={'65','70'}; n={'0p65','0p7'};
for k=1:2
  f=[A n{k} '.mat']; old=load(f); D=load(['/private/tmp/claude-501/-Users-nanyoujiayu-Documents-GitHub-SLIP-Model-Zoo-SLIP-Quadruped/142b30de-bf5e-4164-bdd1-20a9de036ab7/scratchpad/low/code/seeds_' s{k} '.mat']); names={'FG2_low','HG2_loop'}; out={'FG2_slow','HG2_slow'}; new=struct();
  for j=1:2
    if ~isfield(D,names{j}), continue, end
    R=D.(names{j}); a=ContactAdmissibility(R); ok=a.retract&a.push; i=find(ok); 
    fprintf('%s %s: whole v %.4f..%.4f | retracting cols %d-%d (%d, one piece %d) v %.4f..%.4f E %.4f..%.4f T %.4f..%.4f\n',n{k},out{j},min(a.meanSpeed),max(a.meanSpeed),i(1),i(end),numel(i),all(diff(i)==1),min(a.meanSpeed(ok)),max(a.meanSpeed(ok)),min(a.energy(ok)),max(a.energy(ok)),min(R(22,ok)),max(R(22,ok)));
    R=R(:,i(1:2:end)); r=0; for c=1:size(R,2), q=Quadrupedal_ZeroFun_v2(R(1:22,c),R(23:29,c),'skipSolve'); r=max(r,norm(q(:),inf)); end
    fprintf('   %d orbits stored, residual at most %.1e\n',size(R,2),r); new.(out{j})=R;
  end
  save(f,'-struct','new','-append'); now=load(f); for q=fieldnames(old).', if ~isfield(new,q{1}), assert(isequaln(old.(q{1}),now.(q{1})),q{1}); end, end
  disp(fieldnames(now).')
end
