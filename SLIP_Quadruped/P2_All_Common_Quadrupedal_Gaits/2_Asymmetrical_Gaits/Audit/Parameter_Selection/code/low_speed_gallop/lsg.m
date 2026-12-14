A='P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/Audit/Parameter_Selection/low_speed_gallop_orbits.mat';
D=load(A); fn=fieldnames(D);
for k=1:numel(fn)
  R=D.(fn{k}); n=size(R,2); r=zeros(1,n); lab=strings(1,n);
  for j=1:n
    r(j)=norm(Quadrupedal_ZeroFun_v2(R(1:22,j),R(23:29,j),'skipSolve'),inf);
    try, g=Gait_Identification(R(:,j)); if iscell(g), g=g{1}; end; lab(j)=string(g); catch e, lab(j)="err "+e.message; end
  end
  a=ContactAdmissibility(R); v=a.meanSpeed; both=a.push&a.retract;
  fprintf('%s: %d columns, residual max %.2g, mean speed %.3f..%.3f, push %d (v %.3f..%.3f), push and retract %d (v %.3f..%.3f)\n',fn{k},n,max(r),min(v),max(v),sum(a.push),min([v(a.push) NaN]),max([v(a.push) NaN]),sum(both),min([v(both) NaN]),max([v(both) NaN]));
  [u,~,i]=unique(lab); for q=1:numel(u), fprintf('    %s: %d\n',u(q),sum(i==q)); end
end
% hanging point: HG2_L at (10,20,2,1)
H=load('P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/C2/C2_HG2_L_10_20_2.mat'); H=H.results;
f=FloquetAnalysis_Quadruped_v2(H,1:12,[],struct('Verbose',false,'LogFile',[tempname '.log'])); a=ContactAdmissibility(H(:,1:12));
for b=1:numel(f.bifurcations), B=f.bifurcations(b); fprintf('HG2_L: %s at columns %d-%d, mean speed %.4f..%.4f\n',B.type,B.columns(1),B.columns(2),a.meanSpeed(B.columns(1)),a.meanSpeed(B.columns(2))); end
