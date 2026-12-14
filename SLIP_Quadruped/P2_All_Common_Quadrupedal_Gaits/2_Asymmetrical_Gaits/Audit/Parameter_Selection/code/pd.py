from pip import *
from scipy.optimize import brentq
def Epd(kl,J,lb=.5):
    a=lb/np.sqrt(J); w=np.sqrt(4*kl)
    f=lambda u:a*(np.pi-np.arctan(u))-np.pi/2+np.arctan(a*u)
    try: u=brentq(f,1e-6,1e3)
    except ValueError: return None
    v=u/w; return 1+v*v/2
for c in [(10,20,2),(10,20,1.5),(10,20,1.2),(10,10,2),(15,20,2),(10,20,1.05)]:
    E=Epd(c[0],c[2]); par=np.array([*c,1,0,.5,1],float); z,n=pipseed(par,E)
    O,_=odd(mono(z,par)); print(c,'PIP period-doubling analytic E %.4f'%E,'T',round(z[21],3),'numeric odd multipliers',np.round(np.linalg.eigvals(O),4))
