L=load([getenv('SCR') '/s80/raw_C2_BG_H.mat']); R=PoincareSectionRegulation(L.results); P=R(23:29,1);
M=load([getenv('SCR') '/s80/raw_FG_H_574.mat']); Q=PoincareSectionRegulation(M.results);
for j=[350 354 360 362 363 364 614 615 756], test(R(1:22,j),R(1:22,j+1)-R(1:22,j-1),P,sprintf('loop %d',j)); end
test(Q(1:22,574),Q(1:22,574)-Q(1:22,573),P,'FG3 574'); test(Q(1:22,576-0*1-1),Q(1:22,575)-Q(1:22,574),P,'FG3 575');
function test(x0,t,P,name)
 x=x0; t=t/norm(t); f=Quadrupedal_ZeroFun_v2(x,P,'skipSolve'); s=sprintf('%.2g',max(abs(f(:))));
 for k=1:6
  J=zeros(22); for c=1:22, h=1e-6; X=x; X(c)=X(c)+h; a=Quadrupedal_ZeroFun_v2(X,P,'skipSolve'); X(c)=X(c)-2*h; b=Quadrupedal_ZeroFun_v2(X,P,'skipSolve'); J(:,c)=(a(:)-b(:))/(2*h); end
  f=Quadrupedal_ZeroFun_v2(x,P,'skipSolve'); d=-[J;t.']\[f(:);0]; x=x+d; f=Quadrupedal_ZeroFun_v2(x,P,'skipSolve'); s=[s sprintf(' -> %.2g',max(abs(f(:))))]; 
  if max(abs(f(:)))<1e-12, break; end
 end
 fprintf('%-9s %s | moved %.2g | sv %s\n',name,s,norm(x-x0),mat2str(svd([J;t.']).',2)); 
end
