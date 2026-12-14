"""pseudo-arclength continuation in symmetry subspaces. kinds: 'B' (pairs together), 'F' hind pair together, 'H' fore pair together,'G' all"""
import numpy as np, warnings
from flq import *
def basis(kind):
    cols=[]
    def e(*i): v=np.zeros(22); v[list(i)]=1; cols.append(v)
    for i in range(5): e(i)
    if kind=='PK':
        for a in (5,6): e(a,a+2,a+4,a+6)
        e(13,15,17,19); e(14,16,18,20)
    else:
        if kind in 'BF': e(5,9);e(6,10)
        else: e(5);e(6);e(9);e(10)
        if kind in 'BH': e(7,11);e(8,12)
        else: e(7);e(8);e(11);e(12)
        if kind in 'BF': e(13,17);e(14,18)
        else: e(13);e(14);e(17);e(18)
        if kind in 'BH': e(15,19);e(16,20)
        else: e(15);e(16);e(19);e(20)
    e(21); P=np.array(cols).T
    return P
W=np.ones(22)
def proj(z,kind):
    P=basis(kind); return P@(P.T@unwrap(z,kind)/P.sum(0))
def unwrap(z,kind):
    z=z.copy();T=z[21]; E=z[13:21]
    if kind in('B','F','PK'):
        for a,b in((0,4),(1,5)): E[b]=E[a]+(E[b]-E[a]+T/2)%T-T/2
    if kind in('B','H','PK'):
        for a,b in((2,6),(3,7)): E[b]=E[a]+(E[b]-E[a]+T/2)%T-T/2
    return z
def solve(z,p,kind,tg=None,z0=None,v0=False,it=10,tol=1e-10):
    P=basis(kind); z=z.copy(); n=1e9
    for k in range(it):
        h=hs(z[0]); r,st=S(z,p,h)
        if not np.all(np.isfinite(r)): return z,1e9
        ex=[];er=[]
        if tg is not None: ex.append(tg@P); er.append(tg@(z-z0))
        if v0: er.append(st[1]*z[21]); ex.append(None)
        n=max(np.abs(r).max(),max([abs(x) for x in er],default=0))
        if n<tol: return z,n
        J=Jac(z,p,h)@P
        if v0:
            g=np.array([(S(z+1e-6*P[:,j],p,h)[1][1]*(z[21]+1e-6*P[21,j])-S(z-1e-6*P[:,j],p,h)[1][1]*(z[21]-1e-6*P[21,j]))/2e-6 for j in range(P.shape[1])]); ex[-1]=g
        A_=np.vstack([J]+[e_[None] for e_ in ex]) if ex else J; b=np.concatenate([r,er])
        try: dz=P@np.linalg.lstsq(A_,-b,rcond=1e-10)[0]
        except Exception: return z,1e9
        m=np.abs(dz).max()
        if m>0.2: dz*=0.2/m
        z=z+dz
    r=R(z,p,hs(z[0])); return z,max(np.abs(r).max(),n if n>1e-8 else 0)
def tangent(z,p,kind,v0=False,prev=None):
    P=basis(kind); h=hs(z[0]); J=Jac(z,p,h)@P
    if v0:
        g=np.array([(S(z+1e-6*P[:,j],p,h)[1][1]-S(z-1e-6*P[:,j],p,h)[1][1])/2e-6 for j in range(P.shape[1])]); J=np.vstack([J,g])
    u,s,vt=np.linalg.svd(J); t=P@vt[-1]; t/=np.linalg.norm(t)
    if prev is not None and t@prev<0: t=-t
    return t,s
def order_ok(z):
    T=z[21]; E=z[13:21]%T
    return T>0.05
