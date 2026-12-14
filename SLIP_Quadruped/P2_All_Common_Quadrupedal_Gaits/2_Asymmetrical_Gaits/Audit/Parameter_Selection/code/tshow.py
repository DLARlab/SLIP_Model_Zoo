import pickle,sys
D={}
def code(r):
    b=r.get('Fb'); f='?'
    if b: w,v=b[0][1][:2]; f='3' if w.startswith('v>') else ('2' if v<1.3 else 'x')
    h=r['HG']; g='?'
    if isinstance(h,list): w,v,s=h[0][:3]; g='B' if (w=='joins B' and s>.04) else ('0' if v<2.5 else 'x')
    l=r.get('low'); e='?' if not l else ('v=0' if l[0]=='v=0' else '%.2f'%l[1])
    c=r['C1']; k='?'
    if isinstance(c,dict) and isinstance(c['BG'],list) and isinstance(c['BE'],list):
        a=max(c['BG'],key=lambda q:q[1]); b_=max(c['BE'],key=lambda q:q[1])
        ends=[q[0] for q in c['BG']]+[q[0] for q in c['BE']]
        ok=a[4] and a[6] and a[4][0]<a[6][0] and b_[4] and b_[6] and b_[6][0]<b_[4][0] and ends.count('A')==2 and a[5-0-5]=='v>9'
        k='c' if ok else 'X'
    return k+f+g+' '+e+('*' if (k,f,g,e)==('c','3','B','v=0') else '')
if __name__=='__main__':
    for f in sys.argv[1:]:
        for r in pickle.load(open(f,'rb')): D[r['c']]=r
    print('cell: c = C1 order intact (A; BG H<F; BE F<H), 3 = FG3 on BG2, B = HG1 joins C1 BG, low end of BG2; * = all')
    ls=sorted({c[3] for c in D})
    for g in sorted({(c[0],c[1]) for c in D}):
        cs=[c for c in D if c[:2]==g]; L=sorted({c[3] for c in cs}); print('kl %g ks %g   l:'%g,' '.join('%10g'%l for l in L))
        for J in sorted({c[2] for c in cs}): print('   J=%-5g'%J,'       ',' '.join((code(D[(g[0],g[1],J,l,0,.5,1)]) if (g[0],g[1],J,l,0,.5,1) in D else '-').rjust(10) for l in L))
