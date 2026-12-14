"""bounding in place and the end of BG2 on it, along paths from the built sets to (10,20,2,1); legs may pull"""
from lib import *
import pickle
from tree import *
from multiprocessing import Pool
def dn(zn,pp,L):
    st=S(zn,pp)[1]
    if st[1]<0: return 'v=0'
    if st[0]<-1.5: return 'pull>1.5'
def bip(z0,q0,o,nm=700):
    r={}
    for sg in(1,-1):
        def stop(zn,pp,L):
            st=S(zn,pp)[1]
            if st[0]<-.6: return 'minF<-.6'
            if st[6]>4: return 'E>4'
            if min(st[7:15])<1e-3: return 'grazing'
        L2,w=run2(z0,q0,'B',up=(6,sg),ds=.003,nmax=nm,v0=True,stop=stop,dsmax=.03)
        if not L2: r[sg]=(None,w); continue
        T=tab2(L2); r[sg]=(L2,w,T); x=zc(T,T[:,10],1e9,col=1); xT=zc(T,T[:,10],1e9,col=2); xF=zc(T,T[:,10],1e9,col=3); b=T[:,3]>-1e-4
        chg=np.where(b[:-1]!=b[1:])[0]
        o.append('  BIP %s n%d %s | E %.4f->%.4f [%.4f %.4f] T %.3f->%.3f [%.3f %.3f] duty %.2f->%.2f fl %s | pushes %d%% changes at E/T %s | sym +1 at (E,T,minF) %s'%('up' if sg>0 else 'dn',len(L2),w,T[0,1],T[-1,1],T[:,1].min(),T[:,1].max(),T[0,2],T[-1,2],T[:,2].min(),T[:,2].max(),T[0,12],T[-1,12],sorted(set(T[:,11].astype(int))),100*b.mean(),[(round(T[c,1],4),round(T[c,2],3)) for c in chg][:6],list(zip(x,xT,xF))[:8]))
    return r
def go(par):
    p=np.array(par,float); z=get('B2',p,'B'); o=['## %g_%g_%g l%g'%tuple(p[:4])]
    if z is None: return par,None,'\n'.join(o+['no BG2 seed'])
    L,w=run2(z,p,'B',up=(1,-1),ds=.01,nmax=900,stop=dn,dsmax=.03); T=tab2(L); i=np.where(T[:,3]<-1e-4)[0]
    k=len(L)-1
    o.append('  BG2 down: %s n%d end v %.4f E %.4f T %.3f minF %.4f sep %.3f duty %.2f; first pull at v %s'%(w,len(L),T[k,0],T[k,1],T[k,2],T[k,3],T[k,7],T[k,12],'%.3f'%T[i[0],0] if len(i) else 'none'))
    if w!='v=0': return par,(L,),'\n'.join(o)
    a,b=L[-2],L[-1]; z0,q0=L[-1]; z0,n=solve(z0,q0,'B',v0=True)
    if n>1e-8: return par,(L,),'\n'.join(o+['v=0 solve failed'])
    k=desc(z0,q0); o.append('  junction '+line(k)+' lam %s'%np.round(anti(mono(z0,q0)),3))
    r=bip(z0,q0,o); return par,(L,z0,q0,r),'\n'.join(o)
if __name__=='__main__':
    sys.setrecursionlimit(5000)
    P1=[(10,20,1+s,.8+.2*s,0,.5,1.) for s in np.linspace(0,1,11)]
    P2=[(10,20,j,.8,0,.5,1.) for j in(1.02,1.04,1.06,1.1,1.2,1.4,1.7,2.)]; P3=[(10,20,j,1,0,.5,1.) for j in(1.2,1.25,1.3,1.4,1.6,1.8)]
    out=[]
    with Pool(6) as P:
        for par,d,s in P.imap(go,P1+P2+P3): out.append((par,d,s)); print(s,flush=True)
    pickle.dump(out,open('bipvar.pkl','wb'))
