import pickle,sys; from tree import *; from rep import ld
np.set_printoptions(precision=3,suppress=True,linewidth=220)
def lam2(a): return lam(*a)
def desc(z,p):
    q=S(z,p)[1]; return 'v %.4f E %.4f T %.4f aH %.3f aF %.3f sep %.3f ret %.2f (%.2f %.2f %.2f %.2f) minF %.3f'%(q[1],q[6],z[21],asym(z,'H')[2],asym(z,'F')[2],sep(z),max(q[2:6]),q[2],q[3],q[4],q[5],q[0])
def gal(a):
    """trace gallop from z of kind, both senses are images; also return it"""
    zb,pb,kind,pair=a; n_=nullv(zb,pb,pair); r=[]
    for amp in(.02,.05,.01):
        zz,e=off(zb,pb,'G',kind,n_,amp)
        if e<1e-8: break
    else: return None,'off failed'
    def stop(zn,pp,L):
        st=S(zn,pp)[1]
        if len(L)>12:
            if meet(L,'F'): return 'fore pair closes'
            if meet(L,'H'): return 'hind pair closes'
        if st[0]<-1e-3: return 'pull'
        if st[1]>15: return 'v>15'
        if st[1]<-.05: return 'v<0'
    return run2(zz,pb,'G',t0=n_,ds=.01,nmax=1500,stop=stop,dsmax=.05)
if __name__=='__main__':
    R_=pickle.load(open('tr1.pkl','rb')); P=Pool(17); out={}
    for a,L,w in R_:
        if a[:4] not in((.65,'F',1.6,.39),(.70,'F',1.6,.38),(.65,'H',.528,.183)) or (a[1]=='H' and a[4]<0): continue
        K=a[1]; M=np.array(P.map(lam2,L,chunksize=8)); c=M[:,0 if K=='F' else 1]; pr='H' if K=='F' else 'F'
        V=np.array([S(z,p)[1] for z,p in L]); ret=V[:,2:6].max(1); ok=(ret<0)&(V[:,0]>-1e-4)
        print('##',a,w,len(L),'retracting v %.3f..%.3f (%d)'%(V[ok,1].min(),V[ok,1].max(),ok.sum()),'lam%s range %.2f %.2f'%(pr,c.min(),c.max()))
        X=crossings(L,c,K); job_=[(z,p,K,pr) for z,p in X]; T=P.map(gal,job_,chunksize=1)
        for (z,p),(G,w2) in zip(X,T):
            print('  lam%s=1 at'%pr,desc(z,p))
            if not G: print('     ',w2); continue
            VG=np.array([S(q,pp)[1] for q,pp in G]); okg=(VG[:,2:6].max(1)<0)
            print('      gallop: %s, %d points, v %.3f..%.3f, retracting %d %s'%(w2,len(G),VG[:,1].min(),VG[:,1].max(),okg.sum(),'v %.3f..%.3f'%(VG[okg,1].min(),VG[okg,1].max()) if okg.any() else ''))
            print('      end:',desc(*G[-1]))
            out[(a,round(float(S(z,p)[1][1]),4))]=(z,p,G,w2)
    pickle.dump(out,open('cr1.pkl','wb'))
