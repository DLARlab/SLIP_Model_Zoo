"""Fast SLIP quadruped (same equations as Quadrupedal_ZeroFun_v2). z = [X(13), E(9)], p=[kl ks J l osa lb krl]"""
import numpy as np, numba as nb
from scipy.integrate._ivp import dop853_coefficients as dc
A=np.ascontiguousarray(dc.A[:12,:12]); B=np.ascontiguousarray(dc.B[:12])
jit=nb.njit(cache=True,fastmath=False)
# state s: 0 x,1 dx,2 y,3 dy,4 phi,5 dphi,6 aBL,7 daBL,8 aFL,9 daFL,10 aBR,11 daBR,12 aFR,13 daFR
@jit
def deriv(s,con,foot,p,d,f):
    kl,ks,J,l,osa,lb,kr=p[0],p[1],p[2],p[3],p[4],p[5],p[6]
    kb=2*kl/(1+1/kr); kf=2*kl/(1+kr)
    x,dx,y,dy,ph,dph=s[0],s[1],s[2],s[3],s[4],s[5]
    c=np.cos(ph); sn=np.sin(ph)
    Fx=0.;Fy=0.;Tor=0.
    for i in range(4):
        hind=(i%2==0); r=-lb if hind else (1-lb)
        xh=x+r*c; yh=y+r*sn
        if con[i]:
            X=foot[i]-xh; L=np.sqrt(X*X+yh*yh); F=(l-L)*(kb if hind else kf)
            th=np.arctan2(X,yh); a=th-ph
            s[6+2*i]=a
            vxh=dx-r*sn*dph; vyh=dy+r*c*dph
            # tan(th)=X/yh ; dth=( -vxh*yh - X*vyh)/L^2
            dth=(-vxh*yh-X*vyh)/(L*L); s[7+2*i]=dth-dph
            Fx+=-F*np.sin(th); Fy+=F*np.cos(th); Tor+=r*F*np.cos(a); f[i]=F
        else: f[i]=0.
    invJ=0. if np.isinf(J) else 1/J
    ddph=Tor*invJ
    d[0]=dx;d[1]=Fx;d[2]=dy;d[3]=Fy-1;d[4]=dph;d[5]=ddph
    for i in range(4):
        r=-lb if i%2==0 else (1-lb)
        if con[i]: d[6+2*i]=0.;d[7+2*i]=0.
        else:
            a=s[6+2*i]
            d[6+2*i]=s[7+2*i]
            d[7+2*i]=-(ddph*(1+r*np.sin(a)/l)+Fx*np.cos(a+ph)/l+Fy*np.sin(a+ph)/l+a*ks/(l*l)-dph*dph*r*np.cos(a)/l)
@jit
def touch(i,s,foot,p):
    r=-p[5] if i%2==0 else (1-p[5])
    xh=s[0]+r*np.cos(s[4]); yh=s[2]+r*np.sin(s[4]); foot[i]=xh+yh*np.tan(s[4]+s[6+2*i])
