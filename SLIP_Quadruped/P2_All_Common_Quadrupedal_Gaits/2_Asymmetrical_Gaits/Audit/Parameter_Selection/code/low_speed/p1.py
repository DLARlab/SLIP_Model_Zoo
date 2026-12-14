"""daughter of the +1 crossing of BG2 near speed 0.25: switch branch, trace both ways, scan for H / F crossings"""
import pickle,sys; from det import *
def crit(BG,c0,c1):
    """locate where the smallest singular value (beyond the tangent) of the symmetric Jacobian vanishes; return (z,p,t,n)"""
    best=None
    for c in range(c0,c1+1):
        z,p=BG[c]; P=basis('B'); u,s,vt=np.linalg.svd(Jac(z,p,hs(z[0]))@P); 
        if best is None or s[-1]<best[0]: best=(s[-1],c,s[-3:])
    return best
def daughter(a):
    st,c,sg,r=a; BG=L_of(st,'C2_BG2'); z,p=BG[c]; z,p=resec(z,p,'B'); z,n=solve(z,p,'B'); P=basis('B')
    # walk to the critical orbit along the branch by golden search on the second-smallest singular value
    t,_=tangent(z,p,'B'); s2=lambda q: np.linalg.svd(Jac(q,p,hs(q[0]))@P)[1][-1]
    h=.005
    for _ in range(40):
        v=[s2(solve(z+d*t,p,'B',tg=t,z0=z+d*t)[0]) for d in(-h,0,h)]; k=int(np.argmin(v))
        if k==1: h/=2
        z=solve(z+(k-1)*h*t,p,'B',tg=t,z0=z+(k-1)*h*t)[0]
        if h<1e-5: break
    vt=np.linalg.svd(Jac(z,p,hs(z[0]))@P); N=P@vt[2][-2:].T; N,_=np.linalg.qr(N); n=N@np.array([-(N[:,1]@t),N[:,0]@t]) ; n/=np.linalg.norm(n)
    z0=z+sg*r*n; zd,e=solve(z0,p,'B',tg=n,z0=z0,it=20)
    info=(S(z,p)[1][1],S(z,p)[1][6],z[21],vt[1][-3:],e,np.linalg.norm(zd-z))
    if e>1e-8: return a,info,[],'no solution'
    def stop(zn,pp,L):
        q=S(zn,pp)[1]
        if q[0]<-1e-3: return 'pull'
        if q[1]>15: return 'v>15'
        if q[1]<-.02: return 'v<0'
    L,w=run2(zd,p,'B',ds=.004,nmax=3000,stop=stop,dsmax=.05,t0=None,dirn=1)
    L2,w2=run2(zd,p,'B',ds=.004,nmax=3000,stop=stop,dsmax=.05,dirn=-1)
    return a,info,[L,L2],(w,w2)
if __name__=='__main__':
    P=Pool(17)
    for st,c0,c1 in(('65',20,45),('70',15,40)): print(st,crit(L_of(st,'C2_BG2'),c0,c1))
    J=[(st,c,sg,r) for st,c in(('65',31),('70',26)) for sg in(1,-1) for r in(.01,.02,.04)]
    R_=P.map(daughter,J,chunksize=1); pickle.dump(R_,open('p1.pkl','wb'))
    for a,i,L,w in R_:
        print('##',a,'crit v %.4f E %.4f T %.4f'%i[:3],i[3],'res %.1e dist %.4f'%i[4:],w,[len(x) for x in L])
        for X in L:
            V=np.array([S(*x)[1][[1,6,0]].tolist()+[x[0][21],sep(x[0]),flights(x[0])] for x in X])
            for k in sorted(set(np.linspace(0,len(X)-1,8).astype(int))): print('      v %.4f E %.4f minF %.4f T %.4f sep %.4f fl %d'%tuple(V[k]))
