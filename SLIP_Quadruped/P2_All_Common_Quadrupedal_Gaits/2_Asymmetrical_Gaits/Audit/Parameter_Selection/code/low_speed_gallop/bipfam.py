"""the family of bounding in place (hind and fore pairs half a stride apart), carried from the built sets to (10,20,2,1),
and every bound that leaves it"""
from lib import *
import pickle
from tree import *
from multiprocessing import Pool
def fam(seeds,q,nm=500):
    """trace the whole family at q from the first seed that solves; both directions"""
    for z,q7 in seeds:
        q=np.r_[q[:7],q7]; zz,n=solve(z,q,'B',v0=True,it=20)
        if n>1e-8 or abs(sep(zz)-.5)>.02 or np.linalg.norm(zz-z)>.6 or S(zz,q)[1][0]<-1e-3: continue
        r=fam1(zz,q,nm)
        if len(r[0])>60 and (tab2(r[0][::4])[:,12].max()>.5): return r
    return None
def fam1(zz,q,nm):
    def stop(zn,pp,L):
        st=S(zn,pp)[1]
        if st[0]<-.3: return 'minF<-.3'
        if st[6]>3.5: return 'E>3.5'
        if min(st[7:15])<2e-4: return 'grazing'
        if max(duty(zn,0),duty(zn,1))>.985: return 'duty 1'
    A_,w1=run2(zz,q,'B',up=(6,1),ds=.003,nmax=nm,v0=True,stop=stop,dsmax=.025); B_,w2=run2(zz,q,'B',up=(6,-1),ds=.003,nmax=nm,v0=True,stop=stop,dsmax=.025)
    return B_[::-1]+A_[1:],w2,w1
