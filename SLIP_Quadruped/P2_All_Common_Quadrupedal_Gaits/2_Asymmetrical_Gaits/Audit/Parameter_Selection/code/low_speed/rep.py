import scipy.io as s, numpy as np, os
from cont import *
G='/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped/P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/'
SETS={'65':'10_20_0p85_ll0p65','70':'10_20_0p85_ll0p7','old':'10_20_2'}
def ld(st,stem,sub=None):
    n=SETS[st]; d=G+('' if st=='old' else n+'/')+(sub or stem[:2])+'/'
    return s.loadmat(d+stem+'_'+n+'.mat')['results']
