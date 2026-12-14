import sys; sys.path.insert(0,'.')
import pickle,numpy as np; from scipy.io import savemat
g=pickle.load(open('g3.pkl','rb')); o={}
for st,s,w,T,L in g:
    if st=='70' and s==1:
        X=np.array([x[0] for x in L]).T; P=np.array([x[1][:7] for x in L]).T; o['loop']=np.vstack([X,P]); print(st,w,o['loop'].shape,P[:,0])
g=pickle.load(open('gn2.pkl','rb'))
for a,i,L,w in g:
    if a[0]=='70' and 'small' in w:
        X=np.array([x[0] for x in L]).T; P=np.array([x[1][:7] for x in L]).T; o['gn2']=np.vstack([X,P]); print(a,w,X.shape)
savemat('/'.join(sys.argv[0].split('/')[:-1])+'/gal70.mat',o)
