"""C2 part of the tree at many parameter sets (one process each)"""
import sys
from tree import *
def one(par):
    p=np.array(par,float); o=['### %g_%g_%g l=%g'%tuple(par[:4])]
    try:
        z=get('B2',p,'B'); Ld,wd=trace(z,p,'B',up=(1,-1),vmax=21); Lu,wu=trace(z,p,'B',up=(1,1),vmax=21,nmax=500); L=Ld[::-1]+Lu[1:]
        M=np.array([lam(a,b) for a,b in L]); r=rules(L); XH=crossings(L,M[:,0],'B'); XF=crossings(L,M[:,1],'B')
        st=np.array([S(a,b)[1] for a,b in Ld]); bad=st[(st[:,1]>.05)&(st[:,2:6].max(1)>=0),1]
        o.append('BG2 low end %s v%.3f sep%.3f E%.4f, not retracting for 0.05<v<%s; H %s F %s'%(wd,info(*Ld[-1])['v'],info(*Ld[-1])['sep'],info(*Ld[-1])['E'],round(bad.max(),3) if len(bad) else '-',[info(a,b)['v'] for a,b in XH],[info(a,b)['v'] for a,b in XF]))
        for pr,X in(('H',XH),('F',XF)):
            for a,b in X:
                if info(a,b)['v']>10: continue
                nm,i,rr,k,D=job(('BG2@%.2f>%s'%(info(a,b)['v'],pr),a,b,'B',pr)); o.append('  %s: %s | daughters %s'%(nm,rr if isinstance(rr,str) else ' '.join(map(str,rr)),[info(d[1],d[2])['v'] for d in D]))
                for d in D:
                    nm2,i2,r2,k2,_=job(d); o.append('     %s from v%.3f: %s'%(nm2,i2['v'],r2 if isinstance(r2,str) else ' '.join(map(str,r2))))
                    # follow the gait the gallop closes on
                    n_=nullv(d[1],d[2],d[4]); zz,e=off(d[1],d[2],'G',d[3],n_)
                    if e>1e-8: continue
                    G,w=trace(zz,d[2],'G',t0=n_)
                    if 'closes' in w:
                        K='F' if 'hind' in w else 'H'; zc_,q=G[-1]; zp=proj(zc_,K); zp,e=solve(zp,q,K)
                        if e<1e-8:
                            for s in(-1,1):
                                Q,wq=trace(zp,q,K,up=(1,s),nmax=900); o.append('         GG2 lands on an %s gait at v%.3f; that gait, %s: %s %s %s'%(K,info(zp,q)['v'],'down' if s<0 else 'up',wq,info(*Q[-1]),rules(Q)))
    except Exception as e: o.append('ERR '+repr(e))
    return '\n'.join(o)
if __name__=='__main__':
    with Pool(17) as P:
        for s in P.imap(one,eval(sys.argv[1]),chunksize=1): print(s,flush=True)
