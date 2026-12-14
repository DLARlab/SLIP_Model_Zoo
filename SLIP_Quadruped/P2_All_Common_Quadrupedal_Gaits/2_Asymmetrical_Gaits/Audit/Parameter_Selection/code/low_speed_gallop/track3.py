from track import *
if __name__=='__main__':
    f='10_20_2/BD2_10_20_2_G2_LS_2'
    J=[('ks30J1',f,40,[((10,30,2,1),1.),((10,30,1,.8),.04),((10,20,1,.8),.5)]),('ks40J85',f,40,[((10,40,2,1),1.),((10,40,.85,.65),.04),((10,20,.85,.65),.5)])]
    with Pool(2) as P:
        for n,o in P.imap_unordered(path,J): pickle.dump(o,open('track_%s.pkl'%n,'wb')); print(n,len(o),np.round(o[-1][0][:4],3),flush=True)
