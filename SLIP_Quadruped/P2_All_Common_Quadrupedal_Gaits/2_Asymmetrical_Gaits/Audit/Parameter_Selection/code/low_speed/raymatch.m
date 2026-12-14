function raymatch(setName)
% smallest signature distance of every stored ray to the polylines of the separate slow branches (also with legs relabelled / mirrored)
p=TreeParameterSet(setName); sep=strings(0); sg={};
for b=p.separate, q=dir(fullfile(p.folder,'C2',sprintf('C2_%sG*_S_*.mat',extractBetween(b.id,4,4)))); f=fullfile(q.folder,q.name); D=load(f,'results'); sep(end+1)=b.id; sg{end+1}=OrbitSignature(D.results); end %#ok<AGROW>
R=[dir(fullfile(p.folder,'C0','_Rays','*.mat'));dir(fullfile(p.folder,'C1','_Rays','*.mat'));dir(fullfile(p.folder,'C2','_Rays','*.mat'))];
best=Inf(numel(R),numel(sep));
for i=1:numel(R)
  D=load(fullfile(R(i).folder,R(i).name)); if ~isfield(D,'results'), continue, end
  X=D.results(:,max(1,round(linspace(1,size(D.results,2),min(60,size(D.results,2))))));
  V={X,swapPair(X,'H'),swapPair(X,'F'),swapPair(swapPair(X,'H'),'F')}; V=[V,cellfun(@MirrorOrbit,V,'UniformOutput',false)];
  for v=1:8, s=OrbitSignature(V{v}); for k=1:numel(sep), best(i,k)=min(best(i,k),pd(s,sg{k})); end, end
end
[~,o]=sort(min(best,[],2)); fprintf('%s: %d rays\n',setName,numel(R));
for i=o(1:min(8,end)).', fprintf('  %-45s %s\n',R(i).name,mat2str(best(i,:),3)); end
end
function d=pd(s,c)
d=Inf; a=c(:,1:end-1); u=diff(c,1,2); L=sum(u.^2); 
for j=1:size(s,2), if any(~isfinite(s(:,j))), continue, end
 t=min(max(sum((s(:,j)-a).*u)./L,0),1); d=min(d,min(vecnorm(s(:,j)-a-u.*t))); end
end
function X=swapPair(X,w)
if w=='H', r={[14 15],[18 19]; [6 7],[10 11]}; else, r={[16 17],[20 21]; [8 9],[12 13]}; end
for k=1:2, t=X(r{k,1},:); X(r{k,1},:)=X(r{k,2},:); X(r{k,2},:)=t; end
end
