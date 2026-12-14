"""follow the low-speed F branch and the low H branch in leg length (J .85): where do they join F2_L / HG2?"""
import sys; from find import *
from homlow import carry
P1=lambda q: np.array([10,20,q[1],q[0],0,.5,1.])
def carry2(z,pa,pb,kind,op,n=10):
    t=0.;dt=1./n
    while t<1-1e-12:
        tt=min(1,t+dt); p=pa+(pb-pa)*tt; tg=np.zeros(22); a,b=((13,17) if op=='H' else (15,19)); tg[a]=1;tg[b]=-1
        zz,e=solve(z,p,kind,tg=tg,z0=z,it=14)
        if e<1e-8 and np.linalg.norm(zz-z)<.4: z=zz;t=tt;dt*=1.5
        else:
            dt/=2
            if dt<1e-3: return None
    return z
def go(a):
    ll,op,z,p0,vmx=a; p1=np.r_[P1(ll),p0[7]]; z=carry2(unwrap(z,op),p0,p1,op,op)
    if z is None: return ll,op,None
    r=[]
    for s in(-1,1):
        def stop(zn,pp,L):
            st=S(zn,pp)[1]
            if len(L)>12 and meet(L,op): return 'pair closes'
            if st[0]<-1e-3: return 'pull'
            if st[1]>vmx: return 'v>%g'%vmx
            if st[1]<-.05: return 'v<0'
            if len(L)>60 and np.linalg.norm(inv(zn,pp)[:4]-inv(*L[0])[:4])<.015: return 'closed'
        L,w=run2(z,p1,op,up=(1,s),ds=.01,nmax=1800,stop=stop,dsmax=.06)
        if not L: r.append((s,w)); continue
        V=np.array([inv(*x) for x in L]); ok=V[:,6]<0; i=np.where(np.diff(np.r_[0,ok.astype(int),0]))[0]
        r.append((s,w,len(L),'v %.2f..%.2f'%(V[:,1].min(),V[:,1].max()),'end v %.3f'%V[-1,1],'retr',[(round(V[a,1],2),round(V[a:b,1].min(),2),round(V[a:b,1].max(),2)) for a,b in zip(i[::2],i[1::2])]))
    return ll,op,r
if __name__=='__main__':
    T1=pickle.load(open('tr1.pkl','rb')); g={a:L for a,L,w in T1}; zF,pF=g[(.7,'F',1.6,.38,-1)][0]; pF=np.r_[pF[:7],pF[7] if len(pF)>7 else 0.]; H=L_of('70','C2_HG2',kind='H'); v=np.array([S(*x)[1][1] for x in H[:460]]); zH,pH=H[int(np.argmin(abs(v-1.6)))]
    lls=[(a,b) for a in(.75,.78,.8,.825) for b in(.85,.9,.95,1.,1.02)]
    J=[(l,'F',zF,pF,14) for l in lls]
    with Pool(17) as P:
        for ll,op,r in sorted(P.map(go,J,chunksize=1),key=lambda x:(x[1],x[0])):
            print(op,ll); 
            if r is None: print('   not carried'); continue
            for x in r: print('   ',*x)
