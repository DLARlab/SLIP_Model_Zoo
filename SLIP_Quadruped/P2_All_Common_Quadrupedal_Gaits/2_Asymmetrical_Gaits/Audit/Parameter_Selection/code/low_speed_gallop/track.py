"""follow the slow gallop (the arc between its two half-bound ends) along a parameter path"""
from lib import *
from multiprocessing import Pool
import pickle,sys
w_=lambda x:(x+.5)%1-.5
def off(z): ph,_=phases(z); return w_(ph[2]-ph[0]),w_(ph[3]-ph[1])
def arc(z,p,nmax=400,ds=.004,dsmax=.02,pull=-.05):
    """trace both ways until a pair closes; returns list ordered, end reasons"""
    def stop(zn,pp,L):
        st=S(zn,pp)[1]
        if st[0]<pull: return 'pull'
        if min(st[7:15])<-.02: return 'graze'
        if st[1]<.005: return 'v=0'
        a,b=off(L[-2][0]),off(zn)
        if a[0]*b[0]<0 and abs(a[0])<.1: return 'hind closed'
        if a[1]*b[1]<0 and abs(a[1])<.1: return 'fore closed'
    A_,w1=run2(z,p,'G',dirn=1,ds=ds,nmax=nmax,dsmax=dsmax,stop=stop)
    B_,w2=run2(z,p,'G',dirn=-1,ds=ds,nmax=nmax,dsmax=dsmax,stop=stop)
    return B_[::-1]+A_[1:],(w2,w1)
def tab(L):
    o=[]
    for z,p in L:
        st=S(z,p,hs(z[0])/2)[1]; h,f=off(z); o.append([st[1],st[6],z[21],st[0],max(st[2:6]),min(st[7:11]),min(st[11:15]),abs(h),abs(f),flights(z)])
    return np.array(o)
def summ(L,w):
    T=tab(L); q=T[:,3]>-1e-4; r=q&(T[:,4]<0)
    return 'n%d ends %s | v %.3f..%.3f (ends %.3f %.3f) E %.3f..%.3f | minF %+.4f..%+.4f | hind max %.3f fore max %.3f | ends (h,f) (%.3f,%.3f) (%.3f,%.3f) | push %.0f%% push+retract %.0f%% %s | fl %s'%(len(L),w,T[:,0].min(),T[:,0].max(),T[0,0],T[-1,0],T[:,1].min(),T[:,1].max(),T[:,3].min(),T[:,3].max(),T[:,7].max(),T[:,8].max(),T[0,7],T[0,8],T[-1,7],T[-1,8],100*q.mean(),100*r.mean(),'v %.3f..%.3f'%(T[r,0].min(),T[r,0].max()) if r.any() else '',sorted(set(T[:,9].astype(int))))
def path(a):
    name,f,j,pts=a; R_=load(LS+f+'.mat'); z,p=R_[:22,j],R_[22:,j]; out=[]
    L,w=arc(z,p); out.append((p,L,w)); log=open('track_%s.txt'%name,'w'); print(np.round(p[:4],4),summ(L,w),file=log,flush=True)
    cur=p.copy()
    for tgt,dstep in pts:
        tgt=np.r_[np.array(tgt,float),0,.5,1.]; n=max(1,int(np.ceil(np.abs(tgt-cur).max()/dstep))); t=0.; dt=1./n; st=cur.copy()
        while t<1-1e-9:
            tt=min(1,t+dt); q=st+(tgt-st)*tt; ok=None
            T=tab(L); sc=np.minimum(T[:,7],T[:,8]); 
            for k in np.argsort(-sc)[[0]+list(range(5,min(len(L),120),12))] if len(L)>5 else np.argsort(-sc):
                zz,pp=L[k]; qq=np.r_[q,pp[7]]; zs,e=solve(zz,qq,'G',it=15)
                if e<1e-8 and np.linalg.norm(zs-zz)<.5:
                    h,f_=off(zs)
                    if min(abs(h),abs(f_))>.004: ok=(zs,qq); break
            if ok is None:
                dt/=2
                if dt*np.abs(tgt-st).max()<2e-4: print('LOST after',np.round(st+(tgt-st)*t,4),file=log,flush=True); return name,out
                continue
            L2,w=arc(*ok)
            if len(L2)<3: dt/=2; continue
            L=L2; t=tt; out.append((q,L,w)); print(np.round(q[:4],4),summ(L,w),file=log,flush=True)
        cur=tgt
    print('DONE',file=log,flush=True); return name,out
if __name__=='__main__':
    f='10_20_2/BD2_10_20_2_G2_LS_2'
    J=[('Jdown',f,40,[((10,20,.85,1),.05)]),('Jup',f,40,[((10,20,6,1),.25)]),
       ('ll80_J1',f,40,[((10,20,2,.8),.01),((10,20,1,.8),.05)]),('ll65_J85',f,40,[((10,20,2,.65),.01),((10,20,.85,.65),.05)]),('ll70_J85',f,40,[((10,20,2,.7),.01),((10,20,.85,.7),.05)]),
       ('s80_J1',f,40,[((10,20,1,.8),.04)]),('s70_J85',f,40,[((10,20,.85,.7),.04)]),('s65_J85',f,40,[((10,20,.85,.65),.04)])]
    with Pool(8) as P:
        for n,o in P.imap_unordered(path,J): pickle.dump(o,open('track_%s.pkl'%n,'wb')); print(n,len(o),np.round(o[-1][0][:4],3),flush=True)
