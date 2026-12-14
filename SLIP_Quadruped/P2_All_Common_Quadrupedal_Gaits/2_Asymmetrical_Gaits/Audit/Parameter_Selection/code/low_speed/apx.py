"""export traced branches on the apex section (dy=0, falling afterwards), origin as in the repository: 29xN"""
import pickle,sys,scipy.io as sio; from det import *
def apex(z,p,kind):
    """shift the origin to the highest apex of the stride and solve again with dy = 0"""
    o=traj(z,p,0.002); t=o[:,0]; y=o[:,3]; dy=o[:,4]; i=np.where((dy[:-1]>0)&(dy[1:]<=0))[0]
    if len(i)==0: return None
    k=i[np.argmax(y[i])]; w=dy[k]/(dy[k]-dy[k+1]); s=o[k,1:15]*(1-w)+o[k+1,1:15]*w; tau=t[k]*(1-w)+t[k+1]*w; T=z[21]
    zn=np.r_[s[1:],(z[13:21]-tau)%T,T]; zn[2]=0; pn=np.r_[p[:7],0.]; zn=unwrap(zn,kind); zz,e=solve(zn,pn,kind,it=20)
    zz[13:21]%=T
    return (zz,pn,e,np.abs(zz-np.r_[zn[:13],zn[13:21]%T,T])[:13].max()) if e<1e-8 else None
if __name__=='__main__':
    T1=pickle.load(open('tr1.pkl','rb')); g={a:L for a,L,w in T1}; D={}
    for st,ll in(('65',.65),('70',.7)):
        F=g[(ll,'F',1.6,.39 if st=='65' else .38,-1)][::-1]+g[(ll,'F',1.6,.39 if st=='65' else .38,1)][1:]
        sets={'FG2_low':F}; 
        if st=='65': sets['HG2_loop']=g[(.65,'H',.528,.183,1)]
        o={}
        for n,L in sets.items():
            kind=n[0]; V=np.array([S(*x)[1][1] for x in L]); L=[x for x,v in zip(L,V) if v<5]
            X=[apex(z,p,kind) for z,p in L]; bad=[i for i,x in enumerate(X) if x is None]; m=max(x[3] for x in X if x); print(st,n,len(L),'bad',len(bad),bad[:8],'max move %.2e'%m)
            o[n]=np.array([np.r_[x[0],x[1][:7]] for x in X if x]).T
        sio.savemat('seeds_%s.mat'%st,o)
