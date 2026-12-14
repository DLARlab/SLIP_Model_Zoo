import sys,os; sys.path.insert(0,os.environ.get('S80','/private/tmp/claude-501/-Users-nanyoujiayu-Documents-GitHub-SLIP-Model-Zoo-SLIP-Quadruped/142b30de-bf5e-4164-bdd1-20a9de036ab7/scratchpad/s80'))
from cont import *
import scipy.io as sio
O='/Users/nanyoujiayu/Documents/GitHub/SLIP_Quadruped/'
LS=O+'P2_Asymmetrical_Gaits_from_Animals/5_Low_Speed_Galloping/'
def load(f): return sio.loadmat(f)['results'].astype(float)
def phases(z):
    """mid-stance times of the legs BL FL BR FR as fractions of the stride, relative to BL; duty factors"""
    T=z[21];E=z[13:21]%T; m=np.array([(E[2*i]+((E[2*i+1]-E[2*i])%T)/2)/T for i in range(4)]); return (m-m[0])%1, np.array([duty(z,i) for i in range(4)])
def desc(z,p):
    r,st=S(z,p,hs(z[0])/2); ph,du=phases(z); d=lambda a,b:abs((a-b+.5)%1-.5)
    return dict(res=np.abs(r).max(),v=st[1],E=st[6],T=z[21],minF=st[0],ret=max(st[2:6]),minTD=min(st[7:11]),minLO=min(st[11:15]),hind=d(ph[0],ph[2]),fore=d(ph[1],ph[3]),ph=ph,du=du,fl=flights(z))
def line(k): return 'v %.3f E %.3f T %.3f minF %+.3f ret %+.2f minTD %+.3f minLO %+.3f | hind %.3f fore %.3f | phase %s duty %s fl %d res %.0e'%(k['v'],k['E'],k['T'],k['minF'],k['ret'],k['minTD'],k['minLO'],k['hind'],k['fore'],np.round(k['ph'],2),np.round(k['du'],2),k['fl'],k['res'])
