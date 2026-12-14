from track import *
import csv,os
from apx import apex
A_='/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped/P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/Audit/Parameter_Selection/'
nm={'s80':'(10,20,1.0,0.80) straight to (10,20,2,1)','J80':'(10,20,1.0,0.80), J to 2, then ll to 1','s65':'(10,20,0.85,0.65) straight to (10,20,2,1)','J70':'(10,20,0.85,0.70), J to 2, then ll to 1','x1010':'(10,10,2,1), ks to 20','kl':'(15,20,2,1), kl to 10'}
rows=[]; D={}
for k in nm:
    if k not in open('bipfam.out').read().split(): print('not finished',k); continue
    seen=set()
    for p,L,T,R_ in pickle.load(open('bipfam_%s.pkl'%k,'rb')):
        key=tuple(np.round(p[:4],4))
        if key in seen: continue
        seen.add(key); b=T[:,3]>=-1e-5; g=[]; oth=[]
        for j,x in R_:
            if x is None or x[3] is None: continue
            d=x[3]; q=[float(S(d['z'][0],d['z'][1])[1][1])]
            if d['v1']>3.9 and any(1<h<4 for h in d['H']): g.append((x[0],x[1],T[j,12],d['minF'],[h for h in d['H'] if h>1],[f for f in d['F'] if f>1]))
            else: oth.append((x[0],d['vmax'],d['minF']))
        s=lambda q:round(float(q),4)
        r=[nm[k],*map(float,key),s(T[b,1].min()),s(T[b,1].max()),s(T[b,12].min()),s(T[b,12].max())]
        r+=[s(g[0][0]),s(g[0][1]),round(float(g[0][2]),3),'%.1e'%g[0][3],*g[0][4][:1],*(g[0][5][:1] or [''])] if g else ['']*6
        r+=[round(max([o[1] for o in oth],default=0),3)]; rows.append(r); D[(k,key)]=L
w=csv.writer(open(A_+'bounding_in_place_paths.csv','w')); w.writerow('path kl ks J ll pushing_energy_min pushing_energy_max duty_min duty_max BG2_junction_energy BG2_junction_period BG2_junction_duty BG2_leg_force_min BG2_hind_crossing_speed BG2_fore_crossing_speed other_bounds_max_speed'.split()); w.writerows(rows); print(len(rows))
for r in rows: print(r[0][:22],r[1:])
out={}
for nm_,(k,q) in dict(BIP_10_20_2_ll1=('s80',(10.,20.,2.,1.)),BIP_10_10_2_ll1=('x1010',(10.,10.,2.,1.))).items():
    L=D[(k,q)]; X=[]
    for z,p in L:
        x=apex(z,p,'B')
        if x is None: continue
        zz,e=solve(unwrap(x[0],'B'),x[1],'B',v0=True,it=20)
        if e<1e-8: zz=zz.copy(); zz[13:21]%=zz[21]; X.append(np.r_[zz,x[1][:7]])
    out[nm_]=np.array(X).T; print(nm_,len(L),len(X))
sio.savemat(A_+'bounding_in_place_orbits.mat',out)
