"""lowest speed of BG2 with every leg pushing, along two paths"""
from lib import *
from tree import *
from multiprocessing import Pool
def one(par):
    p=np.array(par,float); z=get('B2',p,'B')
    if z is None: return par,None
    def st(zn,pp,L):
        q=S(zn,pp)[1]
        if q[1]<0: return 'v=0'
        if q[0]<-1e-5: return 'pull'
    L,w=run2(z,p,'B',up=(1,-1),ds=.01,nmax=900,stop=st,dsmax=.02); q=S(*L[-1])[1]; return par,(w,max(0.,float(q[1])),float(sep(L[-1][0])),float(q[6]))
if __name__=='__main__':
    P1=[(10,20,round(j,3),round(.8+.2*(j-1),4),0,.5,1.) for j in np.r_[1,1.01,1.02,1.03,1.04,1.05,np.arange(1.1,2.01,.1)]]; P2=[(10,round(k,2),2,1,0,.5,1.) for k in np.r_[10:13,12.5,13,13.25,13.5,14:21]]
    with Pool(3) as P: out=P.map(one,P1+P2,chunksize=1)
    pickle.dump(out,open('bg2low.pkl','wb'))
    for o in out: print(o[0][:4],o[1])
