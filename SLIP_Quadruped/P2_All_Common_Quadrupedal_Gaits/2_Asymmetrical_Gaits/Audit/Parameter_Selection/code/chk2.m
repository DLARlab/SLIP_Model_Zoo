repo='/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped';
for d={'1_Dynamic_Frameworks','3_Numerical_Search','4_Solution_Management'}, addpath(genpath(fullfile(repo,d{1}))); end
S=load('../w/cand2.mat'); opt=struct('Verbose',false,'LogFile',fullfile(pwd,'f.log')); fn=fieldnames(S);
for k=1:numel(fn)
  R=S.(fn{k}); a=ContactAdmissibility(R); v=a.meanSpeed; [f,~,~]=FloquetAnalysis_Quadruped_v2(R,1:size(R,2),[],opt);
  fprintf('%s: v %.3f..%.3f, %d of %d columns accepted, pull %d, not retracting %d\n',fn{k},min(v),max(v),sum(f.accepted),size(R,2),sum(~a.push),sum(~a.retract));
  for b=1:numel(f.bifurcations), B=f.bifurcations(b); fprintf('   %s at columns %d-%d, mean speed %.4f..%.4f\n',B.type,B.columns(1),B.columns(2),v(B.columns(1)),v(B.columns(2))); end
end
