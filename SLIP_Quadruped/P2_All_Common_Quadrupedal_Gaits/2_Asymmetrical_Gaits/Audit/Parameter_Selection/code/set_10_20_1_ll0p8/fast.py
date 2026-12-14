from full import *
if __name__=='__main__':
    P=Pool(12); out=pickle.load(open('full.pkl','rb')); L=out['from BG2 F at 3.794']; best=None
    for z,q in L[-12:]:
        zz,qq=resec(proj(z,'B'),q,'B'); zz,e=solve(zz,qq,'B',it=40); print('  try %.1e'%e,info(zz,qq))
        if best is None or e<best[2]: best=(zz,qq,e)
    zb,q,e=best; print('FG3 end on a bound: res %.1e'%e,info(zb,q))
    A,w=both(zb,q,'B',2500); D,X=rep('bound at FG3 end',A,w,'B',P); T=tab2(A); print('  chi zero at',zc(T,T[:,10],1e9),'E extrema v',[round(T[k,0],3) for k in np.where(np.diff(np.sign(np.diff(T[:,1]))))[0]+1],'sep range %.3f..%.3f'%(T[:,7].min(),T[:,7].max()),'height',[round(x[0][1],3) for x in A[::max(1,len(A)//10)]])
    out['BGfast']=A; pickle.dump(out,open('full.pkl','wb'))
    from bip3 import go
    print(go((10,20,1.0,.8,0,.5,1)))
    B=out['BG2']; v=np.array([S(*x)[1][1] for x in B]); print('BG2 end',[round(float(x),3) for x in v[-30:]])
    for x in B[-60::6]: print('  v %.3f E %.3f T %.4f sep %.3f chi %.3f'%(S(*x)[1][1],S(*x)[1][6],x[0][21],sep(x[0]),chi1(sym(mono(*x)))))
