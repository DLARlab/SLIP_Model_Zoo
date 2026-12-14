import pickle
from cont import *
def clear(z,p,marg=0.03):
    """min foot height of each swing leg away from its own TD/LO; returns (min clearance in the middle part of swing, fraction)"""
    o=traj(z,p,0.005); t=o[:,0]; T=z[21]; E=z[13:21]%T; out=[]
    for i in range(4):
        r=-p[5] if i%2==0 else 1-p[5]
        hf=o[:,3]+r*np.sin(o[:,5])-p[3]*np.cos(o[:,5]+o[:,7+2*i])
        sw=(T-((E[2*i+1]-E[2*i])%T)); ph=((t-E[2*i+1])%T)/sw   # 0..1 in swing
        m=ph<1
        x=hf[m]; q=ph[m]; k=np.argsort(q); x=x[k];q=q[k]
        # local interior minimum
        j=[a for a in range(2,len(x)-2) if x[a]<=x[a-1] and x[a]<x[a+1] and .1<q[a]<.9]
        out.append(min([x[a] for a in j],default=np.nan)); 
    return np.array(out)
if __name__=='__main__':
    for c,e,res in pickle.load(open('bip.pkl','rb')):
        if e is None: continue
        for w,L,T in res:
            s=[]
            for k in range(0,len(L),max(1,len(L)//14)):
                z,p=L[k]; cl=clear(z,p); s.append('E%.3f/T%.2f:%s'%(T[k,1],T[k,2],'-' if np.all(np.isnan(cl)) else '%.3f'%np.nanmin(cl)))
            print(c,w,' '.join(s))