def run(z,p,kind,dirn=1,ds=0.02,nmax=600,v0=False,t0=None,stop=None,dsmin=2e-5,dsmax=0.06):
    z,n=solve(z,p,kind,v0=v0)
    if n>1e-8: return np.zeros((22,0)),'seed failed %.1e'%n
    t,_=tangent(z,p,kind,v0); 
    if t0 is not None: t=t if t@t0>0 else -t
    else: t=t*dirn
    Z=[z]; why='nmax'
    while len(Z)<nmax:
        zp=Z[-1]+ds*t; zn,n=solve(zp,p,kind,tg=t,z0=zp,v0=v0,it=7,tol=2e-10)
        ok=n<1e-7 and np.linalg.norm(zn-Z[-1])<2.0*ds and zn[21]>0.05
        if ok:
            tn,s=tangent(zn,p,kind,v0,t)
            if tn@t<0.8: ok=False
        if not ok:
            ds/=2
            if ds<dsmin: why='step too small'; break
            continue
        Z.append(zn); t=tn; ds=min(ds*1.3,dsmax)
        if stop is not None:
            w=stop(zn,p,Z)
            if w: why=w; break
    return np.array(Z).T,why
def table(Z,p,kind='B',full=True):
    """v,E,T,minF,maxret,minTD,minLO,sep,lamH,lamF,tau per column"""
    out=[];t=None
    for z in Z.T:
        r,st=S(z,p,hs(z[0])/2); T=z[21];E=z[13:21]%T
        m=lambda i:(E[2*i]+((E[2*i+1]-E[2*i])%T)/2)
        g=((m(1)-m(0))/T)%1
        row=[st[1],st[6],T,st[0],max(st[2:6]*(np.sign(st[1]) if abs(st[1])>1e-9 else 1)),min(st[7:11]),min(st[11:15]),min(g,1-g)]
        if kind in('B','PK') and full:
            J=Jac(z,p,hs(z[0])); M=mono(z,p,J); a,b=anti(M); ts,t,_=ttau(z,p,J,t); row+=[a,b,ts]
        out.append(row)
    return np.array(out)
def flights(z):
    T=z[21];E=z[13:21]%T; iv=[]
    for i in range(4):
        a=E[2*i];b=E[2*i+1]
        iv+= [(a,b)] if a<b else [(a,T),(0,b)]
    iv.sort(); mg=[list(iv[0])]
    for a,b in iv[1:]:
        if a<=mg[-1][1]+1e-8*T: mg[-1][1]=max(mg[-1][1],b)
        else: mg.append([a,b])
    gaps=[mg[i+1][0]-mg[i][1] for i in range(len(mg)-1)]+[T-mg[-1][1]+mg[0][0]]
    return sum(g>1e-8*T for g in gaps)
def duty(z,i):
    T=z[21];return ((z[14+2*i]-z[13+2*i])%T)/T
def resec(z,p,kind,frac=None):
    """move the time origin away from touchdowns, to where |ddy| is not small"""
    T=z[21]; o=traj(z,p[:7] if False else p,0.01); t=o[:,0]; E=z[13:21]%T
    d=np.min([np.abs((t-x+T/2)%T-T/2) for x in E],axis=0)/T
    ddy=np.gradient(o[:,4],t+1e-12*np.arange(len(t))); ddy=np.where(np.isfinite(ddy),ddy,0)
    sc=np.minimum(d,0.1)*np.minimum(np.abs(ddy),0.8); 
    k=int(np.argmax(sc)); s=o[k,1:15]; tau=t[k]
    zn=np.r_[s[1:],(E-tau)%T,T]; pn=np.r_[p[:7],s[3]]
    zn=unwrap(zn,kind); return zn,pn
def ddy0(z,p):
    o=traj(z,p,0.01); return abs((o[1,4]-o[0,4])/(o[1,0]-o[0,0]+1e-15))
def tdgap(z):
    T=z[21]; x=z[13:21]%T; return np.min(np.minimum(x,T-x))/T
def chi1(M):
    ev=np.linalg.eigvals(M); d=1-ev; return float(np.real(sum(np.prod(np.delete(d,i)) for i in range(len(d)))))
