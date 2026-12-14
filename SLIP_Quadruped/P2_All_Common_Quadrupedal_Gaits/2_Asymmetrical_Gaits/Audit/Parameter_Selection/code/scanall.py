import scipy.io as sio, os, sys, pickle, warnings
from multiprocessing import Pool
from flq import *
warnings.filterwarnings('ignore')
root='/Users/nanyoujiayu/Documents/GitHub/SLIP_Quadruped/S2_Asymmetrical_Gaits_1D'
def pat(z):
    T=z[21]; E=z[13:21]%T
    def tog(i,j):
        a=abs(E[2*i]-E[2*j]);b=abs(E[2*i+1]-E[2*j+1]); return min(a,T-a)/T<1e-5 and min(b,T-b)/T<1e-5
    BL,FL,BR,FR=0,1,2,3
    if tog(BL,BR) and tog(FL,FR): return 'PK' if tog(BL,FL) else 'B'
    if tog(BL,BR): return 'F'
    if tog(FL,FR): return 'H'
    if tog(BL,FL) and tog(BR,FR): return 'APC'
    if tog(BL,FR) and tog(BR,FL): return 'ATR'
    return 'G'
def ms(z):
    T=z[21];E=z[13:21]%T
    def mid(i): return (E[2*i]+((E[2*i+1]-E[2*i])%T)/2)
    h=np.angle(np.exp(2j*np.pi*mid(0)/T)+np.exp(2j*np.pi*mid(2)/T)); f=np.angle(np.exp(2j*np.pi*mid(1)/T)+np.exp(2j*np.pi*mid(3)/T))
    return ((f-h)/(2*np.pi))%1
def work(path):
    try: m=sio.loadmat(path)['results'].astype(float)
    except Exception as e: return None
    if m.ndim!=2 or m.shape[0]!=29: return None
    N=m.shape[1]; step=max(1,N//400); idx=np.unique(np.r_[0:N:step,N-1]); out=[];t=None
    for j in idx:
        z=m[:22,j].copy();p=m[22:,j].copy()
        try:
            r,st=S(z,p,0.02); 
            if not np.all(np.isfinite(r)): continue
            pt=pat(z); row=[j,np.abs(r).max(),z[0],st[1],st[6],z[21],st[0],max(st[2:6]*np.sign(st[1]+1e-12)),min(st[7:11]),min(st[11:15]),ms(z)]
            if pt in('B','PK'):
                J=Jac(z,p,hs(z[0])); M=mono(z,p,J); a,b=anti(M); ts,t,_=ttau(z,p,J,t); row+=[a,b,ts]
            else: row+=[np.nan]*3
            out.append((pt,row))
        except Exception: pass
    if not out: return None
    from collections import Counter
    return dict(path=os.path.relpath(path,root),p=m[22:,0],N=N,pat=Counter(o[0] for o in out).most_common(1)[0][0],pats=[o[0] for o in out],D=np.array([o[1] for o in out]),Z=m[:22,idx] if len(out)==len(idx) else m[:22,[int(o[1][0]) for o in out]])
if __name__=='__main__':
    fs=[os.path.join(d,f) for d,_,ff in os.walk(root) for f in ff if f.endswith('.mat')]
    with Pool(16) as P: res=[x for x in P.imap_unordered(work,fs,chunksize=4) if x]
    pickle.dump(res,open('scan.pkl','wb')); print(len(fs),len(res))
