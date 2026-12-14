"""every C2 branch at (10,20,1,.8) to its real end: BG2, HG2_L, HG2_H, GG2, FG2, FG3, the fast bounds"""
import sys,pickle; from ljF import *; from gn2 import nul; from tree import *
p=np.array([10,20,1.,.8,0,.5,1.]); VMAX=19.
def stop_(kind,vmax=VMAX,vmin=-.02):
    def stop(zn,pp,L):
        st=S(zn,pp)[1]
        if st[0]<-1e-3: return 'pull'
        if st[1]>vmax: return 'v>%g'%vmax
        if st[1]<vmin: return 'v<0'
        if len(L)>20:
            if kind in'FG' and np.linalg.norm(asym(zn,'F'))<.01: return 'fore pair closes'
            if kind in'HG' and np.linalg.norm(asym(zn,'H'))<.01: return 'hind pair closes'
        if len(L)>80 and np.linalg.norm(inv(zn,pp)[:5]-inv(*L[0])[:5])<.02: return 'closed'
    return stop
def both(z,pp,kind,nmax=2500):
    A,a=run2(z,pp,kind,up=(1,-1),ds=.01,nmax=nmax,stop=stop_(kind),dsmax=.05); B,b=run2(z,pp,kind,up=(1,1),ds=.01,nmax=nmax,stop=stop_(kind),dsmax=.05) if a!='closed' else ([0],'-'); return A[::-1]+B[1:],(a,b)
def leave(zb,pb,par,pair,nmax=2500):
    kind={'BF':'F','BH':'H','FH':'G','HF':'G'}[par+pair]; n_=nullv(zb,pb,pair)
    for amp in(.03,.02,.05,.1):
        zz,e=off(zb,pb,kind,par,n_,amp)
        if e<1e-8: break
    else: return [],'off failed'
    L,w=run2(zz,pb,kind,t0=n_,ds=.01,nmax=nmax,stop=stop_(kind),dsmax=.05); return L,w
def cross(L,D,kind,pr):
    """refined orbits where the determinant of pair pr changes sign"""
    j=0 if pr=='H' else 1; o=[]
    for k in range(len(L)-1):
        if D[k,j]*D[k+1,j]<0 and abs(L[k][1][7]-L[k+1][1][7])<1e-12:
            z0,pp=L[k]; z1=L[k+1][0]; T,_=tangent(z0,pp,kind); T=T if T@(z1-z0)>0 else -T; a0,b0=0.,np.linalg.norm(z1-z0)*1.1; fa=D[k,j]
            f=lambda x: dets((solve(z0+x*T,pp,kind,tg=T,z0=z0+x*T)[0],pp))[j]
            for _ in range(30):
                m=(a0+b0)/2; fm=f(m)
                if fm*fa>0: a0,fa=m,fm
                else: b0=m
            o.append((k,solve(z0+a0*T,pp,kind,tg=T,z0=z0+a0*T)[0],pp))
        elif D[k,j]*D[k+1,j]<0: o.append((k,)+L[k])
    return o
def rep(name,L,w,kind,P):
    D=np.array(P.map(dets,L,chunksize=8)); v=D[:,2]; ok=(D[:,3]<0); i=np.where(np.diff(np.r_[0,ok.astype(int),0]))[0]; E=D[:,7] if D.shape[1]>7 else None
    print('## %s: %d orbits, ends %s, speed %.3f (start) %.3f..%.3f %.3f (end), E end %.3f, minF %.1e'%(name,len(L),w,v[0],v.min(),v.max(),v[-1],D[-1,7],D[:,6].min() if 0 else min(S(*x)[1][0] for x in L[::3])))
    print('   retracting pieces (first,last index, first,last,min,max speed)',[(int(a),int(b-1),round(v[a],3),round(v[b-1],3),round(v[a:b].min(),3),round(v[a:b].max(),3)) for a,b in zip(i[::2],i[1::2])])
    X={}
    for pr in'HF':
        if pr==kind: continue
        X[pr]=cross(L,D,kind,pr) if kind in'BFH' else []
        print('   %s crossings (index, speed, E, T, sep):'%pr,[(k,round(S(z,q)[1][1],4),round(S(z,q)[1][6],4),round(z[21],4),round(sep(z),3)) for k,z,q in X[pr]])
    return D,X
if __name__=='__main__':
    P=Pool(16); out={}; Cs=pickle.load(open('c1seeds.pkl','rb'))
    def save(): pickle.dump(out,open('full.pkl','wb'))
    z=get('B2',p,'B'); L,w=both(z,p,'B'); D,XB=rep('BG2',L,w,'B',P); out['BG2']=L; save(); sys.stdout.flush()
    T=tab2(L); print('   left-right symmetric +1 (chi) at speeds',zc(T,T[:,10],1e9),' energy extrema at',[round(T[k,0],3) for k in np.where(np.diff(np.sign(np.diff(T[:,1]))))[0]+1])
    z=bound('BG',p,Cs); L,w=both(z,p,'B'); D,XC=rep('C1 BG',L,w,'B',P); out['C1BG']=L; save(); sys.stdout.flush()
    J=[('from BG2 '+pr,z,q,'B',pr) for pr in'HF' for k,z,q in XB[pr]]+[('from C1 BG '+pr,z,q,'B',pr) for pr in'HF' for k,z,q in XC[pr] if sep(z)>.02 ]
    R_=P.starmap(leave,[j[1:] for j in J],chunksize=1); lev=[]
    for j,(L,w) in zip(J,R_):
        n='%s at %.3f'%(j[0],S(j[1],j[2])[1][1]); 
        if len(L)<3: print('##',n,w); continue
        D,X=rep(n,L,w,j[4],P); out[n]=L; save(); sys.stdout.flush()
        for pr in X: lev+=[(n+' > '+pr,z,q,j[4],pr) for k,z,q in X[pr]]
    T1=pickle.load(open('tr1.pkl','rb')); g={a:L for a,L,w in T1}; zF,pF=g[(.7,'F',1.6,.38,-1)][0]; pF=np.r_[pF[:7],pF[7] if len(pF)>7 else 0.]; p1=np.r_[p,pF[7]]
    z=carry2(unwrap(zF,'F'),pF,p1,'F','F'); L,w=both(z,p1,'F',4000); D,X=rep('FG2',L,w,'F',P); out['FG2']=L; save(); lev+=[('FG2 > H',z,q,'F','H') for k,z,q in X['H']]
    R_=P.starmap(leave,[j[1:] for j in lev],chunksize=1)
    for j,(L,w) in zip(lev,R_):
        n='%s at %.3f'%(j[0],S(j[1],j[2])[1][1])
        if len(L)<3: print('##',n,w); continue
        rep(n,L,w,'G',P); out[n]=L; save(); sys.stdout.flush()
