from lib import *
from tree import *
R_=sio.loadmat(O+'S2_Asymmetrical_Gaits_1D/10_10_2/BD1_10_10_2_HG.mat')['results'].astype(float); z,p=R_[:22,124],R_[22:,124]
def stop(zn,pp,L):
    st=S(zn,pp)[1]
    if st[0]<-.05: return 'pull'
    if st[1]<-.3: return 'v<-.3'
    if len(L)>12 and meet(L,'H'): return 'hind closes'
for s in(1,-1):
    L,w=run2(z,np.r_[p[:7]],'H',dirn=s,ds=.01,nmax=500,dsmax=.04,stop=stop); print(s,w,len(L))
    for i in np.unique(np.r_[np.linspace(0,len(L)-1,10).astype(int),len(L)-2]): print('  %3d '%i+line(desc(*L[i])),'lamF %.3f'%lam(*L[i])[1])
