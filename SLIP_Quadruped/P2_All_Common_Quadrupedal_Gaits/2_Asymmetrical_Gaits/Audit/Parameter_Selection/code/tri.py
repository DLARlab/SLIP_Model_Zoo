import sys
from grid import *
import grid
def homfix(z,p0,p1,kind,tg,n=10):
    t=0.;dt=1./n; z=z.copy()
    while t<1-1e-12:
        tt=min(1,t+dt); p=p0+(p1-p0)*tt; zz,e=solve(z,p,kind,tg=tg,z0=z,it=12)
        if e<1e-8 and np.linalg.norm(zz-z)<.5: z=zz;t=tt;dt*=1.5
        else:
            dt/=2
            if dt<1e-3: return None
    return z
TH=np.zeros(22); TH[5]=1;TH[9]=-1; TH/=np.sqrt(2)
def hg(p):
    for q,z in near('HG',p)[:6]:
        z=unwrap(z,'H'); zz=homfix(z,q,p,'H',TH)
        if zz is not None and sep(zz)<.12: return zz
    return None
# C1 bounding: seeds BG1 (sep .03-.2, v 4-6) kept apart from BG2
def c1seeds():
    if os.path.exists('c1seeds.pkl'): return pickle.load(open('c1seeds.pkl','rb'))
    R_=pickle.load(open('scan.pkl','rb')); o={'BG':[],'BE':[]}
    for r in R_:
        p=np.array(r['p'],float); n=r['path'].split('/')[-1]; D=r['D']
        if r['pat']!='B' or not n.startswith('BD1') or not np.isfinite(p[2]): continue
        for t in('BG','BE'):
            if '_'+t in n:
                s=np.minimum(D[:,10],1-D[:,10]); k=np.where((s>.02)&(s<.06)&(D[:,1]<1e-6)&(D[:,3]<8))[0]
                if len(k): j=k[np.argmin(abs(s[k]-.04))]; o[t].append((p,r['Z'][:22,j].copy()))
    pickle.dump(o,open('c1seeds.pkl','wb')); return o
TB=np.zeros(22)
def bound(t,p,Cs):
    """C1 bound near A: hold the hind-fore touchdown offset fixed during the homotopy"""
    L=Cs[t]; d=[np.abs(np.log(q[:4]/p[:4])*np.array([1,1,1,4])).sum()+10*abs(q[5]-p[5])+10*abs(q[6]-p[6]) for q,z in L]
    tg=np.zeros(22); tg[[13,17]]=1; tg[[15,19]]=-1; tg/=2
    for i in np.argsort(d)[:6]:
        q,z=L[i]; z=unwrap(z,'B'); zz=homfix(z,q,p,'B',tg)
        if zz is not None and .01<sep(zz)<.12: return zz
    return None
def c1(p,Cs):
    r={}
    for t in('BG','BE'):
        z=bound(t,p,Cs)
        if z is None: r[t]='no seed'; continue
        out=[]
        for s in(-1,1):
            def st(zn,pp,L):
                q=S(zn,pp)[1]
                if q[0]<-1e-4: return 'pull'
                if q[1]<.05: return 'v=0'
                if q[1]>9: return 'v>9'
                if len(L)>6 and sep(zn)<.004: return 'A'
            # direction by sep
            L,w=run2(z,p,'B',up=(1,s),ds=.01,nmax=500,stop=st,dsmax=.05); T=tab2(L); out.append((w,round(float(T[-1,0]),3),round(float(T[-1,7]),3),'H',zc(T,T[:,8]-1),'F',zc(T,T[:,9]-1),'ret' if T[:,4].max()<0 else 'NORET','sepmax %.3f'%T[:,7].max()))
        r[t]=out
    return r
def go(c):
    Cs=pickle.load(open('c1seeds.pkl','rb')); p=np.array(c,float); r={'c':c}; t0=time.time()
    try:
        d,u=bg2low(p); w,L,T=d; rr=np.where(T[:,4]>0)[0]; r['low']=(w,round(float(T[-1,0]),3),round(float(T[-1,7]),3)); r['ret_v']=round(float(T[rr[0],0]),3) if len(rr) else None
        wu,Lu,Tu=u; r['H']=zc(Tu,Tu[:,8]-1); r['F']=zc(Tu,Tu[:,9]-1); r['Fb']=[(round(float(v),3),branch(zb,pb,n_,'F')) for v,zb,pb,n_,s in onto(Lu,Tu,'F',9)[:1]]
    except Exception as e: r['err']=repr(e)
    try:
        z=hg(p); r['HG']='no seed' if z is None else [follow(z,p,'H',(1,s)) for s in(-1,1)]
    except Exception as e: r['HG']=repr(e)
    try: r['C1']=c1(p,Cs)
    except Exception as e: r['C1']=repr(e)
    r['t']=round(time.time()-t0); return r
def show2(r):
    print(r['c'][:4],r.get('err',''),'BG2 low',r.get('low'),'ret lost',r.get('ret_v'),'H',r.get('H'),'F',r.get('F'),'| F->',[(b[0],b[1][:3]) for b in r.get('Fb',[])],'| HG1',r['HG'] if isinstance(r['HG'],str) else [h[:3] for h in r['HG']],'%ds'%r['t'])
    if isinstance(r['C1'],str): print('   ',r['C1'])
    else:
        for k,v in r['C1'].items(): print('    C1',k,v)
if __name__=='__main__':
    c1seeds(); cases=eval(sys.argv[1]); out=[]
    with Pool(int(os.environ.get("NP","17"))) as P:
        for r in P.imap_unordered(go,cases,chunksize=1): out.append(r)
    for r in sorted(out,key=lambda r:r['c']): show2(r)
    pickle.dump(out,open(sys.argv[2],'wb'))
