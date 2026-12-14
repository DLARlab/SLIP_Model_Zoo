import pickle,sys,os,time
from cont import *
from multiprocessing import Pool
def wr(x): return (x+.5)%1-.5
def asym(z,kind):
    """antisymmetric component of the hind (H) or fore (F) pair"""
    T=z[21]; a,b=((5,9),(0,4)) if kind=='H' else ((7,11),(2,6)); E=z[13:21]
    return np.array([z[a[0]]-z[a[1]],(z[a[0]+1]-z[a[1]+1])/5,wr((E[b[0]]-E[b[1]])/T),wr((E[b[0]+1]-E[b[1]+1])/T)])
def sep(z):
    T=z[21];E=z[13:21]%T
    def mid(i): return (E[2*i]+((E[2*i+1]-E[2*i])%T)/2)/T*2*np.pi
    h=np.exp(1j*mid(0))+np.exp(1j*mid(2)); f=np.exp(1j*mid(1))+np.exp(1j*mid(3))
    return abs(wr(np.angle(f/h)/2/np.pi))
def hom(z,p0,p1,kind,n=8):
    """parameter homotopy by min-norm Newton"""
    t=0.;dt=1./n; z=z.copy()
    while t<1-1e-12:
        tt=min(1,t+dt); p=p0+(p1-p0)*tt; zz,e=solve(z,p,kind,it=12)
        if e<1e-8 and np.linalg.norm(zz-z)<.5: z=zz;t=tt;dt*=1.5
        else:
            dt/=2
            if dt<1e-3: return None
    return z
SE=None
def seeds():
    global SE
    if SE is None: SE=pickle.load(open('seeds.pkl','rb'))
    return SE
def near(tag,p):
    L=seeds()[tag]; d=[np.abs(np.log(q[:4]/p[:4])*np.array([1,1,1,4])).sum() for q,z in L]; return [L[i] for i in np.argsort(d)]
def nrm(z,kind):
    """rescale an H gait back to a moderate hind spread so that it does not collapse on its parent"""
    return np.linalg.norm(asym(z,'H'))
def get(tag,p,kind):
    for q,z in near(tag,p)[:8]:
        z=unwrap(z,kind)
        for path in ([p],[np.r_[q[:2],p[2],q[3:]],p],[np.r_[p[:2],q[2],q[3:]],np.r_[p[:3],q[3:]],p],[np.r_[q[:3],p[3:]],p],[np.r_[q[0],p[1],q[2:]],p]):
            zz=z;qq=q
            for w in path:
                zz=hom(zz,qq,w,kind,12); qq=w
                if zz is None: break
            if zz is not None and (tag!='HG' or (.02<nrm(zz,kind)<.6 and sep(zz)<.12)): return zz
    return None
def meet(L,kind):
    a1,a2=asym(L[-2][0],kind),asym(L[-1][0],kind); d=a2-a1; n=d@d
    if n<1e-16: return False
    t=-(a1@d)/n
    return 0<=t<=1 and np.linalg.norm(a1+t*d)<0.15*np.linalg.norm(d)+1e-4
def follow(z,p,kind,up,nmax=900,ds=.01,dsmax=.05,vmax=12):
    """follow an H or F gait until the pair closes (parent reached), v=0, or pull"""
    st0={}
    def stop(zn,pp,L):
        st=S(zn,pp)[1]
        if len(L)>6 and meet(L,kind): return 'joins B'
        if st[1]<0.01: return 'v=0'
        if st[0]<-1e-4: return 'pull'
        if st[1]>vmax: return 'v>%g'%vmax
    L,w=run2(z,p,kind,up=up,ds=ds,nmax=nmax,stop=stop,dsmax=dsmax)
    if not L: return (w,np.nan,np.nan,0,np.nan,np.nan)
    ret=max(max(S(a,b)[1][2:6]) for a,b in L[::5]); zz,pp=L[-1]; st=S(zz,pp)[1]
    return (w,round(float(st[1]),3),round(float(sep(zz)),3),len(L),round(float(ret),2),round(float(st[6]),3))
def bg2low(p):
    z=get('B2',p,'B')
    if z is None: return None,None
    def sd(zn,pp,L):
        st=S(zn,pp)[1]
        if st[0]<-1e-6: return 'pull'
        if st[1]<0: return 'v=0'
        if st[1]>6: return 'v>6'
    Ld,w=run2(z,p,'B',up=(1,-1),ds=.01,nmax=500,stop=sd,dsmax=.04)
    Td=tab2(Ld) if Ld else None
    def su(zn,pp,L):
        st=S(zn,pp)[1]
        if st[1]>6: return 'v>6'
        if st[0]<-1e-4: return 'pull'
    Lu,wu=run2(z,p,'B',up=(1,1),ds=.02,nmax=300,stop=su,dsmax=.06); Tu=tab2(Lu) if Lu else None
    return (w,Ld,Td),(wu,Lu,Tu)
