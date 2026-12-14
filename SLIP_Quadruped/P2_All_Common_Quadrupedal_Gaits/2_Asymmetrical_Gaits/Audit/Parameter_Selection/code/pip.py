import sys
from cont import *
from multiprocessing import Pool
# PIP orbit at apex height h: free fall then stance on 4 legs (total stiffness from traj); solve with Newton in PK subspace, dx=0
def pipseed(par,h):
    # z: dx y dy phi dphi (aBL daBL aFL daFL aBR daBR aFR daFR) E8 T ; stance period guess with k_tot=4*kl (found by fit)
    best=None
    for kt in (par[0]*4,par[0]*2,par[0]):
        w=np.sqrt(kt); vtd=np.sqrt(2*(h-1)); tf=vtd
        A=np.hypot(1/kt,vtd/w); ts=2*(np.pi-np.arctan2(vtd/w,1/kt))/w
        z=np.zeros(22); z[1]=h; z[13:21:2]=tf; z[14:21:2]=tf+ts; z[21]=2*tf+ts
        zz,n=solve(z,par,'PK'); 
        if n<1e-8 and abs(zz[0])<1e-6 and abs(zz[1]-h)<.2: return zz,n
    return None,None
def odd(M):
    Ms=sym(M); # dx,y,dy,phi,dphi,aB,daB,aF,daF
    Q=np.zeros((9,5)); Q[0,0]=1;Q[3,1]=1;Q[4,2]=1;Q[5,3]=Q[7,3]=1;Q[6,4]=Q[8,4]=1
    Pi=Q.copy(); Pi[5:]*=.5
    return Pi.T@Ms@Q, np.abs(Ms@Q-Q@(Pi.T@Ms@Q)).max()
def go(c):
    par=np.array([*c,1,0,.5,1],float); out=[]
    for h in np.r_[np.linspace(1.002,1.1,50),np.linspace(1.11,2.2,55),np.linspace(2.25,14,80)]:
        z,n=pipseed(par,h)
        if z is None: continue
        M=mono(z,par); O,err=odd(M); ev,V=np.linalg.eig(O); 
        st=S(z,par)[1]
        out.append([z[1],st[6],z[21],np.linalg.det(np.eye(5)-O),err,np.abs(ev).max()]+[chi1(O)])
    return c,np.array(out)
if __name__=='__main__':
    cases=[(10,20,J) for J in (.3,.5,.7,.8,.9,1.,1.2,2)]+[(10,10,J) for J in (.5,.8,1.1,2)]+[(15,20,J) for J in(.5,.8,2)]
    with Pool(16) as P: out=P.map(go,cases,chunksize=1)
    for c,T in out:
        if len(T)==0: print(c,'none'); continue
        x=T[:,6]; d=T[:,3]
        print(c,len(T),'h %.3f-%.2f T %.2f-%.2f err %.0e'%(T[0,0],T[-1,0],T[0,2],T[-1,2],T[:,4].max()),'| det0?',np.abs(d).max().round(6),'| chi1 zeros at E',zc(T,x,1e9,1),'T',zc(T,x,1e9,2))
