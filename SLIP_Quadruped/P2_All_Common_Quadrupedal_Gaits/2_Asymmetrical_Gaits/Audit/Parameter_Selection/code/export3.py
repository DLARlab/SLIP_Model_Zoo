import warnings; warnings.filterwarnings('ignore')
from tree import *
from scipy.io import savemat
p=np.array([10,20,.85,.65,0,.5,1],float); Cs=pickle.load(open('c1seeds.pkl','rb'))
def toapex(z,q,kind):
    o=traj(z,q,0.004); T=z[21]; dy=o[:,4]; t=o[:,0]; E=z[13:21]%T; c=[]
    for k in range(len(t)-1):
        if dy[k]>0>=dy[k+1] and t[k+1]>t[k]: 
            d=min(abs((t[k]-x+T/2)%T-T/2) for x in E)/T; c.append((o[k,3],k,d))
    for y,k,d in sorted(c,reverse=True):
        a=dy[k]/(dy[k]-dy[k+1]); s=o[k,1:15]+a*(o[k+1,1:15]-o[k,1:15]); tau=t[k]+a*(t[k+1]-t[k])
        zn=unwrap(np.r_[s[1:],(E-tau)%T,T],kind); zn[2]=0.; zz,e=solve(zn,p,kind,it=15)
        if e<2e-9 and abs(zz[21]-T)<1e-3: return zz
    return None
def pack(L,kind,vlo,vhi,n):
    L=[x for x in L if vlo<S(*x)[1][1]<vhi]; idx=np.unique(np.linspace(0,len(L)-1,min(n,len(L))).astype(int)); C=[]
    for i in idx:
        z=toapex(*L[i],kind)
        if z is not None: z=z.copy(); z[13:21]%=z[21]; C.append(np.r_[z,p])
    print(len(idx),len(C)); return np.array(C).T
out={}
z=bound('BE',p,Cs); b=[trace(z,p,'B',up=(1,s),vmax=6.8,nmax=400,dsmax=.02)[0] for s in(1,-1)]; L=b[1][::-1]+b[0][1:]; L=[x for x in L if sep(x[0])>.03]; out['C1BEx']=pack(L,'B',4.9,6.6,60)
savemat('cand2.mat',out); print({k:v.shape for k,v in out.items()})
