G='P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/10_20_1_ll0p8/C2/'; A=load([G 'C2_HG0_L_10_20_1_ll0p8.mat']); B=load([G 'C2_HG2_H_10_20_1_ll0p8.mat']); P=A.results(23:29,1);
for k=1:2, q=load([getenv('SCR') '/s80/hgjoin' num2str(k) '.mat']); a=ContactAdmissibility(q.R); r=zeros(1,size(q.R,2)); for j=1:numel(r), f=Quadrupedal_ZeroFun_v2(q.R(1:22,j),P,'skipSolve'); r(j)=max(abs(f(:))); end
 i=find(~a.push); fprintf('run %d: pulling columns %d (%d to %d of %d), speed %.4f to %.4f, E %.4f to %.4f, lowest leg force %.4g (largest leg force in the same orbits about the leg load), residual max %.2g\n',k,numel(i),i(1),i(end),numel(r),min(a.meanSpeed(i)),max(a.meanSpeed(i)),min(a.energy(i)),max(a.energy(i)),min(a.minLegForce(i)),max(r));
 fprintf('  speed at the ends of the pulling stretch %.4f %.4f; retracting columns in it: %d\n',a.meanSpeed(i(1)),a.meanSpeed(i(end)),nnz(a.retract(i))); end
a=ContactAdmissibility(A.results); fprintf('HG2_L lowest speed %.4f, end %.4f\n',min(a.meanSpeed),a.meanSpeed(end));
q=load([getenv('SCR') '/s80/hgjoin1.mat']); R=q.R; [~,lab]=Gait_Identification(R); disp(lab)
% solve HG2_H's column nearest to the last one at the same speed, and compare orbits
t=R(1:22,end); H=B.results; [~,j]=min(vecnorm(H(1:13,:)-t(1:13))); fprintf('nearest HG2_H column %d of %d, state distance %.4g\n',j,size(H,2),norm(H(1:13,j)-t(1:13)));
w=@(s)[t(1:13)]; C=H(1:13,:); best=inf; for j=1:size(C,2)-1, d=C(:,j+1)-C(:,j); s=min(max(dot(t(1:13)-C(:,j),d)/dot(d,d),0),1); best=min(best,norm(t(1:13)-C(:,j)-s*d)); end; fprintf('distance to the piecewise linear HG2_H branch %.3g\n',best);
