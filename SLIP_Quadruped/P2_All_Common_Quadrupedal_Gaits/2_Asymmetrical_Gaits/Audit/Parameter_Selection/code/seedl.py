import pickle
from grid import *
R_=pickle.load(open('scan.pkl','rb')); SE_=pickle.load(open('seeds.pkl','rb')); n0={k:len(v) for k,v in SE_.items()}
for r in R_:
    p=np.array(r['p'],float); n=r['path'].split('/')[-1]; D=r['D']; Z=r['Z']
    if not(p[3]!=1 and p[4]==0 and p[5]==.5 and p[6]==1 and np.isfinite(p[2])): continue
    s=np.minimum(D[:,10],1-D[:,10])
    if r['pat']=='H' and 'HG' in n:
        a=np.array([np.linalg.norm(asym(Z[:22,j],'H')) for j in range(Z.shape[1])]); k=np.where((s<.05)&(a>.03)&(a<.3)&(D[:,3]>1.5)&(D[:,1]<1e-6))[0]
        if len(k): j=k[np.argmin(abs(a[k]-.1))]; SE_['HG'].append((p,Z[:22,j].copy())); print(r['path'].split('S2_')[-1],p[:4],round(D[j,3],2),round(s[j],3))
print(n0,{k:len(v) for k,v in SE_.items()}); pickle.dump(SE_,open('seeds.pkl','wb'))
