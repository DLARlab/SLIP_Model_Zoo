import pickle,sys; from cr1 import *
def dets(a):
    """smooth test functions: determinant of the hind / fore antisymmetric block of the residual Jacobian"""
    z,p=a; J=Jac(z,p,hs(z[0])); o=[]
    for s,e in(((5,9),(0,4)),((7,11),(2,6))):
        Q=np.zeros((22,4)); W=np.zeros((4,22))
        for j,(m,n) in enumerate([(s[0],s[1]),(s[0]+1,s[1]+1),(13+e[0],13+e[1]),(14+e[0],14+e[1])]): Q[m,j]=1;Q[n,j]=-1
        for j,(m,n) in enumerate([(e[0],e[1]),(e[0]+1,e[1]+1),(9+s[0],9+s[1]),(10+s[0],10+s[1])]): W[j,m]=.5;W[j,n]=-.5
        o.append(np.linalg.det(W@J@Q))
    q=S(z,p)[1]
    return np.r_[o,q[1],max(q[2:6]),min(q[7:11]),min(q[11:15]),q[0],q[6]]
def scan(name,L,kind,P,vmax=1e9):
    D=np.array(P.map(dets,L,chunksize=8)); v=D[:,2]; print('##',name,len(L),'v %.3f..%.3f'%(v.min(),v.max()))
    o=[]
    for nm,j in(('H',0),('F',1)):
        if (kind=='H' and nm=='H') or (kind=='F' and nm=='F') or kind=='G': continue
        for k in range(len(L)-1):
            if D[k,j]*D[k+1,j]<0 and v[k]<vmax:
                t=D[k,j]/(D[k,j]-D[k+1,j]); z,p=L[k] if t<.5 else L[k+1]
                print('   %s crossing: v %.4f E %.4f T %.4f ret %.2f minTD %.3f minF %.3f  aH %.3f aF %.3f'%(nm,v[k]+t*(v[k+1]-v[k]),D[k,7],z[21],D[k,3],D[k,4],D[k,6],asym(z,'H')[2],asym(z,'F')[2])); o.append((nm,k,t))
    g=np.where(D[:-1,4]*D[1:,4]<0)[0]; print('   grazing touchdown at v',np.round(v[g],3)); ok=(D[:,3]<0)&(D[:,4]>0); 
    if ok.any():
        i=np.where(np.diff(np.r_[0,ok.astype(int),0]))[0]; print('   retracting pieces:',[(int(a),int(b-1),round(v[a],3),round(v[b-1],3)) for a,b in zip(i[::2],i[1::2])])
    return D,o
def L_of(st,b,sub=None,kind='B'):
    R_=ld(st,b,sub); return [(unwrap(R_[:22,c],kind),np.r_[R_[22:29,c],0.]) for c in range(R_.shape[1])]
if __name__=='__main__':
    P=Pool(17); T1=pickle.load(open('tr1.pkl','rb')); B=pickle.load(open('bnd2.pkl','rb')); g={}
    for a,L,w in T1: g[a]=L
    for st,ll in(('65',.65),('70',.7)):
        scan(st+' BG2',L_of(st,'C2_BG2'),'B',P); scan(st+' second bound',B[st][0],'B',P)
        F=g[(ll,'F',1.6,.39 if st=='65' else .38,-1)][::-1]+g[(ll,'F',1.6,.39 if st=='65' else .38,1)][1:]; scan(st+' F low',F,'F',P)
        if st=='65': scan(st+' H low',g[(ll,'H',.528,.183,1)],'H',P)
        scan(st+' HG2',L_of(st,'C2_HG2',kind='H'),'H',P); scan(st+' FG2_L',L_of(st,'C2_FG2_L',kind='F'),'F',P); scan(st+' FG2_H',L_of(st,'C2_FG2_H',kind='F'),'F',P)