def run2(z,p,kind,up=None,ds=0.02,nmax=600,v0=False,dirn=1,stop=None,dsmin=1e-5,dsmax=0.05,t0=None,keepsec=False):
    """like run, with re-sectioning; returns list of (z,p)"""
    p=np.r_[p[:7],p[7] if len(p)>7 else 0.]
    z,p=resec(z,p,kind); z,n=solve(z,p,kind,v0=v0)
    if n>1e-8: return [],'seed failed %.1e'%n
    t,_=tangent(z,p,kind,v0)
    if up is not None:   # up=(functional index in stat, sign)
        i,sg=up; a=S(z+1e-4*t,p)[1][i]-S(z-1e-4*t,p)[1][i]; t=t if a*sg>0 else -t
    else: t=t*dirn
    L=[(z,p)]; why='nmax'
    while len(L)<nmax:
        z,p=L[-1]
        if tdgap(z)<0.015 or ddy0(z,p)<0.4:
            zz,pp=resec(z,p,kind); zz,n=solve(zz,pp,kind,v0=v0)
            if n<1e-8:
                # carry direction with the (period, event-phase) invariants
                eps=1e-5; inv=lambda q:np.r_[q[21],np.unwrap((q[13:21]-q[13])*2*np.pi/q[21])[1:]]
                tn,_=tangent(zz,pp,kind,v0); 
                f=lambda q,tt:np.r_[((q+eps*tt)[21]-(q-eps*tt)[21]),np.array([ (np.exp(2j*np.pi*((q+eps*tt)[13+k]-(q+eps*tt)[13])/(q+eps*tt)[21])/np.exp(2j*np.pi*((q-eps*tt)[13+k]-(q-eps*tt)[13])/(q-eps*tt)[21])).imag for k in range(1,8)])]
                if f(z,t)@f(zz,tn)<0: tn=-tn
                z,p,t=zz,pp,tn; L[-1]=(z,p)
        zp=z+ds*t; zn,n=solve(zp,p,kind,tg=t,z0=zp,v0=v0,it=7,tol=2e-10)
        ok=n<1e-7 and np.linalg.norm(zn-z)<2.0*ds and zn[21]>0.05
        if ok:
            tn,s=tangent(zn,p,kind,v0,t)
            if tn@t<0.8: ok=False
        if not ok:
            ds/=2
            if ds<dsmin: why='step too small'; break
            continue
        L.append((zn,p)); t=tn; ds=min(ds*1.3,dsmax)
        if stop is not None:
            w=stop(zn,p,L)
            if w: why=w; break
    return L,why
COL=['v','E','T','minF','ret','minTD','minLO','sep','lH','lF','chiS','fl','duB','duF']
def tab2(L,kind='B'):
    out=[]
    for z,p in L:
        st=S(z,p,hs(z[0])/2)[1]; T=z[21];E=z[13:21]%T
        m=lambda i:(E[2*i]+((E[2*i+1]-E[2*i])%T)/2); g=((m(1)-m(0))/T)%1
        row=[st[1],st[6],T,st[0],max(st[2:6]*(np.sign(st[1]) if abs(st[1])>1e-9 else 1)),min(st[7:11]),min(st[11:15]),min(g,1-g)]
        if kind in('B','PK'):
            M=mono(z,p); a,b=anti(M); row+=[a,b,chi1(sym(M))]
        else: row+=[np.nan]*3
        row+=[flights(z),duty(z,0),duty(z,1)]; out.append(row)
    return np.array(out)
def zc(T_,c,thr=1.,col=0):
    i=np.where((c[:-1]*c[1:]<0)&(np.abs(c[:-1])<thr)&(np.abs(c[1:])<thr))[0]
    return [round(float(T_[k,col]-c[k]*(T_[k+1,col]-T_[k,col])/(c[k+1]-c[k])),3) for k in i]
