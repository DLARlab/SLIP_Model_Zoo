from lib import *
from tree import lam,nullv
from rep import ld
for b,kind,i in(('C2_BG2','B',None),('C2_FG2','F',0),('C2_HG2_L','H',1)):
    R_=ld('old',b); T=[]
    for j in range(R_.shape[1]):
        z,p=R_[:22,j],R_[22:,j]; v=S(z,p)[1][1]
        if v<1.2: T.append((j,v,*lam(z,p)))
    T=np.array(T); print('##',b,R_.shape[1],'columns below 1.2:',len(T),'lowest v %.3f'%T[:,1].min())
    for c in (2,3):
        f=T[:,c]-1; k=np.where((f[:-1]*f[1:]<0)&(np.diff(T[:,0])==1))[0]
        print('   ','lam_%s=1 at'%'HF'[c-2],[(int(T[a,0]),round(T[a,1]+(T[a+1,1]-T[a,1])*(-f[a]/(f[a+1]-f[a])),3),round(f[a]+1,3),round(f[a+1]+1,3)) for a in k])
