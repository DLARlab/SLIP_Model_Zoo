"""what the near-walk at (10,20,1,0.8), v 0.389 belongs to"""
from track import *
out=pickle.load(open('carry2.pkl','rb'))
for a,z,k in out:
    if z is None: continue
    if .3<k['v']<.6 and k['minF']>-1e-3 and (abs(k['hind']-.5)>.004 or abs(k['fore']-.5)>.004) and k['hind']>.004 and k['fore']>.004:
        p=np.r_[a[2],0,.5,1.]; 
        def stop(zn,pp,L):
            st=S(zn,pp)[1]
            if st[0]<-.01: return 'pull'
            if min(st[7:15])<-.01: return 'graze'
        for s in(1,-1):
            L,w=run2(z,p,'G',dirn=s,ds=.005,nmax=250,dsmax=.03,stop=stop)
            print(a[:2],a[2],w,len(L)); 
            for i in np.unique(np.linspace(0,len(L)-1,7).astype(int)): print('  %3d '%i+line(desc(*L[i])))
        break
