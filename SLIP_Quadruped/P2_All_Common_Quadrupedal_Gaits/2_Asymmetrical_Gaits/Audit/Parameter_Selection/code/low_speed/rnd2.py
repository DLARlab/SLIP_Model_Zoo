"""random search for low-speed gaits: random phase of every leg, random start orbit, fixed speed"""
import sys,os; from find import *
def base(st):
    ll=.65 if st=='65' else .7; T1=pickle.load(open('tr1.pkl','rb')); g={a:L for a,L,w in T1}; out=pickle.load(open('find.pkl','rb')); B=[]
    B+=[x for x in L_of(st,'C2_BG2')[::6] if .2<S(*x)[1][1]<4]; B+=[x for x in g[(ll,'F',1.6,.39 if st=='65' else .38,1)][:200:8]]
    B+=[x for x in (g[(.65,'H',.528,.183,1)][::20] if st=='65' else L_of(st,'C2_HG2',kind='H')[::30])]
    p=np.r_[10,20,.85,ll,0,.5,1.,0]; B+=[(r[0],p) for k,r in out[st] if k=='G' and r[1][1]<4][::20]
    return B
def one(a):
    st,seed=a; r=np.random.default_rng(seed); z,p=BB[st][r.integers(len(BB[st]))]; T=z[21]
    d=r.uniform(-.5,.5,4)*r.choice([.3,.6,1.]); 
    o=traj(z,p,0.01); z2=z.copy()
    for leg in range(4):
        z2[13+2*leg]+=d[leg]*T; z2[14+2*leg]+=d[leg]*T; tt=(-d[leg]*T)%T
        z2[5+2*leg]=np.interp(tt,o[:,0],o[:,7+2*leg]); z2[6+2*leg]=np.interp(tt,o[:,0],o[:,8+2*leg])
    z2[0]=r.uniform(1.,5.); z2[3]*=r.uniform(-.5,1.2); z2[4]*=r.uniform(-.5,1.2)
    tg=np.zeros(22); tg[0]=1
    try:
        zz,e=solve(z2,p,'G',tg=tg,z0=z2,it=30)
        if e>1e-8: return None
        T=zz[21]; du=[duty(zz,i) for i in range(4)]
        if T<.4 or T>2.5 or min(du)<.05 or max(du)>.95: return None
        k=inv(zz,p)
        if k[5]<-1e-3 or k[7]<-1e-3 or k[8]<-1e-3: return None
        return zz,k
    except Exception: return None
BB=pickle.load(open('bb.pkl','rb')) if os.path.exists('bb.pkl') else {}
for _s in BB:
    BB[_s]=[b for b in BB[_s] if S(*b)[1][1]>.8]
    for _b,_k in(('C2_HG2','H'),('C2_FG2_L','F'),('C2_FG2_H','F')): BB[_s]+=[x for x in L_of(_s,_b,kind=_k)[::10] if S(*x)[1][1]<5]
if __name__=='__main__':
    n=int(sys.argv[1]); out={}
    with Pool(17) as P:
        for st in('65','70'):
            R_=[r for r in P.imap_unordered(one,[(st,10**6+i) for i in range(n)],chunksize=100) if r]; out[st]=R_; print(st,len(BB[st]),'starts',len(R_),'solved',flush=True)
            G=[r for r in R_ if .02<r[1][2]<.48 and .02<r[1][3]<.48]; U=uniq(G,.04); print('  both pairs open and not half a stride apart:',len(G),'distinct',len(U))
            for z,k in U: print('   v %.3f E %.3f T %.3f aH %.3f aF %.3f (%.3f %.3f) minF %.3f ret %.2f sep %.3f fl %d'%(k[1],k[4],k[0],k[2],k[3],asym(z,'H')[2],asym(z,'F')[2],k[5],k[6],sep(z),flights(z)))
    pickle.dump(out,open('rnd2.pkl','wb'))
