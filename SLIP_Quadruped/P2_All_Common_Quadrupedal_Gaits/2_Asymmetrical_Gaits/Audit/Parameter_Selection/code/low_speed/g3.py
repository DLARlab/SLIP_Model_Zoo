from find import *
def job(a):
    st,z,p,s=a
    def stop(zn,pp,X):
        q=S(zn,pp)[1]
        if q[0]<-1e-3: return 'pull'
        if q[1]>15: return 'v>15'
        if len(X)>20:
            if np.linalg.norm(asym(zn,'H'))<.01: return 'hind pair closes'
            if np.linalg.norm(asym(zn,'F'))<.01: return 'fore pair closes'
            if len(X)>60 and np.linalg.norm(inv(zn,pp)[:4]-inv(*X[0])[:4])<.01: return 'closed?'
    L,w=run2(z,p,'G',up=(1,s),ds=.01,nmax=2500,stop=stop,dsmax=.05); return st,s,w,np.array([np.r_[inv(*x),sep(x[0]),flights(x[0])] for x in L]),L
if __name__=='__main__':
    out=pickle.load(open('rnd2.pkl','rb')); J=[]
    for st,ll in(('65',.65),('70',.7)):
        p=np.r_[10,20,.85,ll,0,.5,1.,0]; z,k=min([r for r in out[st] if r[1][2]>.4 and .08<r[1][3]<.2 and r[1][1]>4],key=lambda r:r[1][1]); print(st,k.round(3)); J+=[(st,z,p,s) for s in(1,-1)]
    with Pool(4) as P: R_=P.map(job,J,chunksize=1)
    pickle.dump(R_,open('g3.pkl','wb'))
    for st,s,w,T,L in R_:
        print('##',st,s,w,len(T),'all retract',(T[:,6]<0).all(),'v %.3f..%.3f'%(T[:,1].min(),T[:,1].max()))
        for k in sorted(set(np.linspace(0,len(T)-1,14).astype(int))): print('    %4d v %.3f E %.3f T %.3f aH %.3f aF %.3f sep %.3f fl %d'%(k,T[k,1],T[k,4],T[k,0],T[k,2],T[k,3],T[k,9],T[k,10]))
