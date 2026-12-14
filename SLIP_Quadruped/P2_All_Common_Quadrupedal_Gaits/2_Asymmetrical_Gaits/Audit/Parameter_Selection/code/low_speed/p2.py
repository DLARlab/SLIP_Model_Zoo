from det import *
R_=pickle.load(open('p1.pkl','rb')); B=pickle.load(open('bnd2.pkl','rb')); D={(a[0],a[2],a[3]):(L,w) for a,i,L,w in R_}
def desc2(z,p): q=S(z,p)[1]; return np.array([q[1],z[21],q[6],duty(z,0),duty(z,1),sep(z),max(q[2:6])])
def tb(L): return np.array([desc2(*x) for x in L])
for st in('65','70'):
    BG=tb(L_of(st,'C2_BG2')[:90]); sb=tb(B[st][0]); k=(st,1,.02); X=tb(D[k][0][0]); 
    # one lap of the loop: first return
    d=np.linalg.norm(X[:,[0,1,3,4]]-X[0,[0,1,3,4]],axis=1); lap=next((i for i in range(60,len(X)) if d[i]<.004 and d[i]<=d[i-1] and d[i]<=d[min(i+1,len(X)-1)]),None); Y=X[:lap]; print('##',st,'lap',lap,'v %.4f..%.4f'%(Y[:,0].min(),Y[:,0].max()),'duty hind %.3f..%.3f fore %.3f..%.3f'%(Y[:,3].min(),Y[:,3].max(),Y[:,4].min(),Y[:,4].max()),'max dalpha %.3f'%Y[:,6].max())
    # distance to BG2 (interpolated polyline)
    def dist(x,C): 
        a=C[:-1];b=C[1:]; u=np.clip(((x-a)*(b-a)).sum(1)/np.maximum(((b-a)**2).sum(1),1e-30),0,1); return np.min(np.linalg.norm(x-a-u[:,None]*(b-a),axis=1))
    c=[0,1,3,4]; e=np.array([dist(y[c],BG[:,c]) for y in Y]); m=[i for i in range(1,len(Y)-1) if e[i]<e[i-1] and e[i]<=e[i+1] and e[i]<.003]; print('  meets BG2 at',[(round(Y[i,0],4),'%.1e'%e[i]) for i in m],'hind-fore duty diff there',[round(Y[i,3]-Y[i,4],5) for i in m], 'largest distance %.4f'%e.max())
X=D['70',1,.01][0][1]; T=tb(X); print('70 r=.01 other way'); 
for k in range(0,900,25): print('  ',k,np.round(T[k],4))
sb=tb(B['70'][0]); 
for x in T[[600,765,1000]]: i=np.argmin(np.linalg.norm(sb[:,[0,1,3,4]]-x[[0,1,3,4]],axis=1)); print(x.round(4),sb[i].round(4))
