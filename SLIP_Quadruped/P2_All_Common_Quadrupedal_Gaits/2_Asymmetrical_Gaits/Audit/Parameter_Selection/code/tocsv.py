import pickle,csv,sys
from tshow import code
D={}
for f in ('t6','t5','t7','t2','t4'):
    for r in pickle.load(open(f+'.pkl','rb')): D[r['c']]=r
rows=[]
for c in sorted(D):
    r=D[c]; k=code(r); C=r.get('C1'); g=lambda t,i:'' 
    def cr(t,i):
        if not isinstance(C,dict) or not isinstance(C[t],list): return ''
        b=max(C[t],key=lambda q:q[1]); return ' '.join(map(str,b[i]))
    h=r['HG'][0] if isinstance(r['HG'],list) else ('','','')
    fb=r['Fb'][0] if r.get('Fb') else ('',('','',''))
    l=r.get('low') or ('','','')
    rows.append([*c[:4],{'c':'yes','X':'no','?':'unresolved'}[k[0]],{'3':'FG3','2':'FG2','x':'other','?':'unresolved'}[k[1]],{'B':'C1 BG','0':'C0 or low speed','x':'other','?':'unresolved'}[k[2]],l[0],l[1],r.get('ret_v') or '',cr('BG',4),cr('BG',6),cr('BE',6),cr('BE',4),' '.join(map(str,r.get('H',[]))),' '.join(map(str,r.get('F',[]))),fb[1][0],fb[1][1],h[0],h[1],h[2],'yes' if k.endswith('*') else 'no'])
w=csv.writer(open(sys.argv[1],'w')); w.writerow('kl ks J ll C1_order_intact F_gait_leaving_BG2 HG1_ends_on BG2_low_end BG2_low_end_speed BG2_not_retracting_below_speed C1_BG_H_crossings C1_BG_F_crossings C1_BE_F_crossings C1_BE_H_crossings BG2_H_crossings BG2_F_crossings F_trace_end F_trace_end_speed HG1_trace_end HG1_trace_end_speed HG1_trace_end_sep all_criteria'.split()); w.writerows(rows)
print(len(rows),'sets;',sum(r[-1]=='yes' for r in rows),'meet all; at ll=1:',[r[:4] for r in rows if r[-1]=='yes' and r[3]==1]); print('unresolved in at least one criterion:',sum('unresolved' in r for r in rows))
for nm in ((10,20,2,1),(10,20,1.8,1),(10,20,1.2,1),(10,10,2,1),(10,20,.85,.65),(10,20,1.02,.8)):
    print(nm,[r[4:10] for r in rows if tuple(r[:4])==nm])
