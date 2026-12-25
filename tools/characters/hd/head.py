"""Head for any fighter: front + profile photos -> fitted anatomical head, UVs and four face pictures.  head.py <index 0-9>
Writes /tmp/h/head<i>.npz (mesh in face pixels, chin at 0) and assets/characters/CHAR_xx/face_*.webp"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); I=int(sys.argv[1])
_src=open(os.path.dirname(os.path.abspath(__file__))+'/step1_landmarks.py').read().split("s=ort")[0]; exec(_src)
from scipy.interpolate import RBFInterpolator as RB
from scipy import ndimage as nd
REP=os.path.abspath(os.path.dirname(os.path.abspath(__file__))+'/../../..')+'/'; ID='CHAR_%02d'%(I+1); OUT=REP+f'assets/characters/{ID}/'; WK='/tmp/claude-0/s/195377494562/scratchpad/w/'
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
# ear box in the profile, sex, age 0-1, weight 0-1, beard drop, skull back outline under the bun, bun beads (x,y,rx,ry,rz)
H={0:dict(ear=(227,180,288,275),old=.25,wt=.45,beard=2,gl=1),
1:dict(ear=(217,152,270,242),fem=1,old=.6,wt=.5,beard=0,back=[(140,352),(180,345),(230,322),(290,296)],bun=[(368,208,42,63,52)]),
2:dict(ear=(243,163,302,270),old=.75,wt=.45,beard=20,gl=1),
4:dict(ear=(250,185,320,302),old=.6,wt=.7,beard=14,gl=1),
5:dict(ear=(257,173,322,272),old=.35,wt=.45,beard=0),
6:dict(ear=(273,200,342,312),old=.8,wt=.6,beard=0,gl=1),
7:dict(ear=(242,202,311,324),fem=1,old=.3,wt=.5,beard=0,back=[(285,410),(320,388),(370,345),(480,330)],bun=[(402,302,20,22,22),(418,335,30,40,32),(436,385,40,50,38),(450,440,40,50,36),(462,495,30,45,26)]),
8:dict(ear=(273,216,345,340),fem=1,old=.7,wt=.55,beard=0,gl=1,back=[(255,452),(300,428),(350,385),(400,345),(480,335)],bun=[(452,362,58,90,72)]),
9:dict(ear=(256,212,325,325),old=.5,wt=.45,beard=0)}[I]
fr=cv2.imread(WK+f'front{I}.png'); fm=cv2.imread(WK+f'front{I}_m.png',0); pr=cv2.imread(WK+f'prof{I}.png'); pm=cv2.imread(WK+f'prof{I}_m.png',0); l,_=lms(fr)
k=212./np.linalg.norm(l[10,:2]-l[152,:2]); y1=min(fr.shape[0],int(l[152,1]+110/k)); fr=cv2.resize(fr[:y1],None,fx=k,fy=k,interpolation=cv2.INTER_AREA if k<1 else 3); fm=cv2.resize(fm[:y1],(fr.shape[1],fr.shape[0])); l=l*k
FULL=cv2.imread(WK+f'front{I}.png')[:y1]; KF=k # full-resolution colours
EAR=H['ear']; fm=np.where(nd.binary_fill_holes(fm>120),255,0).astype('u1'); pmb=nd.binary_fill_holes(pm>110)
lab,n=nd.label(pmb); pmb=lab==1+np.argmax(nd.sum(pmb,lab,range(1,n+1))); pm=np.where(pmb,255,0).astype('u1')
if 'back' in H:
    a=np.array(H['back']); 
    for y in range(a[0,0],pm.shape[0]): pm[y,int(np.interp(y,a[:,0],a[:,1])):]=0
v,f,g=load(); v0=v.copy(); M_='macrodetails/'; sx='female' if H.get('fem') else 'male'; o_,w_=H['old'],H['wt']
v=morph(v,[(M_+f'caucasian-{sx}-young',.45*(1-o_)),(M_+f'caucasian-{sx}-old',.45*o_),(M_+f'asian-{sx}-young',.35*(1-o_)),(M_+f'asian-{sx}-old',.35*o_),(M_+f'african-{sx}-young',.2*(1-o_)),(M_+f'african-{sx}-old',.2*o_)]+[(M_+f'universal-{sx}-{ag}-averagemuscle-{wn}weight',aw*ww) for ag,aw in(('young',1-o_),('old',o_)) for wn,ww in(('average',1-max(0,w_-.4)),('max',max(0,w_-.4)))])
np.save(f'/tmp/h/base{I}.npy',v); W0=weights(rig()[1],len(v))
top_=v[np.unique(f[g=='body'])][:,1].max(); sy=v[:,1]; 
hf=f[np.isin(g,['body','helper-l-eye','helper-r-eye'])]; nk=v[W0[:,3]>.5][:,1].min(); hf=hf[(v[hf][:,:,1].min(1)>nk-1.2)&(np.abs(v[hf][:,:,0]).max(1)<1.6)]
ids=np.unique(hf); t=tris(hf); col=np.tile(np.array([140,165,205.]),(len(v),1))
for e in 'lr':
    q=np.unique(f[g==f'helper-{e}-eye']); c=v[q].mean(0); col[q]=235; d=np.hypot(*(v[q]-c)[:,:2].T); col[q[(d<.055*np.ptp(v[q],0)[0]*5)&(v[q][:,2]>c[2])]]=30
yc_=v[np.unique(f[g=='helper-l-eye'])][:,1].mean(); im,T,B=view(v,t,0,900,1100,430,0,yc_-.05,col); lm,_=lms(im); assert lm is not None,'no landmarks on base mesh'
S=np.full((478,3),np.nan); N0=normals(v,t); NL=np.zeros((478,3))
for i,p in enumerate(lm[:478]):
    x,y=int(round(p[0])),int(round(p[1]))
    if 0<=x<900 and 0<=y<1100 and T[y,x]>=0: S[i]=(v[t[T[y,x]]]*B[y,x][:,None]).sum(0); NL[i]=(N0[t[T[y,x]]]*B[y,x][:,None]).sum(0)
ear=[];CORE=[]
for sd_ in 'lr':
    i,d=target(f'ears/{sd_}-ear-rot-forward' if os.path.exists(D+'/targets/ears/l-ear-rot-forward.target') else f'ears/{sd_}-ear-scale-incr'); d=np.linalg.norm(d,axis=1); CORE.append(i[d>.42*d.max()]); ear.append(i[d>.12*d.max()])
ear=np.intersect1d(np.concatenate(ear),ids)
ft=np.where((fm>128).any(1))[0][0]; pt=np.where((pm>128).any(1))[0][0]; edge=np.array([(np.where(r>128)[0][:1].tolist() or [999])[0] for r in pm]); back=np.array([(np.where(r>128)[0][-1:].tolist() or [0])[0] for r in pm])
# profile/front scale: ears, nose tip and chin must land on the same rows
cx=(l[33,0]+l[263,0])/2*.5+l[168,0]*.5
best=None
for ps in np.linspace(.55,1.5,191):
    ny=pt+(l[4,1]-ft)*ps
    if ny+40>478: break
    a=int(pt+(l[168,1]-ft)*ps+.15*(l[2,1]-l[168,1])*ps); b=int(pt+(l[0,1]-ft)*ps); tip=a+np.argmin(nd.gaussian_filter1d(edge[a:b].astype(float),1.5)); e=abs(tip-ny)/ps/212+.25*abs((EAR[1]-pt)/ps+ft-l[159,1]+4)/212
    if best is None or e<best[0]: best=(e,ps,tip)
_,ps,py=best; f2p=lambda y:pt+(y-ft)*ps; print(ID,'k %.2f scale %.2f nose %d'%(KF,ps,py))
if H.get('gl'): # spectacles stick out of the outline: bridge from brow to nose
    a,b=int(f2p(l[9,1])),int(f2p(l[195,1])); r=np.arange(a,b); nl=f2p(l[168,1]); mz=-l[:,2]*ps; base=np.interp(r,[a,b],[edge[a],edge[b]]); dip=np.interp(r,f2p(np.array([l[9,1],l[168,1],l[6,1],l[195,1]])),[mz[9],mz[168],mz[6],mz[195]]); lin=np.interp(r,[a,b],[mz[9],mz[195]]); edge[a:b]=base-(dip-lin)
edge=nd.gaussian_filter1d(edge.astype(float),1.2); zr=(EAR[0]+EAR[2])/2; zp=lambda y:(zr-np.interp(f2p(y),np.arange(len(edge)),edge))/ps
MID=[10,151,9,8,168,6,197,195,5,4,1,2,164,0,17,18,200,199,175,152]; A=np.stack([l[:,0]-cx,-l[:,1]],1); zm=-l[:,2]; kk=np.polyfit(zm[MID],zp(l[MID,1]),1); kk[0]=np.clip(kk[0],.75,1.35); o=np.argsort(l[MID,1]); my=l[MID,1][o]; mz=zm[MID][o]; Z=zp(l[:,1])+kk[0]*(zm-np.interp(l[:,1],my,mz))
for i_,k_ in((152,1),(148,.95),(377,.95),(176,.8),(400,.8),(149,.55),(378,.55),(175,.55),(171,.5),(396,.5)): A[i_,1]-=H['beard']*k_
D3=np.column_stack([A,Z]); D3[468:]=np.nan
ok=np.isfinite(S).all(1)&np.isfinite(D3).all(1); ok&=~np.isin(np.arange(478),[14,312,311,82,81,78,308,317,87,402,178,95,88,324,318,80,310,191,415]); ok&=NL[:,2]>.5
e=v[ear]; Es=[];Ed=[]; ey=lambda y:-((y-pt)/ps+ft); ez=lambda x:(zr-x)/ps; er=int(-ey((EAR[1]+EAR[3])/2)); rows_=[np.where(fm[y]>128)[0][[0,-1]] for y in range(er-14,er+15)]; fmx=[min(r[0] for r in rows_),max(r[1] for r in rows_)]
jw=(l[454,0]-l[234,0])/2
for s_ in(1,-1):
    q=ear[v[ear][:,0]*s_>0]; p=v[q]; cr=np.concatenate(CORE); cr=cr[v[cr][:,0]*s_>0]; lo,hi=v[cr].min(0),v[cr].max(0); lo[0],hi[0]=p[:,0].min(),p[:,0].max(); out=np.clip(abs((fmx[1] if s_>0 else fmx[0])-cx),jw*1.04,jw*1.22); inn=out-26
    for i in range(0,len(q),max(1,len(q)//24)):
        a=(p[i]-lo)/(hi-lo); ax=a[0] if s_>0 else 1-a[0]; Es.append(p[i]); Ed.append([s_*(inn+ax*26),ey(EAR[3])+a[1]*(ey(EAR[1])-ey(EAR[3])),ez(EAR[2])+a[2]*(ez(EAR[0])-ez(EAR[2]))])
src=[S[ok],np.array(Es)]; dst=[D3[ok],np.array(Ed)]; sm=[np.full(ok.sum(),.6),np.full(len(Es),.05)]
def fit():
    a,b,s_=np.vstack(src),np.vstack(dst),np.concatenate(sm); _,u=np.unique(np.round(a,3),axis=0,return_index=True); return RB(a[u],b[u],kernel='linear',degree=1,smoothing=s_[u])
noear=np.setdiff1d(ids[W0[ids,4]>.5],ear); yb=l[8,1]; ear_t,ear_b=-ey(EAR[1])-6,-ey(EAR[3])+6
mk=nd.gaussian_filter((fm>128).astype(float),1.5)>.5; ext=np.array([np.where(r)[0][[0,-1]] if r.any() else [0,0] for r in mk],float); chin=l[152,1]
jL,jR=l[132,0],l[361,0] # below the ears the outline is the jaw, not hair or collar
for s_ in(0,1):
    r=np.arange(len(ext)); b_=(r>ear_t)&(r<ear_b); ext[b_,s_]=np.interp(r[b_],[ear_t,ear_b],[ext[int(ear_t)-1,s_],[l[58,0],l[288,0]][s_]]); b_=r>=ear_b; bw=1+.0045*H['beard']; sg=(-1,1)[s_]; wd=[abs([l[58,0],l[288,0]][s_]-cx)*1.03*bw,abs([l[172,0],l[397,0]][s_]-cx)*1.05*bw,abs([l[150,0],l[379,0]][s_]-cx)*1.08*bw,.42*jw*bw,.16*jw]; ext[b_,s_]=cx+sg*np.interp(r[b_],[ear_b,l[172,1],l[150,1]+H['beard']*.4,chin+H['beard']-9,chin+H['beard']],wd)
bot=chin+H['beard']; nkw=.80*jw # neck half width
def ray(x0,y0,dx,dy,inside):
    r=5.
    while inside(x0+dx*r,y0+dy*r) and r<400: r+=.5
    return r
infr=lambda x,y:0<=int(y)<bot and ext[int(y),0]<x<ext[int(y),1]; pmk=nd.gaussian_filter((pm>128).astype(float),1.5)>.5; inpr=lambda x,y:0<=int(y)<pm.shape[0] and 0<=int(x)<pm.shape[1] and pmk[int(y),int(x)]
nape=int(np.clip(f2p(l[17,1]),0,479)); bz0=(zr-back[nape])/ps
for it in range(4):
    hv=v.copy(); F=fit(); hv[ids]=F(v[ids]); p=hv[noear]; Cs=[];Cd=[]; c=np.array([0,-yb]); th=np.arctan2(p[:,1]-c[1],p[:,0]-c[0]); R_=np.hypot(p[:,0]-c[0],p[:,1]-c[1])
    for a in np.radians(np.arange(-55,236,7)):
        q=np.where(np.abs((th-a+np.pi)%(2*np.pi)-np.pi)<.07)[0]
        if not len(q): continue
        i=q[np.argmax(R_[q])]; r=ray(cx,yb,np.cos(th[i]),-np.sin(th[i]),infr); d=p[i].copy(); d[:2]=c+r*np.array([np.cos(th[i]),np.sin(th[i])]); Cs.append(v[noear[i]]); Cd.append(d)
    zc=(zr-(back[int(f2p(yb))]*.5+edge[int(f2p(yb))]*.5))/ps; c=np.array([zc,-yb]); m=np.abs(p[:,0])<14; pp=p[m]; pi_=noear[m]; th=np.arctan2(pp[:,1]-c[1],-(pp[:,2]-c[0])); R_=np.hypot(pp[:,2]-c[0],pp[:,1]-c[1])
    for a in np.radians(np.arange(-42,146,7)):
        q=np.where(np.abs(th-a)<.07)[0]
        if not len(q): continue
        i=q[np.argmax(R_[q])]; r=ray(zr-c[0]*ps,f2p(yb),np.cos(th[i])*ps,-np.sin(th[i])*ps,inpr); d=pp[i].copy(); d[2]=c[0]-np.cos(th[i])*r; d[1]=c[1]+np.sin(th[i])*r; Cs.append(v[pi_[i]]); Cd.append(d)
    for yy in(bot+30,bot+48): # neck
        nk_=ids[(np.abs(hv[ids][:,1]+yy)<10)&(W0[ids,3]>.2)]
        if len(nk_)<6: continue
        q=hv[nk_]; lo,hi=q.min(0),q.max(0); fz=zp(chin)-62; bz=max(bz0+6,fz-2.3*nkw)
        for i in range(0,len(nk_),3): a=(q[i]-lo)/(hi-lo); Cs.append(v[nk_[i]]); Cd.append([-nkw+a[0]*2*nkw,q[i][1],bz+a[2]*(fz-bz)])
    src=src[:2]+[np.array(Cs)]; dst=dst[:2]+[np.array(Cd)]; sm=sm[:2]+[np.full(len(Cs),.3)]
hv=v.copy(); hv[ids]=fit()(v[ids])
# ------------------------------------------------ colour
vt,ftx=load_uv(); key={tuple(q):i for i,q in enumerate(map(tuple,f))}; fi=np.array([key[tuple(q)] for q in hf]); sel=g[fi]; uvq=vt[ftx[fi]].copy(); sk_=sel=='body'
lo,hi=uvq[sk_].reshape(-1,2).min(0),uvq[sk_].reshape(-1,2).max(0); uvq[sk_]=(uvq[sk_]-lo)/(hi-lo)*[.98,.88]+[.01,.11]; eyew=np.zeros(len(fi),int)
for k_,e in enumerate('lr'):
    m=sel==f'helper-{e}-eye'; p=hv[hf[m]]; c=p.reshape(-1,3).mean(0); r=np.ptp(p.reshape(-1,3)[:,0])/2; fwd=p[:,:,2].mean(1)>c[2]; uvq[m]=np.clip((p[:,:,:2]-c[:2])/r*.5+.5,0,1)*[.09,.09]+[.01+.12*k_,.01]; uvq[np.where(m)[0][~fwd]]=[.30,.05]; eyew[m]=1
corner=np.column_stack([hf.reshape(-1),np.round(uvq.reshape(-1,2)*1e5).astype(int)]); u,ix,inv=np.unique(corner,axis=0,return_index=True,return_inverse=True); hu=uvq.reshape(-1,2)[ix].copy(); hu[:,1]=1-hu[:,1]; vi=u[:,0]; ht_=tris(inv.reshape(-1,4)); hp=hv[vi]; nn=normals(hv,tris(hf))[vi]
N=2048; tid,bc=raster(np.column_stack([hu*N-.5,np.zeros(len(hu))]),ht_,N,N); m=tid>=0; cc=ht_[tid[m]]; B_=bc[m][...,None]; po=(hp[cc]*B_).sum(1); no=(nn[cc]*B_).sum(1); no/=np.linalg.norm(no,axis=1,keepdims=True)+1e-9; iseye=np.isin(tid[m]%len(hf),np.where(eyew)[0])
def fill(im,mk,er=3): fg=nd.binary_erosion(mk>150,iterations=er); ix=nd.distance_transform_edt(~fg,return_distances=False,return_indices=True); return im[ix[0],ix[1]]
bkr=nd.minimum_filter1d(back.astype(float),9)-15
def rmp(im,x,y): return rm(im,np.minimum(x,np.interp(y,np.arange(len(bkr)),bkr)),y)
def rm(im,x,y): return np.concatenate([cv2.remap(im,x[i:i+30000].astype('f4')[None],y[i:i+30000].astype('f4')[None],cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)[0] for i in range(0,len(x),30000)]).astype('f4')
fmF=cv2.resize(fm,(FULL.shape[1],FULL.shape[0])); Ff=fill(FULL,fmF,int(4/KF)); cy=int(chin); pc=pm.copy(); prow=np.arange(pc.shape[0]); clothes=int(min(479,EAR[3]+10)); Pf=fill(pr,pc,9)
ck=[l[i_,:2] for i_ in(50,280,101,330,205,425)]; sk0=np.median(np.vstack([Ff[int(y/KF)-9:int(y/KF)+9,int(x/KF)-9:int(x/KF)+9].reshape(-1,3) for x,y in ck]),0); print('skin',sk0)
a=np.abs(po[:,0]); prx=zr-po[:,2]*ps; pry=pt+(-po[:,1]-ft)*ps
# rows under the ear in the profile belong to jaw and neck until the clothes start: look the colour up no lower than the jaw line
jl=lambda x:np.interp(x,[edge[int(f2p(chin))]+25,EAR[0],EAR[2]+20],[min(476,f2p(chin)-6+H['beard']*1.3*ps),EAR[3]+.45*(f2p(chin)-EAR[3]),EAR[3]+8]); P_=rmp(Pf,prx,np.minimum(pry,jl(prx)))
side=ss(.62,.30,np.abs(no[:,2]))*ss(30,60,a); side=np.maximum(side,ss(.15,-.10,no[:,2])); zf_=np.percentile(po[:,2],99); side=side*ss(118,58,po[:,2]); side=np.maximum(side,ss(jw*.95,jw*1.12,a)*ss(-(yb-5),-(yb+15),po[:,1])*ss(120,95,po[:,2]))
topw=ss(.45,.75,no[:,1])*ss(-(l[10,1]-14),-(l[10,1]-60),po[:,1]); mx_=(back[int(f2p(yb))]+edge[int(f2p(yb))])/2; T_=rmp(Pf,mx_-20+np.abs((prx-mx_)%160-80)*1.0,pt+24+a*.40*ps); bk=ss(-.55,-.85,no[:,2]); ky=np.minimum(pry,EAR[3]+5); K_=rm(Pf,np.clip(np.interp(ky,np.arange(len(bkr)),bkr)-4-np.abs(po[:,0])*.55*ps,0,pr.shape[1]-1),ky)
hairc=np.median(rm(Pf,np.array([back[int(EAR[1])]-22.]*3),np.array([EAR[1]-10.,EAR[1],EAR[1]+10])),0)
def bake(front):
    x=(po[:,0]+cx)/KF; y=-po[:,1]; F_=rm(front,x,np.minimum(y,cy-3)/KF); band=(side>.4)&(side<.6)&(po[:,1]<-yb)&(po[:,1]>-l[152,1]); gn=np.clip(np.median(F_[band],0)/np.median(P_[band],0),.8,1.25)
    # the two photos were lit differently: carry the front's tone round the cheek
    lr=np.log((F_+6)/(P_*gn+6)); w_=((side>.08)&(side<.92)&(np.abs(lr).max(1)<.45)&(no[:,2]>.1)).astype('f4'); Q=np.zeros((N,N,4),'f4'); Q[m]=np.column_stack([lr*w_[:,None],w_]); Q=cv2.resize(cv2.GaussianBlur(cv2.resize(Q,(256,256),interpolation=cv2.INTER_AREA),(0,0),9),(N,N))[m]; PG=P_*gn*np.exp(Q[:,:3]/(Q[:,3:]+.004)*ss(.004,.05,Q[:,3])[:,None])
    c=F_*(1-side[:,None])+PG*side[:,None]; c=c*(1-bk[:,None])+K_*gn*bk[:,None]; c=c*(1-topw[:,None])+T_*gn*topw[:,None]
    # below jaw line: own skin tone, softly shaded
    jy=np.interp(a,[0,jw*.55,jw*.95],[cy+H['beard'],(l[150,1]+l[379,1])/2+6,-ey(EAR[3])+14]); nk=ss(jy-2,jy+20,y)*ss(-.75,-.2,no[:,2]); nk=np.maximum(nk,ss(cy+18+H['beard'],cy+40+H['beard'],y)); nk=np.maximum(nk,ss(0,20,pry-jl(prx))*ss(.2,.6,side)*ss(-.55,-.2,no[:,2])); nk=np.maximum(nk,ss(-ey(EAR[3])+4,-ey(EAR[3])+44,y)*ss(.1,-.2,no[:,2])); c=c*(1-nk[:,None])+(sk0*np.array([.90,.90,.90]))*nk[:,None]
    e=iseye; c[e]=rm(front,x[e],y[e]/KF); im=np.zeros((N,N,3),'f4'); im[m]=c; ix=nd.distance_transform_edt(~m,return_distances=False,return_indices=True); return np.clip(im[ix[0],ix[1]],0,255).astype('u1')
neutral=bake(Ff); faces={'neutral':neutral}; K_J=json.load(open(REP+'tools/characters/config.json'))[I]; ex=cv2.imread(fs[I*5+2] if 'fs' in globals() else sorted(glob.glob(REP+'source_refs/character_sheets/grok_*.jpg'))[I*5+2]); H_,W_=ex.shape[:2]; gc,gr=K_J['grid']; ANC=[33,133,362,263,168,6,197,195,5,4]; lF=l/KF
OV=[10,338,297,332,284,251,389,356,454,323,361,288,397,365,379,378,400,377,152,148,176,149,150,136,172,58,132,93,234,127,162,21,54,103,67,109]
for nm,i in(('angry',2),('happy',[9,9,13,9,9,11,11,11,3,9][I]),('hurt',4)):
    c_,r=i%gc,i//gc; ce=cv2.resize(ex[int(r*H_/gr):int((r+1)*H_/gr),int(c_*W_/gc):int((c_+1)*W_/gc)],None,fx=2,fy=2,interpolation=3); le,_=lms(ce)
    if le is None: faces[nm]=neutral; print('no face',nm); continue
    M,_=cv2.estimateAffinePartial2D(le[ANC,:2].astype('f4'),lF[ANC,:2].astype('f4'),method=cv2.LMEDS); w=cv2.warpAffine(ce,M,(Ff.shape[1],Ff.shape[0]),flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE); msk=np.zeros(Ff.shape[:2],'u1'); cv2.fillPoly(msk,[lF[OV,:2].astype(int)],255); m2=np.zeros_like(msk); cv2.fillPoly(m2,[(le[OV,:2]@M[:,:2].T+M[:,2]).astype(int)],255); msk&=m2; q=int(23/KF)|1; msk=cv2.GaussianBlur(cv2.erode(msk,np.ones((q,q),'u1')),(0,0),9/KF)[...,None]/255.
    s_=msk[...,0]>.7; gn=np.clip(Ff[s_].mean(0)/w[s_].mean(0),.75,1.3); faces[nm]=bake(np.clip(Ff*(1-msk)+w*gn*msk,0,255).astype('u1'))
def tone(q): # flat studio light -> own depth, contrast kept
    c=q.astype('f4'); lum=c@np.array([.11,.59,.30],'f4'); lo_=cv2.GaussianBlur(lum,(0,0),14); det=np.clip((lum+4)/(lo_+4),.6,1.5)**.22; return np.clip(255*(c*det[...,None]/255).clip(0,1)**1.05*np.array([.97,.98,.985],'f4'),0,255).astype('u1')
faces={k_:tone(q) for k_,q in faces.items()}
# bun / ponytail beads: joined ellipsoids with hair colour from the profile picture, own corner of the picture
BV=np.zeros((0,3));BT=np.zeros((0,3),int);BU=np.zeros((0,2))
if 'bun' in H:
    b=np.array(H['bun'],float); C_=np.column_stack([0*b[:,0],-((b[:,1]-pt)/ps+ft),(zr-b[:,0])/ps]); R3=np.column_stack([b[:,4]/ps,b[:,3]/ps,b[:,2]/ps]); nu,nv=40,(26 if len(b)==1 else 40); VV_=[]
    for j in range(nv+1):
        q=j/nv
        if len(b)==1: ph=np.pi*q; ce,yy=C_[0],np.cos(ph)*R3[0,1]; rr=np.sin(ph); rx,rz=rr*R3[0,0],rr*R3[0,2]; ctr=ce+[0,yy,0]
        else:
            s_=q*(len(b)-1); fi_=lambda a:np.interp(s_,range(len(b)),a); env=min(1,q*9+.5)*np.sqrt(max(0,1-(max(0,q-.72)/.28)**2)); ctr=np.array([0,fi_(C_[:,1]),fi_(C_[:,2])]); rx,rz=fi_(R3[:,0])*env,fi_(R3[:,2])*env
        for i in range(nu+1):
            a_=2*np.pi*i/nu; wv=1+.025*np.sin(a_*9+q*14); VV_.append(ctr+[np.sin(a_)*rx*wv,0,np.cos(a_)*rz*wv]); 
    BV=np.array(VV_); BU=np.array([[.36+.62*abs(((i/nu)*2)%2-1),.905+.085*j/nv] for j in range(nv+1) for i in range(nu+1)]); BT=np.array([t_ for j in range(nv) for i in range(nu) for p0 in[j*(nu+1)+i] for t_ in((p0,p0+nu+1,p0+1),(p0+1,p0+nu+1,p0+nu+2))])
    x0,y0,x1,y1_=[int(v_) for v_ in(b[-1,0]-b[-1,2]*.7,b[-1,1]-b[-1,3]*.7,min(518,b[-1,0]+b[-1,2]*.7),min(478,b[-1,1]+b[-1,3]*.7))] if len(b)==1 else (400,340,470,440); tile=cv2.resize(pr[y0:y1_,x0:x1],(int(.64*N),int(.10*N)),interpolation=3)
    for k_ in faces: q=faces[k_]; q[int(.9*N):int(.9*N)+tile.shape[0],int(.35*N):int(.35*N)+tile.shape[1]]=tone(tile)[:N-int(.9*N)]
for k_,q in faces.items(): cv2.imwrite(f'{OUT}face_{k_}.webp',q,[cv2.IMWRITE_WEBP_QUALITY,92])
np.savez(f'/tmp/h/head{I}.npz',hv=hv,ids=ids,hf=hf,l=l,cx=cx,ear=ear,vi=vi,hu=hu,ht=ht_,BV=BV,BT=BT,BU=BU,cy=cy,beard=H['beard'],nkw=nkw,sk=sk0,jw=jw,skt=tone(sk0[None,None].astype('u1'))[0,0])
V2=np.vstack([hp,BV]); T2=np.vstack([ht_,BT+len(hp)]); U2=np.vstack([hu,BU]); q=faces['neutral']; tid2=None
def tex(a_,w=430,h=560,sc=1.45,fc='neutral'):
    c_,s_=np.cos(a_),np.sin(a_); R=np.array([[c_,0,-s_],[0,1,0],[s_,0,c_]]); q_=V2@R.T; p=np.stack([w/2+q_[:,0]*sc,h/2-(q_[:,1]+l[6,1]+5)*sc,q_[:,2]],1); T,B=raster(p,T2,w,h); m_=T>=0; uv=(U2[T2[T[m_]]]*B[m_][...,None]).sum(1); n_=normals(q_,T2); L=np.clip(((n_[T2[T[m_]]]*B[m_][...,None]).sum(1))@np.array([.35,.5,.79]),0,1)*.6+.45; o_=np.full((h,w,3),70,'f4'); im_=faces[fc]; o_[m_]=im_[np.clip((uv[:,1]*N).astype(int),0,N-1),np.clip((uv[:,0]*N).astype(int),0,N-1)]*L[:,None]; return np.clip(o_,0,255).astype('u1')
r=cv2.resize(fr[:, max(0,int(cx)-150):int(cx)+150],None,fx=1.45,fy=1.45)[:560]; r=np.vstack([r,np.zeros((560-len(r),r.shape[1],3),'u1')]); cv2.imwrite(f'/tmp/h/p{I}.jpg',np.hstack([r,tex(0),tex(.6),tex(1.57),tex(2.6),tex(.35,fc='angry'),tex(.35,fc='hurt')]))
