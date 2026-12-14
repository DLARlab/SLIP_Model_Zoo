import pickle,sys; from tree import *; from rep import ld
np.set_printoptions(precision=3,suppress=True,linewidth=220)
out=pickle.load(open('homlow.pkl','rb'))
def pick(ll,op,v,am):
    b=None
    for k,z,w in out:
        if z is None or k[5]!=ll or k[2]!=op: continue
        p=np.array([10,20,.85,ll,0,.5,1.]); q=S(z,p)[1]; a=abs(asym(z,op)[2]); d=abs(q[1]-v)+abs(a-am)
        if b is None or d<b[0]: b=(d,z,p)
    return b[1],b[2]
def tr(a):
    ll,op,v,am,s=a; z,p=pick(ll,op,v,am)
    def stop(zn,pp,L):
        st=S(zn,pp)[1]
        if len(L)>12 and meet(L,op): return 'pair closes'
        if len(L)>30:
            x=L[0][0]; 
            if st[1]<-0.05: return 'v<-.05'
        if st[0]<-1e-3: return 'pull'
        if st[1]>15: return 'v>15'
        if len(L)>60:
            i=lambda q,pq: np.r_[q[21],S(q,pq)[1][1],abs(asym(q,op))]
            if np.linalg.norm(i(zn,pp)-i(*L[0]))<.02 : return 'closed?'
    L,w=run2(z,p,op,up=(1,s),ds=.01,nmax=2500,stop=stop,dsmax=.05); return a,L,w
if __name__=='__main__':
    J=[(ll,op,v,am,s) for ll,op,v,am in((.65,'F',1.6,.39),(.70,'F',1.6,.38),(.65,'H',1.6,.168),(.65,'H',2.43,.497),(.65,'H',.528,.183),(.65,'H',3.185,.458),(.65,'H',2.967,.166),(.7,'H',.554,.124)) for s in(-1,1)]
    with Pool(16) as P: R_=P.map(tr,J,chunksize=1)
    pickle.dump(R_,open('tr1.pkl','wb'))
    for a,L,w in R_:
        if not L: print(a,w); continue
        print('##',a,w,len(L)); n=len(L)
        for k in sorted(set(np.linspace(0,n-1,14).astype(int))):
            z,p=L[k]; q=S(z,p)[1]; M=mono(z,p); l=anti(M)
            print('   %4d v %.3f E %.3f T %.3f aH %.3f aF %.3f sep %.3f minF %.4f ret %.2f fl %d duty %.2f %.2f %.2f %.2f lamOther %.3f'%(k,q[1],q[6],z[21],asym(z,'H')[2],asym(z,'F')[2],sep(z),q[0],max(q[2:6]),flights(z),duty(z,0),duty(z,1),duty(z,2),duty(z,3),l[0] if a[1]=='F' else l[1]))
