"""the second bound next to BIP / BG2: full trace, H and F crossings, meeting with BG2"""
import pickle,sys; from cr1 import *
def one(a):
    st,s=a; R_=ld(st,'BG0','C0/_Rays'); z=R_[:22,25];p=R_[22:29,25]
    z,e=solve(unwrap(z,'B'),p,'B')
    def stop(zn,pp,L):
        q=S(zn,pp)[1]
        if q[0]<-1e-3: return 'pull'
        if q[1]>15: return 'v>15'
        if q[1]<-.02: return 'v<0'
    L,w=run2(z,p,'B',up=(1,s),ds=.005,nmax=2500,stop=stop,dsmax=.05); return a,L,w
if __name__=='__main__':
    with Pool(17) as P:
        D={}
        for (st,s),L,w in P.map(one,[(st,s) for st in('65','70') for s in(-1,1)]): D[st,s]=(L,w)
        for st in('65','70'):
            L=D[st,-1][0][::-1]+D[st,1][0][1:]; print('##',st,D[st,-1][1],D[st,1][1],len(L)); T=np.array(P.map(tab2_,[(x,) for x in L],chunksize=4)) if 0 else tab2(L)
            for k in sorted(set(np.r_[0:len(L):40,len(L)-1])): print('   v %.4f E %.4f T %.4f minF %.4f ret %.2f sep %.4f lH %.3f lF %.3f chiS %.3f fl %d'%tuple(T[k,[0,1,2,3,4,7,8,9,10,11]]))
            for nm,j in(('H',8),('F',9)): 
                for z,p in crossings(L,T[:,j],'B'): print('  lam%s=1 at'%nm,desc(z,p))
            c=T[:,10]; i=np.where(c[:-1]*c[1:]<0)[0]; print('  S sign changes at v',np.round(T[i,0],3),'chi',np.round(c[i],3),np.round(c[i+1],3))
            D[st]=(L,T)
    pickle.dump(D,open('bnd2.pkl','wb'))
