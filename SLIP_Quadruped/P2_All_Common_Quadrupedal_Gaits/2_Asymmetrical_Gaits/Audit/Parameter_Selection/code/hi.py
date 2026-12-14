import sys
from grid import *
def go(J):
    p=np.array([10,20,J,1,0,.5,1],float); z=get('B2',p,'B')
    def su(zn,pp,L):
        st=S(zn,pp)[1]
        if st[0]<-1e-3: return 'pull'
        if len(L)>50 and st[1]<8 and max(S(a,b)[1][1] for a,b in L[-60::20])>st[1]+.5: return 'back below 8'
        if st[1]>30: return 'v>30'
    L,w=run2(z,p,'B',up=(1,1),ds=.02,nmax=1400,stop=su,dsmax=.08); T=tab2(L); 
    r=dict(J=J,why=w,n=len(L),vmax=T[:,0].max(),end=T[-1,[0,1,2,7,3]])
    i=np.where(((T[:-1,8]-1)*(T[1:,8]-1)<0)&(abs(T[:-1,8]-1)<1)&(abs(T[1:,8]-1)<1))[0]; r['H']=[(round(T[k,0],2),round(T[k,7],3),round(T[k,2],4)) for k in i]
    i=np.where(((T[:-1,9]-1)*(T[1:,9]-1)<0)&(abs(T[:-1,9]-1)<1)&(abs(T[1:,9]-1)<1))[0]; r['F']=[(round(T[k,0],2),round(T[k,7],3),round(T[k,2],4)) for k in i]
    # FG3 followed to its far end
    c=T[:,9]-1; k=[k for k in range(len(c)-1) if c[k]*c[k+1]<0 and T[k,0]<5][0]
    Lu,Tu=L[k-3:k+5],T[k-3:k+5]; v,zb,pb,n_,s=onto(Lu,Tu,'F',9)[0]; zp=zb+.03*n_; zz,e=solve(zp,pb,'F',tg=n_,z0=zp)
    def st3(zn,pp,L):
        if len(L)>12 and meet(L,'F'): return 'joins B'
        if S(zn,pp)[1][0]<-1e-3: return 'pull'
    L3,w3=run2(zz,pb,'F',t0=n_,ds=.02,nmax=1500,stop=st3,dsmax=.1); st=S(*L3[-1])[1]; vs=[S(a,b)[1][1] for a,b in L3]
    r['FG3']=(w3,len(L3),'from v %.3f'%v,'end v %.3f E %.2f T %.4f sep %.3f'%(st[1],st[6],L3[-1][0][21],sep(L3[-1][0])),'vmin %.3f vmax %.3f'%(min(vs),max(vs)),'max touchdown rate %.2f minF %.1e'%(max(max(S(a,b)[1][2:6]) for a,b in L3[::4]),min(S(a,b)[1][0] for a,b in L3[::4])))
    return r
if __name__=='__main__':
    with Pool(6) as P:
        for r in P.imap(go,[1.6,1.7,1.8,1.9]): print(*[f'{k}: {v}' for k,v in r.items()],sep='\n  ',flush=True)
