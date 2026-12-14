"""direct search: shift the two legs of a pair apart in time and solve, at fixed speed or fixed offset"""
import sys,pickle,itertools; from det import *
def shift(z,p,dH,dF):
    o=traj(z,p,0.005); t=np.r_[0,o[:,0]]; T=z[21]; s=np.vstack([np.r_[0,z[0:5],z[5:13]],o[:,1:15]]) if 0 else None
    z2=z.copy()
    for leg,d in((0,-dH/2),(2,dH/2),(1,-dF/2),(3,dF/2)):
        if d==0: continue
        z2[13+2*leg]+=d*T; z2[14+2*leg]+=d*T; tt=(-d*T)%T
        z2[5+2*leg]=np.interp(tt,o[:,0],o[:,7+2*leg]); z2[6+2*leg]=np.interp(tt,o[:,0],o[:,8+2*leg])
    return z2
def foot(z,p):
    """vertical speed of each foot at touchdown (must be < 0)"""
    o=traj(z,p,0.002); T=z[21]; r=[]
    for i in range(4):
        e=z[13+2*i]%T; k=np.searchsorted(o[:,0],e-1e-9); k=min(max(k-1,0),len(o)-1); s=o[k,1:15]; rr=-p[5] if i%2==0 else 1-p[5]
        r.append(s[3]+rr*np.cos(s[4])*s[5]+p[3]*np.sin(s[4]+s[6+2*i])*(s[5]+s[7+2*i]))
    return np.array(r)
def inv(z,p):
    q=S(z,p)[1]; return np.array([z[21],q[1],abs(asym(z,'H')[2]),abs(asym(z,'F')[2]),q[6],q[0],max(q[2:6]),min(q[7:11]),min(q[11:15])])
def job2(a):
    z,p,dH,dF,kind,mode=a
    try:
        z0=shift(z,p,dH,dF); z0=unwrap(z0,kind)
        tg=np.zeros(22)
        if mode=='v': tg[0]=1
        elif mode=='H': tg[13]=1;tg[17]=-1
        else: tg[15]=1;tg[19]=-1
        zz,e=solve(z0,p,kind,tg=tg,z0=z0,it=30)
        if e>1e-8: return None
        T=zz[21]; du=[duty(zz,i) for i in range(4)]
        if T<.4 or T>2.5 or min(du)<.05 or max(du)>.95: return None
        k=inv(zz,p)
        if k[5]<-2e-2 or k[7]<-1e-3: return None
        return zz,k
    except Exception: return None
def uniq(R_,tol=.02):
    U=[]
    for r in sorted([r for r in R_ if r],key=lambda r:r[1][1]):
        if not any(np.linalg.norm((r[1]-u[1])[:4])<tol for u in U): U.append(r)
    return U
if __name__=='__main__':
    P=Pool(17); T1=pickle.load(open('tr1.pkl','rb')); B=pickle.load(open('bnd2.pkl','rb')); g={a:L for a,L,w in T1}; out={}
    ds=[.1,.2,.3,.4,.5]
    for st,ll in(('65',.65),('70',.7)):
        src=[]; BG=L_of(st,'C2_BG2'); v=np.array([S(*x)[1][1] for x in BG])
        for x in np.r_[np.arange(.3,2,.15),np.arange(2,4.6,.3)]: src.append(('B',BG[int(np.argmin(abs(v-x)))]))
        F=g[(ll,'F',1.6,.39 if st=='65' else .38,-1)][::-1]+g[(ll,'F',1.6,.39 if st=='65' else .38,1)][1:]; F=[x for x in F if S(*x)[1][1]<3][::12]; src+=[('F',x) for x in F]
        H=g[(.65,'H',.528,.183,1)][::30] if st=='65' else [x for x in L_of(st,'C2_HG2',kind='H')[::40] if S(*x)[1][1]<4]; src+=[('H',x) for x in H]
        J=[]
        for k,(z,p) in src:
            if k=='B':
                for a,b in itertools.product(ds,ds): 
                    for s in(1,-1): J+=[(z,p,a,s*b,'G',m) for m in('v','H','F')]
                for a in ds: J+=[(z,p,a,0,'H',m) for m in('v','H')]+[(z,p,0,a,'F',m) for m in('v','F')]
            elif k=='F': J+=[(z,p,s*a,0,'G',m) for a in ds+[.04] for s in(1,-1) for m in('v','H','F')]
            else: J+=[(z,p,0,s*a,'G',m) for a in ds+[.04] for s in(1,-1) for m in('v','H','F')]
        R_=P.map(job2,J,chunksize=8); out[st]=[(j[4],r) for j,r in zip(J,R_) if r]; print('##',st,len(src),'starts',len(J),'runs',len(out[st]),'solved',flush=True)
        for kind in'HFG':
            U=uniq([r for k,r in out[st] if k==kind and r[1][1]<5 and (kind=='F' or r[1][2]>.01) and (kind=='H' or r[1][3]>.01)]); print('  kind',kind,len(U),'retracting',sum(u[1][6]<0 for u in U))
    pickle.dump(out,open('find.pkl','wb'))
