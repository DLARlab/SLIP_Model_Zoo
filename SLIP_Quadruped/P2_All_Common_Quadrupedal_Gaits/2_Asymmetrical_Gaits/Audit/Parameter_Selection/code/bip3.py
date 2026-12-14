import warnings; warnings.filterwarnings('ignore')
from tree import *
from clr import clear
def go(par):
    p=np.array(par,float); z=get('B2',p,'B'); Ld,wd=trace(z,p,'B',up=(1,-1)); o=['## %g_%g_%g l%g  BG2 low end %s'%(*par[:4],wd)]
    z0,q0=Ld[-1]; z0,n=solve(z0,q0,'B',v0=True)
    if n>1e-8: return o[0]+' v=0 solve failed'
    o.append('  junction '+str(info(z0,q0))+' flights %d duty %.3f lamH %.3f lamF %.3f'%(flights(z0),duty(z0,0),*anti(mono(z0,q0))))
    for sg in(1,-1):
        def stop(zn,pp,L):
            st=S(zn,pp)[1]
            if st[0]<-1e-4: return 'pull'
            if st[6]>3: return 'E>3'
            if min(st[7:15])<2e-3: return 'grazing'
        L2,w=run2(z0,q0,'B',up=(6,sg),ds=.004,nmax=500,v0=True,stop=stop,dsmax=.03); T=tab2(L2); k=len(L2)
        ok=T[:,3]>-1e-4
        o.append('  BIP %s: %s n%d E %.4f->%.4f (min %.4f max %.4f) T %.3f->%.3f minF %.1e flights %s duty %.2f->%.2f'%('up' if sg>0 else 'dn',w,k,T[0,1],T[-1,1],T[:,1].min(),T[:,1].max(),T[0,2],T[-1,2],T[:,3].min(),sorted(set(T[:,11].astype(int))),T[0,12],T[-1,12])+' | lamH=1 at (E,T) %s lamF=1 %s sym %s'%(list(zip(zc(T,T[:,8]-1,col=1),zc(T,T[:,8]-1,col=2))),list(zip(zc(T,T[:,9]-1,col=1),zc(T,T[:,9]-1,col=2))),list(zip(zc(T,T[:,10],1e9,col=1),zc(T,T[:,10],1e9,col=2)))))
    return '\n'.join(o)
if __name__=='__main__':
    with Pool(4) as P:
        for s in P.imap(go,[(10,20,.85,.65,0,.5,1),(10,20,.9,.7,0,.5,1),(10,20,1.0,.8,0,.5,1),(10,20,1.2,1,0,.5,1)]): print(s,flush=True)
