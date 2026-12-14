import pickle; from grid import *; from rep import ld
np.set_printoptions(precision=3,suppress=True,linewidth=200)
out=pickle.load(open('homlow.pkl','rb'))
# known branches for identification: invariant (T, v, sorted asym)
def key(z,p):
    q=S(z,p,hs(z[0])/2)[1]; return np.r_[z[21],q[1],abs(asym(z,'H')[2]),abs(asym(z,'F')[2]),q[0],max(q[2:6])]
K={}
for st,ll in(('65',.65),('70',.7)):
    K[ll]={b:np.array([key(R_[:22,c],R_[22:29,c]) for c in range(0,R_.shape[1])]) for b,R_ in((b,ld(st,b)) for b in('C2_BG2','C2_HG2','C2_FG2_L','C2_FG2_H','C2_GG2'))}
pickle.dump(K,open('known.pkl','wb'))
seen={}
for k,z,w in out:
    if z is None: continue
    ll=k[5]; p=np.array([10,20,.85,ll,0,.5,1.]); kk=key(z,p)
    d={b:np.min(np.linalg.norm((K[ll][b]-kk)[:,:4],axis=1)) for b in K[ll]}; b=min(d,key=d.get)
    op=k[2]; am=(kk[2] if op=='H' else kk[3] if op=='F' else min(kk[2],kk[3]))
    tag=b if d[b]<.03 else 'NEW'
    seen.setdefault((ll,op,tag),[]).append((kk,k,am))
for s in sorted(seen):
    L=seen[s]; A=np.array([x[0] for x in L]); print(s,len(L),'v %.2f..%.2f'%(A[:,1].min(),A[:,1].max()))
    if s[2]=='NEW':
        u=[]
        for a in A[np.argsort(A[:,1])]:
            if not u or min(np.linalg.norm(a[:4]-b[:4]) for b in u)>.05: u.append(a)
        for a in u: print('    T %.3f v %.3f aH %.3f aF %.3f minF %.3f ret %.2f'%tuple(a))
