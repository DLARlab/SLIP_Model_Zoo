import warnings; warnings.filterwarnings('ignore')
from tree import *
from pip import odd
from scipy.io import savemat
par=(10,20,.85,.65,0,.5,1); p=np.array(par,float)
def toapex(z,q,kind):
    """same orbit, sectioned at its highest apex (dy=0)"""
    o=traj(z,q,0.004); T=z[21]; y=o[:,3]; dy=o[:,4]; k=int(np.argmax(y)); s=o[k,1:15].copy(); tau=o[k,0]
    dd=np.gradient(dy,o[:,0]+1e-12*np.arange(len(dy)))[k]
    zn=np.r_[s[1:],(z[13:21]%T-tau)%T,T]; zn[2]=0.; zn=unwrap(zn,kind); zz,e=solve(zn,p,kind,it=15); return zz,e
def col(z):
    z=z.copy(); T=z[21]; z[13:21]=z[13:21]%T; return np.r_[z,p]
def pack(L,kind,step=1):
    C=[]
    for a,b in L[::step]:
        z,e=toapex(a,b,kind)
        if e<1e-9: C.append(col(z))
    return np.array(C).T
out={}; Cs=pickle.load(open('c1seeds.pkl','rb'))
# PIP -> PK1 -> A
def pipo(h):
    l=p[3]; kt=4*p[0]; w=np.sqrt(kt); vtd=np.sqrt(2*(h-l)); A_=np.hypot(1/kt,vtd/w); ts=2*(np.pi-np.arctan2(vtd/w,1/kt))/w
    z=np.zeros(22); z[1]=h; z[13:21:2]=vtd; z[14:21:2]=vtd+ts; z[21]=2*vtd+ts; return solve(z,p,'PK')
hh=np.linspace(.66,.72,121); D=[]; Z=[]
for h in hh:
    z,n=pipo(h)
    if n<1e-8: O,_=odd(mono(z,p)); D.append(np.linalg.det(np.eye(5)-O)); Z.append(z)
D=np.array(D); ks=np.where(D[:-1]*D[1:]<0)[0]; print('PIP forward-mode +1 at apex height',[round(float(Z[k][1]),4) for k in ks])
for k in ks:
    z=Z[k]; O,_=odd(mono(z,p)); ev,V=np.linalg.eig(O); i=np.argmin(abs(ev-1)); v=np.real(V[:,i]); n_=np.zeros(22); n_[0]=v[0];n_[[5,7,9,11]]=v[3];n_[[6,8,10,12]]=v[4]; n_/=np.linalg.norm(n_); n_*=np.sign(n_[0])
    zz,e=solve(z+.15*n_,p,'PK',tg=n_,z0=z+.15*n_); 
    if e>1e-8: print('  switch failed',e); continue
    L,w=trace(zz,p,'PK',up=(1,1),vmax=9,nmax=600); st=np.array([S(a,b)[1] for a,b in L]); v=st[:,1]; lf=np.array([lam(a,b) for a,b in L]); T_=np.c_[v,lf]
    print('  from height %.4f: %s n%d v %.3f->%.3f minF %.1e max dalpha %.3f lamH=1 at %s'%(z[1],w,len(L),v[0],v[-1],st[:,0].min(),st[:,2:6].max(),zc(T_,lf[:,0]-1)))
    if st[:,2:6].max()<0: out['PK1']=pack(L,'PK',2)
z=get('B2',p,'B'); Ld,wd=trace(z,p,'B',up=(1,-1)); Lu,wu=trace(z,p,'B',up=(1,1),vmax=6,nmax=500); L=Ld[::-1]+Lu[1:]; out['BG2']=pack(L,'B')
M=np.array([lam(a,b) for a,b in L]); XH=crossings(L,M[:,0],'B'); XF=crossings(L,M[:,1],'B')
for nm,(a,b),pr in(('HG2',XH[0],'H'),('FG3',XF[0],'F')):
    n_=nullv(a,b,pr); zz,e=off(a,b,pr,'B',n_,.02); G,w=trace(zz,b,pr,t0=n_); out[nm]=pack(G,pr,2); print(nm,w,info(*G[-1]))
for t in('BG','BE'):
    z=bound(t,p,Cs); a,wa=trace(z,p,'B',up=(1,-1),vmax=9,nmax=250); b,wb=trace(z,p,'B',up=(1,1),vmax=9,nmax=250); out['C1'+t]=pack(a[::-1]+b[1:],'B')
for k,v in out.items(): print(k,v.shape)
savemat('cand.mat',out)
