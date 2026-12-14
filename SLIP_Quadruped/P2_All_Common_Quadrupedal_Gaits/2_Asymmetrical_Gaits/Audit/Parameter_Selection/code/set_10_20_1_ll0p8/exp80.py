"""seed orbits at (10,20,1,.8) for BuildC0C1 / BuildC2"""
import sys,pickle; from tree import *; from pip import odd; from scipy.io import savemat
p=np.array([10,20,1.,.8,0,.5,1.]); Cs=pickle.load(open('c1seeds.pkl','rb'))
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
def pack(L,kind,vlo=-1,vhi=99,n=10**6):
    L=[x for x in L if vlo<S(*x)[1][1]<vhi]; idx=np.unique(np.linspace(0,len(L)-1,min(n,len(L))).astype(int)); C=[]
    for i in idx:
        z=toapex(*L[i],kind)
        if z is not None: z=z.copy(); z[13:21]%=z[21]; C.append(np.r_[z,p])
    print('   packed',len(idx),len(C)); return np.array(C).T
def pipo(h):
    l=p[3]; kt=4*p[0]; w=np.sqrt(kt); vtd=np.sqrt(2*(h-l)); A_=np.hypot(1/kt,vtd/w); ts=2*(np.pi-np.arctan2(vtd/w,1/kt))/w
    z=np.zeros(22); z[1]=h; z[13:21:2]=vtd; z[14:21:2]=vtd+ts; z[21]=2*vtd+ts; return solve(z,p,'PK')
out={}; D=[]; Z=[]
for h in np.linspace(.802,1.0,199):
    z,n=pipo(h)
    if n<1e-8: O,_=odd(mono(z,p)); D.append(np.linalg.det(np.eye(5)-O)); Z.append(z)
D=np.array(D); ks=np.where(D[:-1]*D[1:]<0)[0]; print('PIP forward-mode +1 at apex height',[round(float(Z[k][1]+(Z[k+1][1]-Z[k][1])*D[k]/(D[k]-D[k+1])),4) for k in ks],flush=True)
for k in ks:
    z=Z[k]; O,_=odd(mono(z,p)); ev,V=np.linalg.eig(O); i=np.argmin(abs(ev-1)); v=np.real(V[:,i]); n_=np.zeros(22); n_[0]=v[0];n_[[5,7,9,11]]=v[3];n_[[6,8,10,12]]=v[4]; n_/=np.linalg.norm(n_); n_*=np.sign(n_[0])
    zz,e=solve(z+.15*n_,p,'PK',tg=n_,z0=z+.15*n_)
    if e>1e-8: print('  switch failed',e); continue
    L,w=trace(zz,p,'PK',up=(1,1),vmax=9,nmax=600); st=np.array([S(a,b)[1] for a,b in L]); v=st[:,1]; lf=np.array([lam(a,b) for a,b in L]); T_=np.c_[v,lf]
    print('  from height %.4f: %s n%d v %.3f->%.3f minF %.1e max dalpha %.3f lamH=1 at %s'%(z[1],w,len(L),v[0],v[-1],st[:,0].min(),st[:,2:6].max(),zc(T_,lf[:,0]-1)),flush=True)
    if st[:,2:6].max()<0 and 'PK1' not in out: out['PK1']=pack(L,'PK',n=140)
z=get('B2',p,'B'); Ld,wd=trace(z,p,'B',up=(1,-1)); Lu,wu=trace(z,p,'B',up=(1,1),vmax=6,nmax=500); L=Ld[::-1]+Lu[1:]; print('BG2 low end',wd,info(*Ld[-1])); out['BG2_low']=pack(L,'B',n=180)
Lu,wu=trace(z,p,'B',up=(1,1),vmax=4.4,nmax=500,dsmax=.02); L=trace(z,p,'B',up=(1,-1),vmax=4.4,vmin=2.5,nmax=500,dsmax=.02)[0][::-1]+Lu[1:]; out['BG2_crossings']=pack(L,'B',2.6,4.1,40)
z=bound('BG',p,Cs); b=[trace(z,p,'B',up=(1,s),vmax=6.2,nmax=400,dsmax=.02)[0] for s in(1,-1)]; L=b[1][::-1]+b[0][1:]; L=[x for x in L if sep(x[0])>.03]; out['C1_BG_crossings']=pack(L,'B',4.1,5.8,60)
z=bound('BE',p,Cs); b=[trace(z,p,'B',up=(1,s),vmax=6.8,nmax=400,dsmax=.02)[0] for s in(1,-1)]; L=b[1][::-1]+b[0][1:]; L=[x for x in L if sep(x[0])>.03]; out['C1_BE_crossings']=pack(L,'B',4.8,6.4,60)
savemat('cand80.mat',out); print({k:v.shape for k,v in out.items()})
