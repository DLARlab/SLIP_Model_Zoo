"""carry low-speed F2, H2_L, G2 orbits of (10,20,2,1) to J .85, ll .65/.70, at fixed dx or at fixed touchdown offset of the open pair"""
import sys,pickle
from grid import *
from rep import ld
from multiprocessing import Pool
P0=np.array([10,20,2,1,0,.5,1.])
def carry(z,pts,kind,mode,op,n=20):
    pa=P0
    for pb in pts:
        t=0.;dt=1./n
        while t<1-1e-12:
            tt=min(1,t+dt); p=pa+(pb-pa)*tt; z0=z.copy()
            if mode=='dx': tg=np.eye(22)[0]
            elif mode=='dxs': tg=np.eye(22)[0]; z0[0]=z[0]*np.sqrt(p[3]/(pa+(pb-pa)*t)[3])
            else:
                tg=np.zeros(22); a,b=((13,17) if op=='H' else (15,19)); tg[a]=1;tg[b]=-1
            zz,e=solve(z0,p,kind,tg=tg,z0=z0,it=14)
            if e<1e-8 and np.linalg.norm(zz-z)<.4: z=zz;t=tt;dt*=1.5
            else:
                dt/=2
                if dt<5e-4: return None,tuple(np.round(p[2:4],3))
        pa=pb
    return z,None
def job(a):
    b,c,z,kind,mode,op,ll,path=a; p1=P0.copy(); p1[2]=.85;p1[3]=ll
    m=P0.copy()
    if path=='J': m[2]=.85
    elif path=='l': m[3]=ll
    pts=[p1] if path=='s' else [m,p1]
    try: zz,w=carry(z,pts,kind,mode,op)
    except Exception as e: return a[:2]+a[3:],None,repr(e)
    if zz is None: return a[:2]+a[3:],None,w
    q=S(zz,p1,hs(zz[0])/2)[1]
    return a[:2]+a[3:],zz,(round(q[1],3),round(zz[21],3),round(q[0],3),round(max(q[2:6]),2),np.round(asym(zz,'H'),3),np.round(asym(zz,'F'),3),round(sep(zz),3))
if __name__=='__main__':
    J=[]
    for b,kind,op in(('C2_FG2','F','F'),('C2_HG2_L','H','H'),('C2_HG2_H','H','H'),('C2_GG2','G','H'),('C2_GG2','G','F')):
        R_=ld('old',b); n=R_.shape[1]
        ok=[c for c in np.linspace(1,n-2,26).astype(int) if R_[0,c]<4]
        for c in ok:
            z=unwrap(R_[:22,c],kind)
            for mode in('dx','dxs','td'):
                for ll in(.65,.7):
                    for path in'sJl': J.append((b,c,z,kind,mode,op,ll,path))
    print(len(J))
    with Pool(17) as P: out=P.map(job,J,chunksize=2)
    pickle.dump(out,open('homlow.pkl','wb'))
    import collections
    C=collections.Counter(); 
    for k,z,w in out: C[(k[0],k[2],k[3],k[5],k[6],z is not None)]+=1
    for k in sorted(C): 
        if k[-1]: print(k,C[k])
    for k,z,w in out:
        if z is not None and w[0]<4.: 
            a=np.abs(w[4]).max(); f=np.abs(w[5]).max()
            if (k[2]=='F' and f>.02) or (k[2]=='H' and a>.02) or (k[2]=='G' and a>.02 and f>.02): print(k,w[:4],'H',w[4],'F',w[5],'sep',w[6])
