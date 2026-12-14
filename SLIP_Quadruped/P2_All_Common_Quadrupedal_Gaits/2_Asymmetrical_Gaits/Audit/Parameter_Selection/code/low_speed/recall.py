from rnd import *
out=pickle.load(open(''+(sys.argv[1] if len(sys.argv)>1 else 'rnd.pkl')+'','rb')); K=pickle.load(open('known.pkl','rb')); T1=pickle.load(open('tr1.pkl','rb')); g={a:L for a,L,w in T1}
for st,ll in(('65',.65),('70',.7)):
    Kn=dict(K[ll]); F=g[(ll,'F',1.6,.39 if st=='65' else .38,-1)]+g[(ll,'F',1.6,.39 if st=='65' else .38,1)]; Kn['F_low']=np.array([inv(*x) for x in F])
    if st=='65': Kn['H_low']=np.array([inv(*x) for x in g[(.65,'H',.528,.183,1)]])
    from collections import Counter; C=Counter(); new=[]
    for z,k in out[st]:
        t='both .5' if min(k[2],k[3])>.48 else 'bound/pronk' if max(k[2],k[3])<.01 else None
        if t is None:
            d={b:np.min(np.linalg.norm((Kn[b][:,:4]-k[:4]),axis=1)) for b in Kn}; b=min(d,key=d.get); t=b if d[b]<.04 else 'new'
            if t=='new': new.append((z,k))
        C[t]+=1
    print(st,dict(C)); U=uniq(new,.05); print(len(U))
    for z,k in U: print('   v %.3f E %.3f T %.3f aH %.3f aF %.3f minF %.3f ret %.2f sep %.3f fl %d'%(k[1],k[4],k[0],k[2],k[3],k[5],k[6],sep(z),flights(z)))
