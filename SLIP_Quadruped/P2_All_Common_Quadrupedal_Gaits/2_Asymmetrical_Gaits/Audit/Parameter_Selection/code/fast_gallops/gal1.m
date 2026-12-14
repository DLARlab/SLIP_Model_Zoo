function gal1(which)
% trace the loop / GN2 at ll 0.70 with the repository's continuation
S='/private/tmp/claude-501/-Users-nanyoujiayu-Documents-GitHub-SLIP-Model-Zoo-SLIP-Quadruped/142b30de-bf5e-4164-bdd1-20a9de036ab7/scratchpad/';
G='/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped/P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/';
solver=optimset('Algorithm','levenberg-marquardt','Display','off','TolFun',1e-12,'TolX',1e-12,'MaxIter',400,'MaxFunEvals',20000);
lf=tempname; mkdir(lf); c=onCleanup(@() rmdir(lf,'s'));
ro=struct('PreserveSeedOrder',true,'DirectionCount',1,'MaxIterationsPerDirection',60,'ResetFigureOnStart',false,'ClearCommandWindow',false,'IlluSols',false,'DisplayCommandStatus',false,'DirectionPauseSeconds',0,'FailurePauseSeconds',0,'RadiusReductionPauseSeconds',0,'SaveTempSol',false,'LogFolder',lf,'AdmissibilityPreset','search','RequireRetraction',false,'AllowNegativeSpeed',false,'CoupletChangeGraceSteps',60);
P=[10;20;0.85;0.70;0;0.5;1];
if strcmp(which,'gn2')
  r=load([G '10_20_0p85_ll0p7/C2/_Rays/GN2_10_20_0p85_ll0p7.mat']); R=r.results; k=20; disp(r.ray)
else
  d=load([S 'gal/gal70.mat']); R=d.loop; k=round(size(R,2)/2);
  [X,i]=SolvePeriodicOrbit_Quadruped_v2(R(1:22,k),P,solver); disp(i); R(1:22,k)=X; 
end
a=ContactAdmissibility(R(:,k)); fprintf('seed col %d of %d speed %.5f push %d retract %d\n',k,size(R,2),a.meanSpeed,a.push,a.retract);
sd=struct('X',R(1:22,k),'Para',P,'results',R,'index',k); X2=SeedAtRadius_Quadruped_v2(sd,0.05,solver);
res=[[R(1:22,k);P],[X2;P]];
[~,l]=Gait_Identification(res); disp(string(l));
for n=1:40
  t0=tic; [pc,fl]=NumericalContinuation1D_Quadruped_v2(res(1:22,end-1),res(1:22,end),P,0.05,solver,ro);
  res=[res(:,1:end-2),pc]; a=ContactAdmissibility(res(:,end)); s=split1(res(:,end));
  fprintf('%d cols | v %.5f E %.4f T %.5f | hind %.4f fore %.4f gap %.4f | apex y %.3f | %s | %.0f s\n',size(res,2),a.meanSpeed,a.energy,res(22,end),s,res(2,end),fl,toc(t0));
  save([S 'gal/raw_' which '.mat'],'res');
  if fl~="Maximum iteration count reached.", break; end
  if ~strcmp(which,'gn2') && size(res,2)>120
    sg=OrbitSignature(res); d=vecnorm(sg-sg(:,11)); q=find(d(62:end-1)<d(61:end-2)&d(62:end-1)<d(63:end)&d(62:end-1)<0.1,1)+61; if ~isempty(q), fprintf('closed at %d distance %.4f\n',q,d(q)); break; end
  end
end
a=ContactAdmissibility(res); fprintf('%d columns, pulling %d, non-retracting %d, speed %.4f..%.4f\n',size(res,2),nnz(~a.push),nnz(~a.retract),min(a.meanSpeed),max(a.meanSpeed));
[ls,l]=Gait_Identification(res); disp(string(l)); try, tabulate(string(ls)); catch, end
end
function s=split1(R)
p=R(22); t=mod(R(14:21),p); m=@(g) t(2*g-1)+mod(t(2*g)-t(2*g-1),p)/2; w=@(x) x-round(x);
h=exp(2i*pi*m(1)/p)+exp(2i*pi*m(3)/p); f=exp(2i*pi*m(2)/p)+exp(2i*pi*m(4)/p);
s=[w((m(3)-m(1))/p) w((m(4)-m(2))/p) angle(f/h)/(2*pi)];
end
