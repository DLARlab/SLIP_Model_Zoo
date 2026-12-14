"""follow the uneven walks (both pairs nearly half a stride apart) that the random search found: do they become gallops?"""
from find import *
def job(a):
    st,z,p,s=a
    def stop(zn,pp,X):
        q=S(zn,pp)[1]
        if q[0]<-1e-3: return 'pull'
        if q[1]>8: return 'v>8'
        if q[1]<-.02: return 'v<0'
        if len(X)>20:
            if np.linalg.norm(asym(zn,'H'))<.01: return 'hind pair closes'
            if np.linalg.norm(asym(zn,'F'))<.01: return 'fore pair closes'
            if len(X)>60 and np.linalg.norm(inv(zn,pp)[:4]-inv(*X[0])[:4])<.01: return 'closed?'
    L,w=run2(z,p,'G',ds=.01,nmax=1500,stop=stop,dsmax=.04,dirn=s); return st,s,w,np.array([np.r_[inv(*x),sep(x[0]),flights(x[0])] for x in L]),L
if __name__=='__main__':
    out=pickle.load(open('rnd.pkl','rb')); J=[]; P=Pool(17)
    for st,ll in(('65',.65),('70',.7)):
        p=np.r_[10,20,.85,ll,0,.5,1.,0]; C=[(z,k) for z,k in out[st] if min(k[2],k[3])>.4 and max(abs(k[2]-.5),abs(k[3]-.5))>.015 and k[1]<3.8]; U=uniq(C,.03); print(st,len(C),'uneven, distinct',len(U))
        for z,k in U: J+=[(st,z,p,1),(st,z,p,-1)]
    R_=P.map(job,J,chunksize=1); pickle.dump(R_,open('wk.pkl','wb'))
    for st,s,w,T,L in R_:
        if len(T)==0: print(st,s,w); continue
        ok=(T[:,6]<0); m=np.minimum(T[:,2],T[:,3]); i=int(np.argmin(T[:,2]+T[:,3])); print(st,s,w,len(T),'v %.3f..%.3f aH %.3f..%.3f aF %.3f..%.3f'%(T[:,1].min(),T[:,1].max(),T[:,2].min(),T[:,2].max(),T[:,3].min(),T[:,3].max()),'retracting %d'%ok.sum(),('v %.2f..%.2f aH>=%.3f aF>=%.3f'%(T[ok,1].min(),T[ok,1].max(),T[ok,2].min(),T[ok,3].min())) if ok.any() else '')
