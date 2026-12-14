G='P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/10_20_1_ll0p8/C2/'; A=load([G 'C2_HG0_L_10_20_1_ll0p8.mat']); B=load([G 'C2_HG2_H_10_20_1_ll0p8.mat']); L=A.results; H=B.results; P=L(23:29,1);
o=optimset('Algorithm','levenberg-marquardt','Display','off','TolFun',1e-12,'TolX',1e-12,'MaxIter',400,'MaxFunEvals',20000);
d=[tempname]; mkdir(d);
ro=struct('PreserveSeedOrder',true,'DirectionCount',1,'MaxIterationsPerDirection',60,'ResetFigureOnStart',false,'ClearCommandWindow',false,'IlluSols',false,'DisplayCommandStatus',false,'DirectionPauseSeconds',0,'FailurePauseSeconds',0,'RadiusReductionPauseSeconds',0,'SaveTempSol',false,'LogFolder',d,'CoupletChangeGraceSteps',60,'AllowTension',true,'RequireRetraction',false);
aL=ContactAdmissibility(L); aH=ContactAdmissibility(H); fprintf('HG2_L ends at speed %.4f E %.4f T %.4f; HG2_H ends at %.4f E %.4f T %.4f\n',aL.meanSpeed(end),aL.energy(end),L(22,end),aH.meanSpeed(end),aH.energy(end),H(22,end));
for pass=1:2
 if pass==1, R=L; Q=H; nm='from HG2_L'; else, R=H; Q=L; nm='from HG2_H'; end
 sQ=inv1(Q); R=R(:,max(1,end-1):end); 
 for k=1:12
  [p,flag]=NumericalContinuation1D_Quadruped_v2(R(1:22,end-1),R(1:22,end),P,0.05,o,ro); R=[R(:,1:end-2) p]; a=ContactAdmissibility(R(:,end)); s=inv1(R(:,end)); D=min(vecnorm(sQ-s)); 
  fprintf('%s %d cols speed %.4f E %.4f T %.4f minForce %.4g hind split %.3f fore split %.5f distance to the other %.4f | %s\n',nm,size(R,2),a.meanSpeed,a.energy,R(22,end),a.minLegForce,s(5),s(6),D,flag);
  if D<0.02 || ~contains(flag,'Maximum'), break; end
 end
 save([getenv('SCR') '/s80/hgjoin' num2str(pass) '.mat'],'R');
 all=inv1(R); dd=arrayfun(@(j)min(vecnorm(sQ-all(:,j))),1:size(all,2)); [m,i]=min(dd); fprintf('%s: closest %.5f at column %d\n',nm,m,i);
end
function s=inv1(R)
 a=ContactAdmissibility(R); T=R(22,:); w=@(x)abs(x-round(x)); s=[a.meanSpeed;a.energy;T;R(2,:);w((R(14,:)-R(18,:))./T);w((R(16,:)-R(20,:))./T)];
end
