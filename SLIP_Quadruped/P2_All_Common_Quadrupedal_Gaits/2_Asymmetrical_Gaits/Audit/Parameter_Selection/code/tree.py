"""full tree at one parameter set: C1 bounds from A, BG2, their F/H daughters and the gallops on those"""
import sys
from tri import *
VM=24.
def info(z,q): st=S(z,q)[1]; return dict(v=round(float(st[1]),3),E=round(float(st[6]),3),T=round(float(z[21]),4),sep=round(float(sep(z)),3))
def rules(L):
    st=np.array([S(a,b)[1] for a,b in L[::2]]); v=st[:,1]; r=np.max(st[:,2:6],1); m=np.abs(v)>.05
    return dict(minF='%.1e'%st[:,0].min(), noret=(round(float(v[m&(r>=0)].min()),2),round(float(v[m&(r>=0)].max()),2)) if (m&(r>=0)).any() else None, vr=(round(float(v.min()),2),round(float(v.max()),2)))
def lam(z,q): return anti(mono(z,q))
def nullv(zb,pb,kind):
    Q=np.zeros((22,4)); a,b=((5,9),(0,4)) if kind=='H' else ((7,11),(2,6))
    for j,(m,n) in enumerate([(a[0],a[1]),(a[0]+1,a[1]+1),(13+b[0],13+b[1]),(14+b[0],14+b[1])]): Q[m,j]=1;Q[n,j]=-1
    vt=np.linalg.svd(Jac(zb,pb,hs(zb[0]))@Q)[2]; n_=Q@vt[-1]; return n_/np.linalg.norm(n_)
def crossings(L,c,parent):
    """orbits where multiplier c passes 1 along L (list of (z,p)), refined by secant inside the parent's subspace"""
    out=[]
    for k in range(len(L)-1):
        f0,f1=c[k]-1,c[k+1]-1
        if f0*f1<0 and abs(f0)<.6 and abs(f1)<.6:
            if abs(L[k+1][1][7]-L[k][1][7])>1e-12:
                z,q=L[k] if abs(f0)<abs(f1) else L[k+1]
            else:
                t=-f0/(f1-f0); z=L[k][0]+t*(L[k+1][0]-L[k][0]); q=L[k][1]; z,e=solve(z,q,parent)
                if e>1e-8: z=L[k][0]
            out.append((z,q))
    return out
def trace(z,q,kind,up=None,t0=None,nmax=1200,ds=.01,dsmax=.06,vmax=VM,vmin=.0):
    def stop(zn,pp,L):
        st=S(zn,pp)[1]
        if len(L)>12:
            if kind in('F','G') and meet(L,'F'): return 'fore pair closes'
            if kind in('H','G') and meet(L,'H'): return 'hind pair closes'
            if kind=='B' and sep(zn)<.003: return 'pronking'
        if st[1]<vmin: return 'v=0'
        if st[0]<-1e-4: return 'pull'
        if st[1]>vmax: return 'v>%g'%vmax
    return run2(z,q,kind,up=up,t0=t0,ds=ds,nmax=nmax,stop=stop,dsmax=dsmax)
def off(zb,pb,kind,par,n_,amp=.03):
    zp=zb+amp*n_; zz,e=solve(zp,pb,kind,tg=n_,z0=zp); return (zz,e)
def job(a):
    """trace a daughter of kind K leaving orbit zb of kind par through pair 'pair'"""
    name,zb,pb,par,pair=a; kind={'BF':'F','BH':'H','FH':'G','HF':'G'}[par+pair]
    n_=nullv(zb,pb,pair); zz,e=off(zb,pb,kind,par,n_)
    if e>1e-8: return name,info(zb,pb),'off-branch step failed',None,[]
    # ignore closure of the pair we just opened while still small: trace() skips the first 12 points
    L,w=trace(zz,pb,kind,t0=n_)
    if not L: return name,info(zb,pb),w,None,[]
    r=[w,info(*L[-1]),rules(L),len(L)]; D=[]
    if kind in('F','H'):
        c=np.array([lam(z,q)[0 if kind=='F' else 1] for z,q in L]); pr='H' if kind=='F' else 'F'
        for z,q in crossings(L,c,kind): D.append((name+'>'+pr,z,q,kind,pr))
    return name,info(zb,pb),r,kind,D
def build(par,P,vb=21.):
    p=np.array(par,float); Cs=pickle.load(open('c1seeds.pkl','rb')); jobs=[]; print('###',par,flush=True)
    B={}
    for t in('BG','BE'): 
        z=bound(t,p,Cs); B['C1 '+t]=z
    B['C2 BG2']=get('B2',p,'B')
    for n,z in B.items():
        if z is None: print(n,'no seed'); continue
        Ld,wd=trace(z,p,'B',up=(1,-1),vmax=vb); Lu,wu=trace(z,p,'B',up=(1,1),vmax=vb,nmax=900); L=Ld[::-1]+Lu[1:]
        M=np.array([lam(a,b) for a,b in L])
        print(n,'low end:',wd,info(*Ld[-1]),'| high end:',wu,info(*Lu[-1]),'| rules',rules(L))
        for pr,j in(('H',0),('F',1)):
            X=crossings(L,M[:,j],'B'); print('    lam_%s=1 at'%pr,[(info(a,b)['v'],info(a,b)['sep']) for a,b in X])
            for a,b in X:
                if .02<info(a,b)['sep'] : jobs.append((n+'@%.2f>'%info(a,b)['v']+pr,a,b,'B',pr))
    sys.stdout.flush(); lev2=[]
    for name,i,r,k,D in P.imap(job,jobs,chunksize=1):
        print(name,'->',k,r if isinstance(r,str) else ' '.join(map(str,r)),'| daughters at',[d[0][-1]+' v%.3f'%info(d[1],d[2])['v'] for d in D],flush=True); lev2+=D
    for name,i,r,k,D in P.imap(job,lev2,chunksize=1): print('   ',name,'from',i,'-> G',r if isinstance(r,str) else ' '.join(map(str,r)),flush=True)
if __name__=='__main__':
    with Pool(16) as P:
        for par in eval(sys.argv[1]): build(par,P)
