from det import *
if __name__=='__main__':
    P=Pool(17); R_=pickle.load(open('p1.pkl','rb')); D={(a[0],a[2],a[3]):(L,w) for a,i,L,w in R_}; B=pickle.load(open('bnd2.pkl','rb'))
    for st,n in(('65',61),('70',76)):
        L=D[st,1,.02][0][0][:n+3]; d,o=scan(st+' loop at +1',L,'B',P); print('  test functions min/max H %.3g %.3g F %.3g %.3g'%(d[:,0].min(),d[:,0].max(),d[:,1].min(),d[:,1].max()))
        M=np.array([anti(mono(z,p)) for z,p in L]); print('  lamH %.3f..%.3f lamF %.3f..%.3f'%(M[:,0].min(),M[:,0].max(),M[:,1].min(),M[:,1].max()))
        C=B[st][0]; v=np.array([S(*x)[1][1] for x in C]); i=[k for k in range(len(v)) if .2<v[k]<.35]; 
        for k in i[:12]: z,p=C[k]; ev=sym_mults(mono(z,p)); print('   second bound v %.4f T %.4f mults near +1'%(v[k],z[21]),np.round(sorted(ev,key=lambda x:abs(x-1))[:3],3))
