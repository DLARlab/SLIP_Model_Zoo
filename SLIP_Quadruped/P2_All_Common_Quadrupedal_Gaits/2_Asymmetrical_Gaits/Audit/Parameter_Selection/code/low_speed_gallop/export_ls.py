"""store the results: slow gallop along the parameter paths, bounding in place along the paths, sample orbits for the repository's code"""
from track import *
import csv,os
from apx import apex
A_='/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped/P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/Audit/Parameter_Selection/'
rows=[]; keep={}
names={'Jdown':'J down, ll 1','s80_J1':'straight to J 1.0, ll 0.80','ll80_J1':'ll to 0.80, then J to 1.0','s65_J85':'straight to J 0.85, ll 0.65','s70_J85':'straight to J 0.85, ll 0.70','ll65_J85':'ll to 0.65, then J to 0.85','ll70_J85':'ll to 0.70, then J to 0.85','Jup':'J up, ll 1','ks10':'ks down to 10','kl15':'kl up to 15','ks18J104':'ll to 0.80, then J 1.04 with ks 18','kl55':'kl 5.5, ks 12, then J down'}
for k,nm in names.items():
    if not os.path.exists('track_%s.pkl'%k): continue
    for p,L,w in pickle.load(open('track_%s.pkl'%k,'rb')):
        if len(L)<3: continue
        T=tab(L); q=T[:,3]>=-1e-6; r=q&(T[:,4]<0); g=lambda m,f:round(float(f(T[m,0])),3) if m.any() else ''
        rows.append([nm,*np.round(p[:4],4),len(L),w[0],w[1],g(T[:,0]>-9,np.min),g(T[:,0]>-9,np.max),'%.2e'%T[:,3].min(),'%.2e'%T[:,3].max(),round(T[:,7].max(),3),round(T[:,8].max(),3),g(q,np.min),g(q,np.max),g(r,np.min),g(r,np.max)]); keep[(k,tuple(np.round(p[:4],4)))]=L
o=[]
for i,r in enumerate(rows):
    d=1 if not o or o[-1][0]!=r[0] else max(abs(r[1]-o[-1][1])/.25,abs(r[2]-o[-1][2])/.25,abs(r[3]-o[-1][3])/.0195,abs(r[4]-o[-1][4])/.0095)
    if d>=1 or i==len(rows)-1 or rows[i+1][0]!=r[0]: o.append(r)
rows=o
w=csv.writer(open(A_+'low_speed_gallop_paths.csv','w')); w.writerow('path kl ks J ll columns end_1 end_2 speed_min speed_max leg_force_min leg_force_max hind_split_max fore_split_max pushing_speed_min pushing_speed_max pushing_and_retracting_speed_min pushing_and_retracting_speed_max'.split()); w.writerows(rows); print(len(rows),'rows')
out={}
for (k,q),nm in [(('Jdown',(10,20,2,1)),'J2_ll1'),(('s80_J1',(10,20,1.8,.96)),'J1p8_ll0p96'),(('s80_J1',(10,20,1.6,.92)),'J1p6_ll0p92'),(('s80_J1',(10,20,1.4,.88)),'J1p4_ll0p88'),(('s80_J1',(10,20,1,.8)),'J1_ll0p8')]:
    L=keep[(k,tuple(map(float,q)))]; X=[apex(z,p,'G') for z,p in L]; X=[x for x in X if x]; out['gallop_'+nm]=np.array([np.r_[x[0],x[1][:7]] for x in X]).T; print(nm,len(L),len(X))
sio.savemat(A_+'low_speed_gallop_orbits.mat',out)
