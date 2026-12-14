from track import *
import glob
o=pickle.load(open('track_s80_J1.pkl','rb')); P=[np.round(a[0][2],3) for a in o]
for k,(p,L,w) in enumerate(o):
    if abs(p[2]-1.3)<1e-6:
        z,q=o[k-1][1][len(o[k-1][1])//2]
        for f in (.5,.35,.65,.25,.75,.15,.85):
            z,q=o[k-1][1][int(f*len(o[k-1][1]))]; zs,e=solve(z,np.r_[p[:7],q[7]],'G',it=20)
            if e<1e-8 and min(np.abs(off(zs)))>.004:
                L2,w2=arc(zs,np.r_[p[:7],q[7]],ds=.002,dsmax=.01,nmax=600); print(p[:4],f,summ(L2,w2)); 
                if (tab(L2)[:,3]>0).sum()>10: o[k]=(p,L2,w2); break
pickle.dump(o,open('track_s80_J1.pkl','wb'))
