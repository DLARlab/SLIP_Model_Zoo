import csv,pickle,numpy as np,matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
A_='/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped/P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/Audit/Parameter_Selection/'
R=list(csv.DictReader(open(A_+'low_speed_gallop_paths.csv'))); B=pickle.load(open('bg2low.pkl','rb'))
f=lambda s:float(s) if s!='' else np.nan
plt.rcParams.update({'font.family':'Helvetica Neue','font.size':11,'axes.edgecolor':'#c2c2c2','text.color':'#191919','axes.labelcolor':'#666666','xtick.color':'#666666','ytick.color':'#666666'})
fig,ax=plt.subplots(1,2,figsize=(11.5,4.9),sharey=True)
def panel(a,path,key,x2,lab,ttl):
    r=sorted([q for q in R if q['path']==path],key=lambda q:float(q[key])); x=np.array([float(q[key]) for q in r]); i=np.unique(np.round(x,3),return_index=True)[1]; r=[r[k] for k in i]; x=x[i]
    g=lambda n:np.array([f(q[n]) for q in r])
    a.fill_between(x,g('pushing_speed_min'),g('pushing_speed_max'),color='#9dc8f7',lw=0,label='Slow gallop, every leg pushes'); a.fill_between(x,g('pushing_and_retracting_speed_min'),g('pushing_and_retracting_speed_max'),color='#257de0',lw=0,label='Slow gallop, every leg pushes and retracts')
    b=sorted([(x2(p),v) for p,v in B if v and (p[1]==20)==(key=='J') or (v and key=='ks' and p[1]==20 and p[2]==2 and p[3]==1)]); b=[(p,v) for p,v in b]; bx=np.array([q[0] for q in b]); by=np.array([q[1][1] for q in b])
    a.plot(bx,by,color='#f47230',lw=2,label='Lowest speed of BG2 with every leg pushing'); z=by==0; a.plot(bx[z],by[z],'o',ms=6,color='#f47230',mec='white',mew=1.2,clip_on=False,zorder=5,label='BG2 branches from bounding in place')
    a.set_xlabel(lab); a.set_title(ttl,loc='left',fontsize=12,color='#191919'); a.grid(axis='y',color='#e7e7e7',lw=.8); a.set_axisbelow(True); [a.spines[s].set_visible(False) for s in('top','right','left')]; a.tick_params(length=0)
panel(ax[0],'straight to J 1.0, ll 0.80','J',lambda p:p[2],'Pitch inertia J (leg length goes from 0.80 to 1.00 with it)','From the third set to (10, 20, 2, 1)')
panel(ax[1],'ks down to 10','ks',lambda p:p[1],'Swing stiffness ks (J 2, leg length 1)','From (10, 10, 2, 1) to (10, 20, 2, 1)')
ax[0].set_ylabel('Mean speed'); ax[0].set_ylim(0,.5); ax[0].set_xlim(.98,2.02); ax[1].set_xlim(9.8,20.2); ax[1].set_xticks(range(10,21,2))
h,l=ax[0].get_legend_handles_labels(); fig.legend(h,l,loc='lower center',ncol=2,frameon=False,fontsize=10.5,labelcolor='#191919'); fig.tight_layout(rect=(0,.13,1,1)); fig.savefig(A_+'low_speed_gallop_and_BG2.png',dpi=160)
