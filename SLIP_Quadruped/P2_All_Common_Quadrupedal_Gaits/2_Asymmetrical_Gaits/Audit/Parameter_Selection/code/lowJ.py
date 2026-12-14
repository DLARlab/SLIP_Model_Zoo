import warnings; warnings.filterwarnings('ignore')
from tree import *
from pip import odd
def pipo(h,p):
    l=p[3]; kt=4*p[0]; w=np.sqrt(kt); vtd=np.sqrt(2*(h-l)); A_=np.hypot(1/kt,vtd/w); ts=2*(np.pi-np.arctan2(vtd/w,1/kt))/w
    z=np.zeros(22); z[1]=h; z[13:21:2]=vtd; z[14:21:2]=vtd+ts; z[21]=2*vtd+ts; return solve(z,p,'PK')
def go(c):
    p=np.array(c,float); l=p[3]; a=.5/np.sqrt(p[2]); w=np.sqrt(4*p[0]); o=['## J=%g l=%g  a=lb/sqrt(J)=%.3f'%(p[2],l,a)]
    if 1<a<2: u=np.tan(np.pi-np.pi/a); o.append('  predicted pitch +1 on PIP at apex height %s'%(round(l+(u/w)**2/2,4) if u>0 else 'none'))
    hs_=np.r_[l+np.linspace(.0008,.1,90),l+np.linspace(.102,1.5,200)]; P_=[]
    for h in hs_:
        z,n=pipo(h,p)
        if n>1e-8: continue
        O,_=odd(mono(z,p)); B=O[1:3,1:3]; P_.append((h,np.trace(B)-np.linalg.det(B)-1,z,np.linalg.det(np.eye(2)-B)))
    d=np.array([x[3] for x in P_]); tr=np.array([x[1]+x[3]*0 for x in P_]); o.append('  pitch block: det(I-B) range %.3g..%.3g; zero crossings at heights %s'%(d.min(),d.max(),[round(P_[k][0],4) for k in np.where(d[:-1]*d[1:]<0)[0]]))
    k=np.where(d[:-1]*d[1:]<0)[0]
    if len(k):
        h,_,z,_=P_[k[0]]; O,_=odd(mono(z,p)); ev,V=np.linalg.eig(O); i=np.argmin(abs(ev-1)+10*(abs(V[2])<1e-3)); v=np.real(V[:,i]); o.append('  eigenvalue %.4f vector dx %.2f phi %.2f dphi %.2f a %.2f da %.2f'%(np.real(ev[i]),*v))
        n_=np.zeros(22); n_[0]=v[0];n_[3]=v[1];n_[4]=v[2];n_[[5,7,9,11]]=v[3];n_[[6,8,10,12]]=v[4]; n_/=np.linalg.norm(n_)
        for s in(1,-1):
            zz,e=solve(z+.05*s*n_,p,'B',tg=n_,z0=z+.05*s*n_)
            if e>1e-8: o.append('  switch failed'); continue
            def st(zn,pp,L):
                q=S(zn,pp)[1]
                if q[0]<-1e-4: return 'pull'
                if abs(q[1])>6: return '|v|>6'
            L,w_=run2(zz,p,'B',t0=n_*s,ds=.01,nmax=500,stop=st,dsmax=.05); q=np.array([S(a_,b_)[1] for a_,b_ in L]); sp=[sep(a_[0]) for a_ in L]
            o.append('  bound from PIP: %s n%d mean speed %.3f..%.3f E %.3f..%.3f sep %.3f->%.3f (max %.3f) minF %.1e'%(w_,len(L),q[:,1].min(),q[:,1].max(),q[:,6].min(),q[:,6].max(),sp[0],sp[-1],max(sp),q[:,0].min()))
    return '\n'.join(o)
if __name__=='__main__':
    with Pool(5) as P:
        for s in P.imap(go,[(10,20,J,1,0,.5,1) for J in (.3,.24,.2,.15)]+[(10,20,.2,.65,0,.5,1)]): print(s,flush=True)
