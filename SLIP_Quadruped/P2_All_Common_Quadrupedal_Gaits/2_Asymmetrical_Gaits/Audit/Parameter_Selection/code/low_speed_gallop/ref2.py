"""trace the reference slow gallop at (10,20,2,1) in both directions"""
from lib import *
from multiprocessing import Pool
import pickle
def desco(z,p):
    k=desc(z,p); return k
def go(a):
    f,j,sg=a
    R_=load(LS+f+'.mat'); z,p=R_[:22,j],R_[22:,j]
    def stop(zn,pp,L):
        st=S(zn,pp)[1]
        if st[0]<-.02: return 'pull'
        if min(st[7:15])<1e-3: return 'graze'
        if st[1]<.01: return 'v=0'
        if st[1]>4: return 'fast'
        ph,du=phases(zn); d=lambda a,b:abs((a-b+.5)%1-.5)
        if len(L)>8 and d(ph[0],ph[2])<2e-4 : return 'hind closed'
        if len(L)>8 and d(ph[1],ph[3])<2e-4 : return 'fore closed'
    L,w=run2(z,p,'G',dirn=sg,ds=.004,nmax=700,dsmax=.02,stop=stop)
    return a,L,w
if __name__=='__main__':
    J=[('10_20_2/BD2_10_20_2_G2_LS_2',40,1),('10_20_2/BD2_10_20_2_G2_LS_2',40,-1),('10_20_5/BD2_10_20_5_G2(part)',20,1),('10_20_5/BD2_10_20_5_G2(part)',20,-1),('10_20_20/BD2_10_20_20_G2(part)',20,1),('10_20_20/BD2_10_20_20_G2(part)',20,-1)]
    with Pool(6) as P:
        out=P.map(go,J)
    pickle.dump(out,open('ref2.pkl','wb'))
    for a,L,w in out:
        print('##',a,len(L),w)
        for i in np.unique(np.linspace(0,len(L)-1,10).astype(int)): print('  %3d '%i+line(desc(*L[i])))
