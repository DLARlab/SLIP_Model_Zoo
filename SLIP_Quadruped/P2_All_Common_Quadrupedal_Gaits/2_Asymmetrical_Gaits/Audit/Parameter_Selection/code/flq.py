import numpy as np
from slip import *
def hs(v): return 0.04/(1+abs(v)/6)
def mono(z,p,J=None):
    if J is None: J=Jac(z,p,hs(z[0]))
    Jee=J[:9,13:]; 
    dE=-np.linalg.solve(Jee,J[:9,:13])
    return np.eye(13)-(J[9:,:13]+J[9:,13:]@dE)
def anti(M):
    """hind / fore pair antisymmetric multipliers (valid when pairs move together)"""
    hL=[5,6];hR=[9,10];fL=[7,8];fR=[11,12]
    def blk(L,Rr): return M[np.ix_(L,L)]-M[np.ix_(L,Rr)]
    a=np.trace(blk(hL,hR)); b=np.trace(blk(fL,fR)); return a,b
def sym(M):
    """multipliers of the left-right symmetric block"""
    P=np.zeros((13,9)); P[:5,:5]=np.eye(5)
    for k,(i,j) in enumerate([(5,9),(6,10),(7,11),(8,12)]): P[i,5+k]=1;P[j,5+k]=1
    Q=P.copy(); Q[5:,:]*=0.5
    return Q.T@M@P
def sym_mults(M):
    Ms=sym(M)  # state dx,y,dy,phi,dphi,aB,daB,aF,daF
    ev=np.linalg.eigvals(Ms); return ev[np.argsort(-np.abs(ev))]
def ttau(z,p,J=None,tprev=None):
    """signed test function for symmetric branch point: det [Jsym without y row; tangent]"""
    if J is None: J=Jac(z,p,hs(z[0]))
    P=np.zeros((22,14)); 
    P[:5,:5]=np.eye(5)
    for k,(i,j) in enumerate([(5,9),(6,10),(7,11),(8,12)]): P[i,5+k]=1;P[j,5+k]=1
    for k,(i,j) in enumerate([(13,17),(14,18),(15,19),(16,20)]): P[i,9+k]=1;P[j,9+k]=1
    P[21,13]=1
    rows=[0,1,2,3,8, 9,11,12,13, 14,15,16,17]  # ev BLTD,BLLO,FLTD,FLLO,apex; per dx,(y dropped),dy,phi,dphi,aBL,daBL,aFL,daFL
    Js=(J@P)[rows]  # 13x14
    u,s,vt=np.linalg.svd(Js); t=vt[-1]
    if tprev is not None and t@tprev<0: t=-t
    Bm=np.vstack([Js,t]); sg,ld=np.linalg.slogdet(Bm); return sg*np.exp(ld/14),t,s[-1]
def isB(z,tol=1e-5):
    T=z[21]; E=z[13:21]%T
    def d(a,b): x=abs(a-b); return min(x,T-x)/T
    return d(E[0],E[4])<tol and d(E[2],E[6])<tol and d(E[1],E[5])<tol and d(E[3],E[7])<tol
def newton(z,p,it=12,tol=1e-10,fix=None,fval=None,tg=None,z0=None):
    """min-norm Gauss-Newton; optional fixed component index or arclength plane (tg,z0)"""
    z=z.copy()
    for k in range(it):
        h=hs(z[0]); r=R(z,p,h); 
        if not np.all(np.isfinite(r)): return z,1e9
        extra=None
        if fix is not None: extra=(np.eye(22)[fix],z[fix]-fval)
        if tg is not None: extra=(tg,tg@(z-z0))
        n=np.abs(r).max() if extra is None else max(np.abs(r).max(),abs(extra[1]))
        if n<tol: return z,n
        J=Jac(z,p,h)
        if extra is not None: J=np.vstack([J,extra[0]]); r=np.append(r,extra[1])
        dz=np.linalg.lstsq(J,-r,rcond=1e-9)[0]
        m=np.abs(dz).max(); 
        if m>0.3: dz*=0.3/m
        z=z+dz
    r=R(z,p,hs(z[0])); return z,np.abs(r).max()