def onto(L,T,kind,col):
    """start an H/F gait at each sign change of lambda-1 along a bound"""
    out=[]; c=T[:,col]-1
    for k in np.where((c[:-1]*c[1:]<0)&(abs(c[:-1])<.5)&(abs(c[1:])<.5))[0]:
        if abs(L[k+1][1][7]-L[k][1][7])>1e-12 : zb,pb=L[k]
        else: zb=L[k][0]+(L[k+1][0]-L[k][0])*(-c[k]/(c[k+1]-c[k])); pb=L[k][1]
        zb,e=solve(zb,pb,'B'); M=mono(zb,pb); i=(5,6,9,10) if kind=='H' else (7,8,11,12)
        P=basis(kind); Jm=Jac(zb,pb,hs(zb[0]))@P
        # antisymmetric null vector
        Q=np.zeros((22,4)); a,b=((5,9),(0,4)) if kind=='H' else ((7,11),(2,6))
        for j,(m,n) in enumerate([(a[0],a[1]),(a[0]+1,a[1]+1),(13+b[0],13+b[1]),(14+b[0],14+b[1])]): Q[m,j]=1;Q[n,j]=-1
        u,s,vt=np.linalg.svd(Jac(zb,pb,hs(zb[0]))@Q); n_=Q@vt[-1]; n_/=np.linalg.norm(n_)
        v=S(zb,pb)[1][1]; out.append((v,zb,pb,n_,s[-1]))
    return out
def branch(zb,pb,n_,kind,amp=0.03,**kw):
    zp=zb+amp*n_; zz,e=solve(zp,pb,kind,tg=n_,z0=zp)
    if e>1e-8: return ('off fail',np.nan,np.nan,0,np.nan,np.nan)
    def stop(zn,pp,L):
        st=S(zn,pp)[1]
        if len(L)>12 and meet(L,kind): return 'joins B'
        if st[1]<0.01: return 'v=0'
        if st[0]<-1e-4: return 'pull'
        if st[1]>kw.get('vmax',9): return 'v>%g'%kw.get('vmax',9)
    L,w=run2(zz,pb,kind,t0=n_,ds=.01,nmax=kw.get('nmax',700),stop=stop,dsmax=.05)
    if not L: return (w,np.nan,np.nan,0,np.nan,np.nan)
    # make sure we moved away from the parent
    ret=max(max(S(a,b)[1][2:6]) for a,b in L[::5]); zz,pp=L[-1]; st=S(zz,pp)[1]
    return (w,round(float(st[1]),3),round(float(sep(zz)),3),len(L),round(float(ret),2),round(float(st[6]),3))
def case(c):
    t0=time.time(); p=np.array([*c,1,0,.5,1],float) if len(c)==3 else np.array(c,float); r={'c':c}
    try:
        d,u=bg2low(p)
        if d is None: r['err']='no B2 seed'
        else:
            w,L,T=d; r['low']=(w,round(float(T[-1,0]),3),round(float(T[-1,7]),3),round(float(T[-1,1]),4))
            rr=np.where((T[:,4]>0))[0]; r['ret_v']=round(float(T[rr[0],0]),3) if len(rr) else None
            wu,Lu,Tu=u; r['up']=(wu,round(float(Tu[-1,0]),2)); 
            r['H']=zc(Tu,Tu[:,8]-1); r['F']=zc(Tu,Tu[:,9]-1); r['Flow']=zc(T,T[:,9]-1)
            r['Fb']=[(round(float(v),3),branch(zb,pb,n_,'F')) for v,zb,pb,n_,s in onto(Lu,Tu,'F',9)[:2]]
    except Exception as e: r['err']=repr(e)
    try:
        z=get('HG',p,'H')
        if z is None: r['HG']='no seed'
        else:
            z0=z; A=[follow(z0,p,'H',(1,s)) for s in (-1,1)]; r['HG']=A
    except Exception as e: r['HG']=repr(e)
    r['t']=round(time.time()-t0); return r
def show(r):
    print(r['c'],r.get('err',''),'| BG2 low',r.get('low'),'ret lost at v',r.get('ret_v'),'up',r.get('up'),'| lH=1',r.get('H'),'lF=1',r.get('F'),'low F',r.get('Flow'),'\n     F from BG2:',r.get('Fb'),'\n     HG1:',r.get('HG'),'%ds'%r['t'],flush=True)
if __name__=='__main__':
    if not os.path.exists('seeds.pkl'):
        R_=pickle.load(open('scan.pkl','rb')); SEED={'B2':[], 'HG':[]}
        for r in R_:
            p=np.array(r['p'],float); n=r['path'].split('/')[-1]; D=r['D']; Z=r['Z']
            if not(p[3]==1 and p[4]==0 and p[5]==.5 and p[6]==1 and np.isfinite(p[2])): continue
            s=np.minimum(D[:,10],1-D[:,10])
            if n.startswith('BD2') and r['pat']=='B' and 'B2' in n:
                k=np.where((s>.25)&(D[:,1]<1e-6))[0]
                if len(k): j=k[np.argmin(abs(D[k,3]-1.3))]; 
                if len(k) and abs(D[j,3]-1.3)<.5: SEED['B2'].append((p,Z[:22,j].copy()))
            if n.startswith('BD1') and r['pat']=='H' and 'HG' in n:
                a=np.array([np.linalg.norm(asym(Z[:22,j],'H')) for j in range(Z.shape[1])]); k=np.where((s<.04)&(a>.03)&(a<.3)&(D[:,3]>1.5)&(D[:,1]<1e-6))[0]
                if len(k): j=k[np.argmin(abs(a[k]-.1))]; SEED['HG'].append((p,Z[:22,j].copy()))
        pickle.dump(SEED,open('seeds.pkl','wb')); print({k:len(v) for k,v in SEED.items()})
    cases=eval(sys.argv[1]); out=[]
    with Pool(17) as P:
        for r in P.imap_unordered(case,cases,chunksize=1): out.append(r)
    for r in sorted(out,key=lambda r:r['c']): show(r)
    pickle.dump(out,open(sys.argv[2],'wb'))
