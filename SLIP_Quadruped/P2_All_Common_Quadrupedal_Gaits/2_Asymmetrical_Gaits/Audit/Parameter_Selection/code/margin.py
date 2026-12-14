"""margins of P1: carry P1's own BG2 (v about 1.3, antiphase) to each neighbour at fixed speed, so that the seed cannot land on C1's BG"""
import sys
import tri,grid
from tri import *
P0=np.array([10,20,.85,.65,0,.5,1],float)
VX=np.zeros(22); VX[0]=1
def base():
    z=grid.get0('B2',P0,'B'); return z
grid.get0=grid.get
def carried(tag,p,kind):
    if tag!='B2': return grid.get0(tag,p,kind)
    z=base()
    # bring to v=1.3 on P1
    s=S(z,P0)[1][1]
    n=max(4,int(np.ceil(np.abs(np.log(p[:4]/P0[:4])).sum()/.01)))
    return homfix(z,P0,p,'B',VX,n)
grid.get=carried
def one(c):
    p=np.array([*c,0,.5,1],float); r=go(tuple(p)); 
    try:
        z=carried('B2',p,'B'); r['seed']=None if z is None else (round(float(S(z,p)[1][1]),3),round(float(sep(z)),3))
        if z is not None:
            def su(zn,pp,L):
                st=S(zn,pp)[1]
                if st[0]<-1e-4: return 'pull'
                if st[1]>9: return 'v>9'
                if len(L)>6 and sep(zn)<.004: return 'A'
            L,w=run2(z,p,'B',up=(1,1),ds=.02,nmax=600,stop=su,dsmax=.05); T=tab2(L); r['upend']=(w,round(float(T[-1,0]),3),'sepmin %.3f'%T[:,7].min())
    except Exception as e: r['upend']=repr(e)
    return r
if __name__=='__main__':
    cs=[(10,20,round(j,4),.65) for j in np.arange(.65,1.2001,.025)]+[(10,20,.85,round(l,4)) for l in (.5,.55,.575,.6,.7,.75,.775,.8,.85)]+[(k,20,.85,.65) for k in (7,8,9,11,12,13)]+[(10,k,.85,.65) for k in (12,14,16,24,28)]+[(9,20,.8,.65),(9,20,.8,.7),(10,17,.8,.65),(9,17,.8,.6),(10,20,.8,.6),(11,20,.8,.6),(11,20,.8,.65),(10,20,.9,.6),(10,23,.9,.6),(10,18,.8,.6),(10,18,.8,.65)]
    out=[]
    with Pool(14) as P:
        for r in P.imap_unordered(one,cs,chunksize=1): out.append(r); print(r['c'][:4],'done',flush=True)
    pickle.dump(out,open('margin.pkl','wb'))
    for r in sorted(out,key=lambda r:r['c']): print('seed',r.get('seed'),'up',r.get('upend')); show2(r)
