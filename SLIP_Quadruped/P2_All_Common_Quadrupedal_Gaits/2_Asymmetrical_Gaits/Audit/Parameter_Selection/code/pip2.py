from pip import *
def go2(c):
    par=np.array([*c,1,0,.5,1],float); out=[]
    for h in np.r_[np.linspace(1.0005,1.1,100),np.linspace(1.102,2.2,100),np.linspace(2.22,12,120)]:
        z,n=pipseed(par,h)
        if z is None: continue
        O,err=odd(mono(z,par)); ev,V=np.linalg.eig(O); i=np.argmin(abs(ev-1)); v=np.real(V[:,i]); v/=np.abs(v).max()
        out.append([z[1],S(z,par)[1][6],z[21],np.linalg.det(np.eye(5)-O),abs(ev[i]-1),*v])
    return c,np.array(out)
if __name__=='__main__':
    cases=[(10,20,J) for J in (.3,.5,.7,.8,.9,.95,1.,1.1,1.5,2)]+[(10,10,J) for J in (.5,.8,.95,1.1,2)]+[(15,20,J) for J in(.5,.8,.95,2)]
    with Pool(16) as P: out=P.map(go2,cases,chunksize=1)
    for c,T in out:
        d=T[:,3]; i=np.where(d[:-1]*d[1:]<0)[0]
        print(c,'min|det| %.2g max %.2g'%(np.abs(d).min(),np.abs(d).max()))
        for k in i[:10]: print('    E %.4f T %.3f  |lam-1| %.1e  vec dx %.2f phi %.2f dphi %.2f a %.2f da %.2f'%(T[k,1],T[k,2],T[k,4],*T[k,5:]))
