import pickle; from full import *; from scipy.io import savemat
src=open('exp80.py').read(); exec(src[src.index('def toapex'):src.index('def pipo')])
if __name__=='__main__':
    out=pickle.load(open('full.pkl','rb')); o={}
    n={'HG2_L':'from BG2 H at 2.916','HG2_H':'from C1 BG H at 7.242','GG2':[k for k in out if k.startswith('from C1 BG H at 7.242 >')][0],'FG2':'FG2','FG3':'from BG2 F at 3.794','GN2':'FG2 > H at 5.944'}
    for a,b in n.items():
        L=out[b]; k={'H':'H','F':'F','G':'G'}[a[0]]; 
        if a=='FG2':
            V=np.array([S(*x)[1] for x in L]); r=V[:,2:6].max(1)<0; i=np.where(r)[0]; lo=i[0]; hi=i[-1]
            while lo>0 and V[lo,1]<4.5: lo-=1
            while hi<len(L)-1 and V[hi,1]<4.5: hi+=1
            print('FG2 stretch',lo,hi,V[lo,1],V[hi,1]); L=L[lo:hi+1]
        L=L[::max(1,len(L)//240)]; print(a); o[a]=pack(L,k)
    savemat('br80.mat',o)
    z,q=out['BG2'][0]; z,e=solve(z,q,'B',v0=True); print('BG2 at rest: E %.5f T %.5f'%(S(z,q)[1][6],z[21]),e)
