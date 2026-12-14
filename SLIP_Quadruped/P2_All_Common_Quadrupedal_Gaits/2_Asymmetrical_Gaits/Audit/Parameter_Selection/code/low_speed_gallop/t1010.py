import tree
from tree import *
import sys
if __name__=='__main__':
    with Pool(5) as P:
        tree.P=P
        for par in eval(sys.argv[1]): build(par,P)