def leave(L,T,k):
    """bound that leaves the family between k and k+1"""
    c=T[:,10]; (za,qa),(zb,qb)=L[k],L[k+1]; t=-c[k]/(c[k+1]-c[k])
    if abs(qa[7]-qb[7])<1e-12: z=za+t*(zb-za); q=qa
    else: z,q=(za,qa) if t<.5 else (zb,qb)
    z,n=solve(z,q,'B',v0=True)
    if n>1e-8: return None
    tf,_=tangent(z,q,'B',True); P=basis('B'); J=Jac(z,q,hs(z[0]))@P; u,s,vt=np.linalg.svd(J); V=(P@vt[-2:].T)
    V=V/np.linalg.norm(V,axis=0); n_=V[:,1]-tf*(V[:,1]@tf); m_=V[:,0]-tf*(V[:,0]@tf); n_=n_ if np.linalg.norm(n_)>np.linalg.norm(m_) else m_; n_/=np.linalg.norm(n_)
    for amp in(.03,.015,.06):
        zz,e=solve(z+amp*n_,q,'B',tg=n_,z0=z+amp*n_,it=15)
        if e<1e-8 and abs(S(zz,q)[1][1])>1e-4: break
    else: return (T[k,1],T[k,2],s[-2:],None)
    if S(zz,q)[1][1]<0: 
        zz,e=solve(z-amp*n_,q,'B',tg=n_,z0=z-amp*n_,it=15)
        if e>1e-8 or S(zz,q)[1][1]<0: return (T[k,1],T[k,2],s[-2:],None)
    def stop(zn,pp,L):
        st=S(zn,pp)[1]
        if st[1]<0: return 'v=0'
        if st[0]<-.3: return 'minF<-.3'
        if st[1]>4: return 'v>4'
    D,w=run2(zz,q,'B',up=(1,1),ds=.005,nmax=500,stop=stop,dsmax=.04)
    if not D: return (T[k,1],T[k,2],s[-2:],None)
    d=tab2(D); b=d[:,3]<-1e-4; i=np.where(b)[0]
    return (T[k,1],T[k,2],s[-2:],dict(w=w,n=len(D),v0=d[0,0],v1=d[-1,0],vmax=d[:,0].max(),E1=d[-1,1],minF=d[:,3].min(),pullv=(d[i,0].min(),d[i,0].max()) if len(i) else None,H=zc(d,d[:,8]-1),F=zc(d,d[:,9]-1),sep=d[len(D)//2,7],ret=(d[(d[:,4]>0)&(d[:,0]>.05),0].tolist() or [0])[-1],z=D[-1]))
def path(a):
    name,p0,pts,n=a; z=get('B2',np.array(p0,float),'B'); L,w=run2(z,np.array(p0,float),'B',up=(1,-1),ds=.01,nmax=500,stop=lambda a,b,L:'v=0' if S(a,b)[1][1]<0 else None,dsmax=.03)
    z0,_=L[-1]; F=open('bipfam_%s.txt'%name,'w'); cur=np.array(p0,float); sd=[(z0,L[-1][1][7])]; out=[]
    todo=[cur]
    for tgt in pts:
        tgt=np.array(tgt,float); todo+= [cur+(tgt-cur)*s for s in np.linspace(0,1,n+1)[1:]]; cur=tgt
    for p in todo:
        r=fam(sd,p[:7])
        if r is None: print('LOST',p,file=F,flush=True); break
        L,w2,w1=r; T=tab2(L); b=T[:,3]>-1e-4; u=T[:,0]
        print('## kl %.2f ks %.2f J %.3f ll %.3f  n%d ends %s|%s E %.4f..%.4f [min %.4f] T %.3f..%.3f duty %.2f..%.2f minF %.4f..%.4f pushes %d%%, E of pushing part %.4f-%.4f flights %s'%(p[0],p[1],p[2],p[3],len(L),w2,w1,T[0,1],T[-1,1],T[:,1].min(),T[0,2],T[-1,2],T[0,12],T[-1,12],T[:,3].min(),T[:,3].max(),100*b.mean(),T[b,1].min() if b.any() else np.nan,T[b,1].max() if b.any() else np.nan,sorted(set(T[:,11].astype(int)))),file=F,flush=True)
        c=T[:,10]; R_=[]
        for k in np.where(c[:-1]*c[1:]<0)[0]:
            x=leave(L,T,k); R_.append((k,x)); fm=T[k,3]
            if x is None: print('   +1 near E %.4f T %.3f: not refined'%(T[k,1],T[k,2]),file=F,flush=True)
            elif x[3] is None: print('   +1 E %.4f T %.3f duty %.2f minF %.4f sing %s: no branch with speed'%(x[0],x[1],T[k,12],fm,np.round(x[2],5)),file=F,flush=True)
            else:
                d=x[3]; print('   +1 E %.4f T %.3f duty %.2f minF %.4f: bound to v %.3f (max %.3f, %s, n%d) minF %.4f pull at v %s lamH=1 %s lamF=1 %s'%(x[0],x[1],T[k,12],fm,d['v1'],d['vmax'],d['w'],d['n'],d['minF'],d['pullv'] and tuple(np.round(d['pullv'],3)),d['H'],d['F']),file=F,flush=True)
        out.append((p,L,T,R_)); sd=[(L[i][0],L[i][1][7]) for i in sorted(range(0,len(L),max(1,len(L)//40)),key=lambda i:abs(T[i,12]-.47))]
    pickle.dump(out,open('bipfam_%s.pkl'%name,'wb')); return name
if __name__=='__main__':
    J=[('s80',(10,20,1,.8,0,.5,1),[(10,20,2,1,0,.5,1)],20),('J80',(10,20,1,.8,0,.5,1),[(10,20,2,.8,0,.5,1),(10,20,2,1,0,.5,1)],20),('s65',(10,20,.85,.65,0,.5,1),[(10,20,2,1,0,.5,1)],24),('J70',(10,20,.85,.7,0,.5,1),[(10,20,2,.7,0,.5,1),(10,20,2,1,0,.5,1)],24),('x1010',(10,10,2,1,0,.5,1),[(10,20,2,1,0,.5,1)],20),('kl',(15,20,2,1,0,.5,1),[(10,20,2,1,0,.5,1)],20)]
    with Pool(6) as P:
        for n in P.imap_unordered(path,J): print(n,flush=True)
