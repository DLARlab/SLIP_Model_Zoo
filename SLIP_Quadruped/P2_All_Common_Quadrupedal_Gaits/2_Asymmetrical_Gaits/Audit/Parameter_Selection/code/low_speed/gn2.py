"""follow the gallop that leaves FG2_L near speed 6.2 (H crossing) at both lengths, and GG2 as a control"""
import pickle,sys; from det import *
def nul(z,p,kind,pair):
    """null vector of the antisymmetric block of one pair at a half-bound"""
    s,e=((5,9),(0,4)) if pair=='H' else ((7,11),(2,6)); J=Jac(z,p,hs(z[0])); Q=np.zeros((22,4))
    for j,(m,n) in enumerate([(s[0],s[1]),(s[0]+1,s[1]+1),(13+e[0],13+e[1]),(14+e[0],14+e[1])]): Q[m,j]=1;Q[n,j]=-1
    u,sv,vt=np.linalg.svd(J@Q); v=Q@vt[-1]; return v/np.linalg.norm(v),sv
def job(a):
    st,br,k,t,amp,s=a; L=L_of(st,br,kind='F'); z0,p=L[k]; z1,p1=L[k+1]; T,_=tangent(z0,p,'F'); 
    if T@(z1-z0)<0: T=-T
    f=lambda x: dets((solve(z0+x*T,p,'F',tg=T,z0=z0+x*T)[0],p))[0]
    a0,b0=0.,np.linalg.norm(z1-z0)*1.1; fa,fb=f(a0),f(b0)
    for _ in range(40):
        m=(a0+b0)/2; fm=f(m)
        if fm*fa>0: a0,fa=m,fm
        else: b0=m
    zc=solve(z0+a0*T,p,'F',tg=T,z0=z0+a0*T)[0]; n,sv=nul(zc,p,'F','H'); zg,e=solve(zc+amp*n,p,'G',tg=n,z0=zc+amp*n,it=20)
    i=(S(zc,p)[1][1],zc[21],sv[-2:],e)
    if e>1e-8: return a,i,[],'no solution'
    def stop(zn,pp,X):
        q=S(zn,pp)[1]
        if q[0]<-1e-3: return 'pull'
        if q[1]>15: return 'v>15'
        if q[1]<-.02: return 'v<0'
        if len(X)>20:
            A=asym(zn,'H'); B_=asym(zn,'F'); 
            if np.linalg.norm(A)<.01: return 'hind pair closes'
            if np.linalg.norm(B_)<.01: return 'fore pair closes'
    L,w=run2(zg,p,'G',ds=.01,nmax=3000,stop=stop,dsmax=.05,t0=n,dirn=1); 
    if len(L)>3:
        d=abs(asym(L[3][0],'H')[2])-abs(asym(L[0][0],'H')[2])
        if d<0: L,w=run2(zg,p,'G',ds=.01,nmax=3000,stop=stop,dsmax=.05,dirn=-1)
    return a,i,L,w
if __name__=='__main__':
    P=Pool(17); J=[]
    for st in('65','70'):
        L=L_of(st,'C2_FG2_L',kind='F'); D=np.array(P.map(dets,L,chunksize=8))
        for k in range(len(L)-1):
            if D[k,0]*D[k+1,0]<0: J+=[(st,'C2_FG2_L',k,0,.03,1)]
    R_=P.map(job,J,chunksize=1); pickle.dump(R_,open('gn2.pkl','wb'))
    for a,i,L,w in R_:
        print('##',a,'crit v %.4f T %.4f'%i[:2],i[2],'%.1e'%i[3],w,len(L))
        if not L: continue
        for k in sorted(set(np.linspace(0,len(L)-1,24).astype(int))):
            z,p=L[k]; q=S(z,p)[1]; print('   %4d v %.3f E %.3f T %.3f aH %.3f aF %.3f minF %.4f ret %.2f sep %.3f fl %d'%(k,q[1],q[6],z[21],asym(z,'H')[2],asym(z,'F')[2],q[0],max(q[2:6]),sep(z),flights(z)))
