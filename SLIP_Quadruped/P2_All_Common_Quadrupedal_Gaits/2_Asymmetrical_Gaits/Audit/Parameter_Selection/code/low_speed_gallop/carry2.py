"""carry many slow gallops (J 2, 5, 20, 200; kl 2.5-10) to the three new sets: three paths, five held quantities"""
from track import *
MODES={'dx':[(0,1)],'H':[(13,1),(17,-1)],'F':[(15,1),(19,-1)],'T':[(21,1)],'min':None}
def carry(z,p0,pts,mode,n=25):
    pa=p0.copy()
    for pb in pts:
        t=0.;dt=1./n
        while t<1-1e-12:
            tt=min(1,t+dt); p=pa+(pb-pa)*tt; tg=None
            if MODES[mode]: 
                tg=np.zeros(22)
                for i,s in MODES[mode]: tg[i]=s
            zz,e=solve(z,p,'G',tg=tg,z0=z if tg is not None else None,it=14)
            if e<1e-8 and np.linalg.norm(zz-z)<.4 and zz[21]>.3: z=zz;t=tt;dt*=1.5
            else:
                dt/=2
                if dt<1e-3: return None,np.round(pa+(pb-pa)*t,3)
        pa=pb
    return z,pa
def job(a):
    f,j,tgt,path_,mode=a; R_=load(LS+f+'.mat'); z=unwrap(R_[:22,j],'G'); p=np.r_[R_[22:,j][:7]]; p1=np.r_[tgt,0,.5,1.]
    m=p.copy()
    if path_=='J': m[:3]=p1[:3]
    if path_=='l': m[3]=p1[3]
    pts=[p1] if path_=='s' else [m,p1]
    try: zz,w=carry(z,p,pts,mode)
    except Exception as e: return a,None,repr(e)
    if zz is None: return a,None,w
    k=desc(zz,p1); return a,zz,k
if __name__=='__main__':
    F=['10_20_2/BD2_10_20_2_G2_LS_2','10_20_5/BD2_10_20_5_G2(part)','10_20_20/BD2_10_20_20_G2(part)','Stiffness_Change/BD2_10_20_200_G2','Linear_Stiffness_Change/BD2_10_20_2_G2','Linear_Stiffness_Change/x_10_2/BD2_10_10_2_G2','Linear_Stiffness_Change/x_10_2/BD2_5_10_2_G2','Swing_Stiffness_Change/BD2_2.5_5_2_G2']
    J=[]
    for f in F:
        n=load(LS+f+'.mat').shape[1]
        for j in np.unique(np.linspace(0,n-1,16).astype(int)):
            for tgt in((10,20,1,.8),(10,20,.85,.65),(10,20,.85,.7)):
                for q in 'sJl':
                    for m in MODES: J.append((f,j,tgt,q,m))
    print(len(J),flush=True)
    with Pool(9) as P: out=P.map(job,J,chunksize=4)
    pickle.dump(out,open('carry2.pkl','wb'))
    for tgt in((10,20,1,.8),(10,20,.85,.65),(10,20,.85,.7)):
        R_=[(a,z,k) for a,z,k in out if a[2]==tgt]; G=[r for r in R_ if r[1] is not None]; g=[r for r in G if min(r[2]['hind'],r[2]['fore'])>.004]
        print('###',tgt,'starts',len(R_),'arrived',len(G),'still gallops',len(g),'slow (<3) gallops',sum(r[2]['v']<3 for r in g))
        U=[]
        for a,z,k in sorted(g,key=lambda r:r[2]['v']):
            s=np.array([k['v'],k['hind'],k['fore'],k['T']])
            if not any(np.linalg.norm(s-u)<.03 for u in U): U.append(s); print('  ',a[0].split('/')[-1],a[1],a[3],a[4],line(k))
