"""evidence table: multipliers and test functions along BG2 below speed 4.3, both leg lengths"""
import csv; from det import *
def row(a):
    st,c,z,p=a; M=mono(z,p); l=anti(M); d=dets((z,p)); ev=sym_mults(M); ev=sorted(ev,key=lambda x:abs(x-1))[:3]
    return [{'65':.65,'70':.70}[st],c+1,round(d[2],5),round(z[0],5),round(d[7],6),round(z[21],5),round(l[0],4),round(l[1],4),'%.4g'%d[0],'%.4g'%d[1],' '.join('%.3f%s'%(x.real,'' if abs(x.imag)<1e-6 else '%+.3fi'%x.imag) for x in ev),int(d[3]<0)]
if __name__=='__main__':
    P=Pool(6); J=[]
    for st in('65','70'):
        for c,(z,p) in enumerate(L_of(st,'C2_BG2')):
            if S(z,p)[1][1]<4.3: J.append((st,c,z,p))
    R_=P.map(row,J,chunksize=8)
    w=csv.writer(open('bg2_multipliers_low_speed.csv','w',newline=''),lineterminator='\n'); w.writerow('ll,column,mean_speed,dx,energy,period,lambda_H,lambda_F,test_H,test_F,left_right_symmetric_multipliers_nearest_1,retracts'.split(',')); w.writerows(R_); print(len(R_))
    for r in R_[::25]: print(r)