@jit
def resid(z,p,h,out,res,stat,AA,BB):
    """res 22; stat: [minF, meanspeed, tdrate*4, energy, compression rate min at TD, min ext rate at LO]"""
    E=z[13:22].copy(); T=E[8]
    for i in range(8): E[i]=E[i]%T
    s=np.zeros(14); s[1]=z[0]; s[2]=z[1];s[3]=z[2];s[4]=z[3];s[5]=z[4]
    for k in range(8): s[6+k]=z[5+k]
    s0=s.copy()
    order=np.argsort(E); foot=np.zeros(4); con=np.zeros(4,nb.boolean)
    f=np.zeros(4); d=np.zeros(14)
    for i in range(4):
        con[i]=E[2*i]>E[2*i+1]
        if con[i]: touch(i,s,foot,p)
    deriv(s,con,foot,p,d,f)
    kl,kr,l,lb,J=p[0],p[6],p[3],p[5],p[2]
    en=0.5*(s[1]**2+s[3]**2)+s[2]+(0. if np.isinf(J) else 0.5*J*s[5]**2)
    for i in range(4):
        if con[i]:
            kk=2*kl/(1+1/kr) if i%2==0 else 2*kl/(1+kr); en+=0.5*f[i]**2/kk
    K=np.zeros((12,14)); t=0.; minF=1e9; tmp=np.zeros(14); nout=0
    for q in range(9):
        e=order[q]; te=E[e]; dt=te-t
        if dt>1e-13:
            n=int(np.ceil(dt/h)); hh=dt/n
            for m in range(n):
                for st in range(12):
                    for k in range(14):
                        v=s[k]
                        for r in range(st): v+=hh*AA[st,r]*K[r,k]
                        tmp[k]=v
                    deriv(tmp,con,foot,p,K[st],f)
                    if st==0 or st==5:
                        for i in range(4):
                            if con[i] and not (st==0 and m==0): minF=min(minF,f[i])
                for k in range(14):
                    v=0.
                    for st in range(12): v+=BB[st]*K[st,k]
                    s[k]+=hh*v
                deriv(s,con,foot,p,d,f)
                t+=hh
                if out.shape[0]>1 and nout<out.shape[0]:
                    out[nout,0]=t; out[nout,1:15]=s; out[nout,15:19]=f; nout+=1
            t=te
        if e<8:
            i=e//2; r=-lb if i%2==0 else (1-lb)
            res[e]=s[2]+r*np.sin(s[4])-l*np.cos(s[4]+s[6+2*i])
            if e%2==0:
                stat[2+i]=s[7+2*i]
                con[i]=True; touch(i,s,foot,p); deriv(s,con,foot,p,d,f)
                # length rate at TD
                th=s[4]+s[6+2*i]; vx=s[1]-r*np.sin(s[4])*s[5]; vy=s[3]+r*np.cos(s[4])*s[5]
                stat[7+i]=-(vy*np.cos(th)-vx*np.sin(th))
            else:
                th=s[4]+s[6+2*i]; vx=s[1]-r*np.sin(s[4])*s[5]; vy=s[3]+r*np.cos(s[4])*s[5]
                stat[11+i]=(vy*np.cos(th)-vx*np.sin(th))
                con[i]=False
        else:
            res[8]=s[3]-(p[7] if p.shape[0]>7 else 0.)
            for k in range(13): res[9+k]=s0[k+1]-s[k+1]
            stat[1]=s[0]/T
    stat[0]=minF; stat[6]=en; 
    return nout
def R(z,p,h=0.04):
    res=np.zeros(22); st=np.zeros(15); resid(np.ascontiguousarray(z,float),np.ascontiguousarray(p,float),h,np.zeros((1,19)),res,st,A,B); return res
def S(z,p,h=0.02):
    res=np.zeros(22); st=np.zeros(15); resid(np.ascontiguousarray(z,float),np.ascontiguousarray(p,float),h,np.zeros((1,19)),res,st,A,B); return res,st
def traj(z,p,h=0.01):
    res=np.zeros(22); st=np.zeros(15); o=np.zeros((20000,19)); n=resid(np.ascontiguousarray(z,float),np.ascontiguousarray(p,float),h,o,res,st,A,B); return o[:n]
@jit
def jac_core(z,p,h,eps,AA,BB):
    J=np.zeros((22,22)); r1=np.zeros(22); r2=np.zeros(22); st=np.zeros(15); o=np.zeros((1,19)); zz=z.copy()
    for j in range(22):
        zz[j]=z[j]+eps; resid(zz,p,h,o,r1,st,AA,BB); zz[j]=z[j]-eps; resid(zz,p,h,o,r2,st,AA,BB); zz[j]=z[j]
        for i in range(22): J[i,j]=(r1[i]-r2[i])/(2*eps)
    return J
def Jac(z,p,h=0.04,eps=1e-6): return jac_core(np.ascontiguousarray(z,float),np.ascontiguousarray(p,float),h,eps,A,B)
