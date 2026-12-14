"""candidate sets with longer legs: the joined fore half-bound, the gallops on it, and their lowest speeds"""
import sys; from ljF import *
from gn2 import nul
def Htest(x): return dets(x)[0]
def work(a):
    q,z,p0=a; p1=np.r_[P1(q),p0[7]]; z=carry2(unwrap(z,'F'),p0,p1,'F','F'); out=[]
    if z is None: return q,None
    def mk(vm):
        def stop(zn,pp,L):
            st=S(zn,pp)[1]
            if st[0]<-1e-3: return 'pull'
            if st[1]>vm: return 'v>%g'%vm
            if st[1]<-.05: return 'v<0'
            if len(L)>60 and np.linalg.norm(inv(zn,pp)[:4]-inv(*L[0])[:4])<.015: return 'closed'
        return stop
    La,wa=run2(z,p1,'F',up=(1,-1),ds=.01,nmax=900,stop=mk(6),dsmax=.05); Lb,wb=run2(z,p1,'F',up=(1,1),ds=.01,nmax=1500,stop=mk(14),dsmax=.05); L=La[::-1]+Lb[1:]
    V=np.array([inv(*x) for x in L]); d=np.array([Htest(x) for x in L]); ok=V[:,6]<0; i=np.where(np.diff(np.r_[0,ok.astype(int),0]))[0]
    out.append(('F branch',len(L),wa,wb,'retracting pieces (start,min,max speed)',[(round(V[a,1],2),round(V[a:b,1].min(),2),round(V[a:b,1].max(),2)) for a,b in zip(i[::2],i[1::2])],'aF %.2f..%.2f'%(V[ok,3].min(),V[ok,3].max())))
    for k in range(len(L)-1):
        if d[k]*d[k+1]<0 and abs(L[k][1][7]-L[k+1][1][7])<1e-12:
            z0,pp=L[k]; z1=L[k+1][0]; T,_=tangent(z0,pp,'F'); T=T if T@(z1-z0)>0 else -T; a0,b0=0.,np.linalg.norm(z1-z0)*1.1; fa=d[k]
            for _ in range(30):
                m=(a0+b0)/2; fm=Htest((solve(z0+m*T,pp,'F',tg=T,z0=z0+m*T)[0],pp))
                if fm*fa>0: a0,fa=m,fm
                else: b0=m
            zc=solve(z0+a0*T,pp,'F',tg=T,z0=z0+a0*T)[0]; n,sv=nul(zc,pp,'F','H'); zg,e=solve(zc+.03*n,pp,'G',tg=n,z0=zc+.03*n,it=20); v=S(zc,pp)[1][1]
            if e>1e-8: out.append(('H crossing v %.3f'%v,'switch failed')); continue
            def stop(zn,pq,X):
                st=S(zn,pq)[1]
                if st[0]<-1e-3: return 'pull'
                if st[1]>15: return 'v>15'
                if st[1]<-.02: return 'v<0'
                if len(X)>20:
                    if np.linalg.norm(asym(zn,'H'))<.01: return 'meets a fore half-bound'
                    if np.linalg.norm(asym(zn,'F'))<.01: return 'meets a hind half-bound'
            G,w=run2(zg,pp,'G',ds=.01,nmax=1500,stop=stop,dsmax=.05,t0=n,dirn=1)
            if len(G)>3 and abs(asym(G[3][0],'H')[2])<abs(asym(G[0][0],'H')[2]): G,w=run2(zg,pp,'G',ds=.01,nmax=1500,stop=stop,dsmax=.05,dirn=-1)
            if G: W=np.array([inv(*x) for x in G]); out.append(('H crossing v %.3f ret %.2f'%(v,V[k,6]),'gallop',len(G),w,'speed %.2f..%.2f'%(W[:,1].min(),W[:,1].max()),'end %.3f'%W[-1,1],'all retract' if (W[:,6]<0).all() else 'not retracting in %d'%(W[:,6]>=0).sum()))
    return q,out
if __name__=='__main__':
    T1=pickle.load(open('tr1.pkl','rb')); g={a:L for a,L,w in T1}; zF,pF=g[(.7,'F',1.6,.38,-1)][0]
    J=[((a,b),zF,pF) for a,b in((.75,.95),(.75,1.),(.78,.9),(.78,.95),(.78,1.),(.8,.95),(.8,1.),(.8,1.02))]
    with Pool(8) as P:
        for q,o in P.map(work,J,chunksize=1):
            print('##',q); 
            for x in o or ['not carried']: print('   ',*x) if not isinstance(x,str) else print(x)
