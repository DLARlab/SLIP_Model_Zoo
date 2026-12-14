repo='/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped';
for d={'1_Dynamic_Frameworks','2_Graphical_User_Interface','3_Numerical_Search','4_Solution_Management'}
  if isfolder(fullfile(repo,d{1})), addpath(genpath(fullfile(repo,d{1}))); end
end
S=load('../w/cand.mat'); fn={'PK1','BG2','HG2','FG3','C1BG','C1BE'};
for k=1:numel(fn)
  R=S.(fn{k}); N=size(R,2); r=nan(1,N);
  for j=1:N
    try, r(j)=max(abs(Quadrupedal_ZeroFun_v2(R(1:13,j),R(14:22,j),R(23:29,j),'skipSolve'))); catch e, if j==1, disp(e.message); end, end
  end
  a=ContactAdmissibility(R); lab=strings(1,N);
  for j=1:N, [~,ab]=Gait_Identification(R(:,j)); lab(j)=ab; end
  [u,~,ic]=unique(lab); c=accumarray(ic,1);
  fprintf('%s N=%d residual median %.1e max %.1e | pull %d, not retracting %d (speeds %.3f..%.3f), backward %d | v %.3f..%.3f | labels %s\n',fn{k},N,median(r),max(r),sum(~a.push),sum(~a.retract),min([a.meanSpeed(~a.retract) NaN]),max([a.meanSpeed(~a.retract) NaN]),sum(~a.forward),min(a.meanSpeed),max(a.meanSpeed),strjoin(u+":"+string(c'),' '));
end
opt=struct('Verbose',false,'LogFile',fullfile(pwd,'f.log'));
% Floquet along BG2 (columns around the two crossings) and PK1 around A
a=ContactAdmissibility(S.BG2); v=a.meanSpeed; i1=find(v>2.9&v<4.3);
a2=ContactAdmissibility(S.PK1); w=a2.meanSpeed; i2=find(w>4.6&w<5.2);
for q={ {S.BG2,i1,'BG2',v},{S.PK1,i2,'PK1',w} }
  Rr=q{1}{1}; ix=q{1}{2}; vv=q{1}{4};
  [f,~,~]=FloquetAnalysis_Quadruped_v2(Rr,ix,[],opt); fprintf('%s: %d of %d columns accepted\n',q{1}{3},sum(f.accepted),numel(ix));
  for b=1:numel(f.bifurcations), B=f.bifurcations(b); fprintf('   %s at columns %d-%d, mean speed %.4f..%.4f\n',B.type,B.columns(1),B.columns(2),vv(B.columns(1)),vv(B.columns(2))); end
end
