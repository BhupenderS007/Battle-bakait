import sys; sys.path.insert(0,'/home/user/Battle-bakait/tools/characters/hd')
src=open('/home/user/Battle-bakait/tools/characters/hd/step3_pose.py').read().split("np.savez('/tmp/body4")[0].replace("[1.35,1.6,1.05]","[1.25,1.5,.9]").replace("[1.4,1.65,1.05]","[1.3,1.55,.9]").replace("[1.45,1.65,1.05]","[1.35,1.55,.9]").replace("[1.5,1.6,1.05]","[1.4,1.5,.9]"); exec(src)
OUT=REP+f'assets/characters/{ID}/'; vt,ftx=load_uv(); g1=lambda a,s:nd.gaussian_filter1d(a,s,mode='nearest'); ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
W=W0/np.maximum(W0.sum(1),1e-9)[:,None]
arm=lambda s:W[:,[BN.index(n+s) for n in('upper_arm_','lower_arm_','hand_')]].sum(1); leg=lambda s:W[:,[BN.index(n+s) for n in('thigh_','shin_','foot_')]].sum(1)
bodyi=np.unique(f[g=='body']); CF=f[g=='body']; CF=CF[(W[CF][:,:,4].max(1)<.30)&(W[CF][:,:,[7,10,13,16]].sum(2).max(1)<.9)]; tig=np.unique(CF)
# ---- shoulder slope: bring the top outline onto the photo
SIDE=mk[:,C['side'][0]:C['side'][1]]>60
cols=np.arange(a_,b_); mt=np.array([np.where(F[:,c])[0][0] if F[:,c].any() else 9999 for c in cols]).astype(float)
yarm=Jd['upper_arm_l'][1]-.13
nohead=np.setdiff1d(np.concatenate([bodyi,tig]),np.where(W[:,[3,4]].sum(1)>.25)[0])
xs=np.arange(-.30,.301,.01); mtop=np.full(len(xs),np.nan)
for i,x in enumerate(xs):
    q=nohead[np.abs(V[nohead][:,0]-x)<.012]; mtop[i]=V[q][:,1].max() if len(q) else np.nan
xx=np.abs(xs); ptop=wy(np.interp(cx+xs/S,cols,mt)); dlt=ptop-mtop; dlt=(dlt+dlt[::-1])/2; use=(xx>.115)&(xx<.235)&np.isfinite(dlt); D_=np.interp(np.abs(V[:,0]),xs[use&(xs>0)],dlt[use&(xs>0)]); print('shoulder shift',np.round(dlt[use&(xs>0)],3))
r_=ss(yarm,Jd['upper_arm_l'][1]+.04,V[:,1])*(1-W[:,[3,4]].sum(1)); V[:,1]+=D_*r_
# ---- outline fit, row by row
rows=np.arange(top,bot); L_=[];T_=[];AR=[];AL=[];LL=[];LR=[]
crotch=next(y for y in range(top+350,bot) if (~F[y,cx-3:cx+3]).any()); print('crotch',crotch,'S',S)
for y in rows:
    r=np.where(np.diff(np.concatenate([[0],F[y,a_:b_].astype(int),[0]])))[0].reshape(-1,2)+a_; r=[q for q in r if q[1]-q[0]>6]
    n=[np.nan,np.nan]; T=[q for q in r if q[0]<=cx<q[1]]; T_.append(T[0] if len(r)>=3 and T and y<crotch else n)
    AR.append(r[0] if len(r)>=3 and y<crotch and T else n); AL.append(r[-1] if len(r)>=3 and y<crotch and T else n)
    lg=[q for q in r if abs((q[0]+q[1])/2-cx)<95 and y>=crotch]; LR.append(lg[0] if len(lg)==2 else n); LL.append(lg[1] if len(lg)==2 else n)
T_,AR,AL,LL,LR=[np.array(q,float) for q in(T_,AR,AL,LL,LR)]
def fit(ids,tgt,s1=5,sm=6,ax=0,c0=cx,dirn=1.,lim=(.6,1.9)):
    """scale and centre a tube of vertices so its outline follows the photo rows"""
    p=V[ids]; ry=np.clip(np.round(px(p[:,1])).astype(int)-top,0,len(rows)-1); lo=np.full(len(rows),np.nan);hi=lo.copy()
    for y in range(len(rows)):
        q=np.abs(ry-y)<=s1
        if q.sum()>5: lo[y],hi[y]=p[q,ax].min(),p[q,ax].max()
    A=(tgt[:,0]-c0)*S*dirn;B=(tgt[:,1]-c0)*S*dirn; A,B=np.minimum(A,B),np.maximum(A,B); ok=np.isfinite(A)&np.isfinite(lo)&(hi-lo>.01); y_=np.arange(len(rows))
    k=np.clip((B-A)[ok]/(hi-lo)[ok],*lim); cm=((lo+hi)/2)[ok]; ct=((A+B)/2)[ok]; I=lambda a:g1(np.interp(y_,y_[ok],a),sm)
    return I(k),I(cm),I(ct),ry
def app(ids,w,r,ax=0): k,cm,ct,ry=r; ry=np.clip(np.round(px(V[ids,1])).astype(int)-top,0,len(rows)-1); V[ids,ax]+=w*((V[ids,ax]-cm[ry])*k[ry]+ct[ry]-V[ids,ax])
al,ar_,ll,lr=arm('l'),arm('r'),leg('l'),leg('r'); allc=np.union1d(bodyi,tig)
torso=allc[(al[allc]+ar_[allc]<.35)&(W[allc][:,4]<.3)]; ftT=fit(tig[(al[tig]+ar_[tig]<.35)],T_)
side=np.array([(lambda q:[q[0],q[-1]] if len(q)>20 else [np.nan]*2)(np.where(SIDE[y])[0]) for y in rows],float)+C['side'][0]
hipr=side[int(px(Jd['thigh_l'][1]))-top]; zc=hipr.mean(); print('side centre',zc)
fits=[]
wT=1-np.clip((al+ar_)*1.4,0,1); torsoall=allc[(px(V[allc][:,1])<crotch+30)]
legz=ss(crotch+40,crotch-10,px(V[:,1])) if False else 1-ss(crotch-30,crotch+30,px(V[:,1]))
neckfade=1-ss(Jd['neck'][1]-.06,Jd['neck'][1]+.02,V[:,1])
tt=tig[(al[tig]+ar_[tig]<.35)&(px(V[tig][:,1])<crotch+25)]; rz=fit(tt,side,ax=2,c0=zc,dirn=-1.,sm=9)
sdl=[fit(tig[(q[tig]>.5)&(px(V[tig][:,1])>crotch-10)],t_) for q,t_ in((ll,LL),(lr,LR))]
srl=[fit(tig[(q[tig]>.5)&(px(V[tig][:,1])>crotch-10)&(px(V[tig][:,1])<C['shoe']-4)],side,ax=2,c0=zc,dirn=-1.,sm=12) for q in(ll,lr)]
sar=[fit(allc[q[allc]>.6],t_,s1=6) for q,t_ in((al,AL),(ar_,AR))]
V1=V.copy()
app(allc,wT[allc]*legz[allc]*neckfade[allc],ftT); app(allc,wT[allc]*legz[allc]*neckfade[allc],rz,2)
shoey=wy(C['shoe'])
for q,r in zip((ll,lr),sdl): app(allc,(q*(1-legz))[allc],r)
notshoe=ss(shoey-.02,shoey+.03,V1[:,1])
for q,r in zip((ll,lr),srl): app(allc,(q*(1-legz)*notshoe)[allc],r,2)
for q,r,s in zip((al,ar_),sar,'lr'):
    w=(q*(1-ss(.35,.9,W[:,BN.index('hand_'+s)])*1.0)*(1-ss(Jd['upper_arm_l'][1]-.10,Jd['upper_arm_l'][1]+.02,V1[:,1])))[allc]; app(allc,w,r)
    k=np.sqrt(np.clip(r[0][np.clip(np.round(px(V[allc,1])).astype(int)-top,0,len(rows)-1)],.7,1.5)); z_=V[allc,2]; V[allc,2]+=w*(z_-0)*(k-1)
# ---- shoes: one smooth shape over the foot
h=np.load('/tmp/head4.npz'); hv=h['hv']; hid=h['ids']; l=h['l']; hf=h['hf']
# ---- head: photo-fitted mesh, metric scale from the turnaround
Lx=im[top-10:top+190,cx-90:cx+90]; import mediapipe as mp; from mediapipe.tasks import python as P0; from mediapipe.tasks.python import vision as V9; exec("L='/tmp/claude-0/s/195377494562/scratchpad/lm/'\n"+open('/home/user/Battle-bakait/tools/characters/hd/step1_landmarks.py').read().split("lm/'\n")[1].split("s=ort")[0].replace("V.","V9.").replace("P.Base","P0.Base")); lt,_=lms(cv2.resize(Lx,None,fx=4,fy=4,interpolation=3)); lt=lt/4+[cx-90,top-10,0]
sc=np.linalg.norm(lt[10,:2]-lt[152,:2])/np.linalg.norm(l[10,:2]-l[152,:2])*S*.90; oy=wy(lt[152,1])+l[152,1]*sc+.004; nz=(zc-(C['side'][0]+np.where(mk[int(lt[4,1])-3:int(lt[4,1])+4,C['side'][0]:C['side'][1]]>120)[1].min()))*S; oz=nz-hv[hid][:,2].max()*sc; print('head scale',sc,'nose z',nz,'top',hv[hid][:,1].max()*sc+oy)
hw=hv*sc+[0,oy,oz]; vy=np.load('/tmp/base_m.npy')[:,1]; wh=ss(5.75,6.35,vy); isH=np.zeros(len(V),bool); isH[hid]=1
Vh=V.copy(); Vh[hid]=V[hid]*(1-wh[hid,None])+hw[hid]*wh[hid,None]
# ------------------------------------------------ pieces
P=[] # name, verts, tris, weights, uv(per corner)
def cyl(p,t,c,rect,flipseam):
    """cylinder chart: c(y)->centre xz. returns split verts index + uv"""
    ce=c(p[:,1]); a=np.arctan2(p[:,0]-ce[:,0],p[:,2]-ce[:,1])/(2*np.pi)+.5; yy=p[:,1]; vv=(yy.max()-yy)/(np.ptp(yy)+1e-9); ua=a[t]; wrap=np.ptp(ua,1)>.5; ua=np.where(wrap[:,None]&(ua<.5),ua+1,ua); uv=np.stack([ua,vv[t]],-1)
    k=np.round(np.column_stack([t.reshape(-1),(ua.reshape(-1)>1).astype(int)])).astype(int); u,ix,inv=np.unique(k,axis=0,return_index=True,return_inverse=True); q=uv.reshape(-1,2)[ix]; q=np.column_stack([rect[0]+q[:,0]/1.2*rect[2],rect[1]+q[:,1]*rect[3]]); return u[:,0],inv.reshape(-1,3),q
def axisc(p,n=24):
    e=np.linspace(p[:,1].min(),p[:,1].max(),n+1); m=(e[1:]+e[:-1])/2; c=[]
    for i in range(n):
        q=p[(p[:,1]>=e[i]-.01)&(p[:,1]<=e[i+1]+.01)]; c.append((q.min(0)+q.max(0))[[0,2]]/2 if len(q)>3 else [np.nan]*2)
    c=np.array(c); 
    for j in(0,1): ok=np.isfinite(c[:,j]); c[:,j]=g1(np.interp(m,m[ok],c[ok,j]),1.5)
    return lambda y:np.column_stack([np.interp(y,m,c[:,0]),np.interp(y,m,c[:,1])])
def lip(p,A,t,rim,d,inn):
    """turn a cut edge inwards so the cloth has thickness"""
    if len(rim)==0: return p,A,t
    E=np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]); rs=np.zeros(len(p),bool); rs[rim]=1; ed=E[rs[E].all(1)]; key={(a,b) for a,b in map(tuple,ed)}; ed=np.array([e for e in key if (e[1],e[0]) not in key]); u=np.unique(ed); m=-np.ones(len(p),int); m[u]=len(p)+np.arange(len(u)); q=inn(p[u]); c=p[u]; q=c+(q-c)*d
    p2=np.vstack([p,q]); A2=np.vstack([A,A[u]]); nt=[]
    for a,b in ed: nt+=[(b,a,m[a]),(b,m[a],m[b])]
    return p2,A2,np.vstack([t,np.array(nt)])
Tt=tris(CF); Tb=tris(f[g=='body'])
def tag(T,fn): return T[fn(T)]
Wt=W.copy(); hemy,sly,cuy=wy(C['hem']),wy(C['sleeve']),wy(C['cuff'])
isarm=al+ar_; islegfoot=ll+lr
def piece(name,verts,T,fields,rect,mat,extra=None,sm=0,lp=None):
    p,A,t=verts,Wt,T; rims=[]
    for s in fields: 
        used=np.unique(t); 
        p2,A2,t2,rm=clip(p,np.column_stack([A,np.stack(fields,1)]) if p is verts else A,t,s if p is verts else A[:,17+len(rims)]); p,A,t=p2,A2,t2; rims.append(rm)
    for k_,rm in enumerate(rims):
        if name in('shirt','trousers','jacket') and len(rm):
            E=np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]); key=set(map(tuple,E)); ed=np.array([e for e in key if (e[1],e[0]) not in key]); u=np.unique(ed); u=u[np.abs(A[u,17+k_])<1e-6]
            if not len(u): continue
            ed=ed[np.isin(ed,u).all(1)]; n_=normals(p,t); m=-np.ones(len(p),int); m[u]=len(p)+np.arange(len(u)); dn_=n_[u]*1.; dn_[:,1]=0; dn_/=np.linalg.norm(dn_,axis=1,keepdims=True)+1e-9; q=p[u]-dn_*.011; q[:,1]+=.004 if k_==0 or name=='trousers' else -.004
            p=np.vstack([p,q]); A=np.vstack([A,A[u]]); t=np.vstack([t]+[np.array([(b,a,m[a]),(b,m[a],m[b])]) for a,b in ed])
    P.append([name,p,A[:,:17],t,rect,mat]); return rims
ry=np.clip(np.round(px(V[:,1])).astype(int)-top,0,len(rows)-1); torow=lambda a:(lambda y_,ok:np.stack([g1(np.interp(y_,y_[ok],a[ok,j]),2) for j in(0,1)],1))(np.arange(len(rows)),np.isfinite(a[:,0])); QT,QL,QR,QS=[torow(a) for a in(T_,LL,LR,side)]
def hard(ids,Q,ax,c0,dn_,s1=7):
    p=V[ids]; r=ry[ids]; rr_=np.arange(r.min(),r.max()+1); lo=np.array([p[np.abs(r-y)<=s1,ax].min() if (np.abs(r-y)<=s1).any() else np.nan for y in rr_]); hi=np.array([p[np.abs(r-y)<=s1,ax].max() if (np.abs(r-y)<=s1).any() else np.nan for y in rr_]); ok=np.isfinite(lo); lo=g1(np.interp(rr_,rr_[ok],lo[ok]),4); hi=g1(np.interp(rr_,rr_[ok],hi[ok]),4); a=(Q[r,0]-c0)*S*dn_; b=(Q[r,1]-c0)*S*dn_; a,b=np.minimum(a,b),np.maximum(a,b); i=r-r.min(); V[ids,ax]=a+(p[:,ax]-lo[i])/(hi[i]-lo[i])*(b-a)

for s_ in 'lr':
    for a_n,b_n2,amt in(('upper_arm_','lower_arm_',.24),('lower_arm_','hand_',.17)):
        A0,B0=Jd[a_n+s_],Jd[b_n2+s_]; d_=(B0-A0); L_n=np.linalg.norm(d_); d_=d_/L_n; t_=(V-A0)@d_; foot_=A0+np.clip(t_,0,L_n)[:,None]*d_; prof=np.sin(np.clip(t_/L_n,0,1)*np.pi)**.6 if a_n=='upper_arm_' else np.clip(1.25-t_/L_n,0,1)*np.clip(t_/L_n*4+.4,0,1); V+=(V-foot_)*(W[:,BN.index(a_n+s_)]*amt*prof)[:,None]
Vsk=V.copy(); cr=crotch-top; yw=wy(np.arange(len(rows))+top); lean=1+.11*np.exp(-((yw-Jd['upper_arm_l'][1]+.06)/.10)**2)-.12*np.exp(-((yw-1.06)/.11)**2)-.05*np.exp(-((yw-.93)/.09)**2); QT=cx+(QT-cx)*lean[:,None]
sm_=QS.mean(1,keepdims=True); QS=sm_+(QS-sm_)*(1-.12*np.exp(-((yw-1.02)/.13)**2)+.08*np.exp(-((yw-1.27)/.10)**2))[:,None]
for Q in(QL,QR): c_=Q.mean(1,keepdims=True); Q[:]=c_+(Q-c_)*(.96+.05*np.exp(-((yw-.66)/.12)**2))[:,None]
tb=tig[(isarm[tig]<.3)]; up=tb[(ry[tb]<=cr)&(ry[tb]>px(yarm)-top+12)]; hard(up,QT,0,cx,1.)
for s_,Q in((1,QL),(-1,QR)):
    i=tb[(ry[tb]>cr)&(V[tb][:,0]*s_>0)&(px(V[tb][:,1])<C['cuff']+14)]; hard(i,Q,0,cx,1.); q=i[V[i][:,1]>0]; hard(q,np.stack([QS[:,0],QS[:,1]],1),2,zc,-1.)
yv=V[:,1]
keep=(W[:,3]>.02)&isH; V[keep]=Vh[keep]
smv=smooth(V,Tt,7); V=np.where(np.isin(np.arange(len(V)),tig)[:,None],smv,V)     # cloth hides muscle cuts
nrm=normals(V,Tt); collar=wy(C['colb'])-(wy(C['colb'])-wy(C['colf']))*ss(-.03,.065,V[:,2])
# cloth hangs from the widest point above it
q=tig[(isarm[tig]<.3)&(V[tig][:,1]>hemy-.12)]; c0=np.array([0,np.median(V[q][:,2])]); th=np.arctan2(V[q][:,0],V[q][:,2]-c0[1]); rr=np.hypot(V[q][:,0],V[q][:,2]-c0[1]); nr=rr.copy()
for i in range(len(q)):
    if V[q[i],1]<yarm+.02: near=(np.abs((th-th[i]+np.pi)%(2*np.pi)-np.pi)<.10)&(V[q][:,1]>=V[q[i],1]-.005)&(V[q][:,1]<V[q[i],1]+.16)&(V[q][:,1]<yarm+.06); nr[i]=max(rr[i],np.percentile(rr[near],92)) if near.any() else rr[i]
hang=V.copy(); hang[q,0]=np.sin(th)*nr; hang[q,2]=c0[1]+np.cos(th)*nr; hang=smooth(hang,Tt[(isarm[Tt].max(1)<.3)&(V[Tt][:,:,1].min(1)>hemy-.10)],6)
nh=normals(hang,Tt); Vs=hang+nh*.005+nh*(ss(hemy+.12,hemy-.02,V[:,1])*(isarm<.5)*.006)[:,None]
yct,yh=wy(C['colb']),wy(C['colb'])-wy(C['colf'])
def neckf(p): # distance from the crew-neck opening
    fr_=(np.sqrt((p[:,0]/.086)**2+(np.minimum(p[:,1]-yct,0)/yh)**2)-1)*.07; bk=yct+.006-p[:,1]; w=ss(-.03,.015,p[:,2]); return fr_*w+bk*(1-w)
# shirt torso + sleeves (one skin, cut at hem, cuffs and collar)
f1=np.where(isarm>.5,V[:,1]-sly,V[:,1]-hemy); f2=collar-V[:,1]
BELT=hemy+.075; JH=hemy+.115; SL=Jd['upper_arm_l'][1]-.155; SHY=.235
tk=ss(BELT+.045,BELT+.005,Vs[:,1])*(isarm<.5); Vs=Vs-nh*(.020*tk)[:,None]
Vs=Vs-nh*(.018*ss(.095,.135,np.abs(Vs[:,0]))*ss(1.12,1.22,Vs[:,1]))[:,None]
piece('shirt',Vs,Tt,[np.where(isarm>.40,-.05+0*Vs[:,1],Vs[:,1]-(BELT-.03)),np.minimum(neckf(Vs),yct-.030-Vs[:,1]),np.maximum(.112-np.abs(Vs[:,0]),1.13-Vs[:,1])],None,0)
opn=lambda y:.030+.050*ss(1.10,1.40,y)
Vj=hang+nh*.017+nh*(ss(JH+.10,JH-.02,V[:,1])*(isarm<.5)*.012+ss(SL+.06,SL-.01,V[:,1])*(isarm>.5)*.006)[:,None]
def neckj(p): fr_=(np.sqrt((p[:,0]/.082)**2+(np.minimum(p[:,1]-yct-.01,0)/yh)**2)-1)*.07; return np.where(p[:,2]>0,fr_,yct+.008-p[:,1])
piece('jacket',Vj,Tt,[np.where(isarm>.5,Vj[:,1]-SL,Vj[:,1]-JH),np.minimum(neckj(Vj),yct-.004-Vj[:,1]+ss(.075,.095,np.abs(Vj[:,0]))*.03),np.where(Vj[:,2]>.0,np.abs(Vj[:,0])-opn(Vj[:,1]),.05)],None,4)
nt_=normals(V,Tt); Vt=V+nt_*(.004+.010*np.exp(-((V[:,1]-SHY-.035)/.035)**2)+.006*np.exp(-((V[:,1]-BELT+.02)/.022)**6))[:,None]
for s_,b_n in((1,'l'),(-1,'r')):
    i=tb[(V[tb][:,0]*s_>0)&(V[tb][:,1]<SHY+.12)]; q=i[np.abs(V[i][:,1]-SHY)<.02]; cc=(V[q].min(0)+V[q].max(0))/2; rr=np.ptp(V[q],0)/2; SHC=globals().setdefault('SHC',{}); SHC[s_]=(cc,rr); w=ss(SHY+.022,SHY-.004,Vt[i][:,1])[:,None]; tgt=cc+(Vt[i]-cc)*np.array([.74,1,.74]); Vt[i]=np.where([True,False,True],Vt[i]*(1-w)+tgt*w,Vt[i])
piece('trousers',Vt,Tt[(isarm[Tt].max(1)<.3)],[np.minimum(BELT-Vt[:,1],1),Vt[:,1]-SHY+.03],None,1)
# shoes: lofted on a last, turned out like the sheet
sp=[];st=[];sw=[];suv=[]; ns,nr_=26,28; L_s=C.get('shoelen',.292)
for s_,b_n in((1,'foot_l'),(-1,'foot_r')):
    b0=len(sp); cxs=(QL if s_>0 else QR)[int(C['cuff'])-top].mean(); hx=(cxs-cx)*S; hz=float(np.median(V[tb[(V[tb][:,0]*s_>0)&(np.abs(V[tb][:,1]-wy(C['cuff']))<.03)]][:,2]))
    for i in range(ns+1):
        u=i/ns; z=-.078+L_s*u; e=max(0.,1-(2*u-1)**8)**.42 if True else 1; hwd=np.interp(u,[0,.12,.3,.5,.7,.86,1],[.032,.040,.041,.045,.053,.049,.030])*(.35+.65*e); ht=np.interp(u,[0,.08,.2,.34,.48,.66,.85,1],[.080,.105,.118,.112,.086,.070,.060,.040]); cxo=s_*.010*np.sin(u*np.pi)
        for j in range(nr_):
            a=2*np.pi*j/nr_; ca,sa=np.cos(a),np.sin(a); X=np.sign(ca)*abs(ca)**.72*hwd; Y=ht*.5+np.sign(sa)*abs(sa)**.60*ht*.5; X*=1-.38*max(0,(Y/ht-.35))**1.3*(1.0 if u>.25 else .7)
            if Y<.024: X*=1.07
            t_=s_*.30; px_,pz_=cxo+X,z; sp.append([hx+px_*np.cos(t_)+pz_*np.sin(t_),Y,hz+pz_*np.cos(t_)-px_*np.sin(t_)]); sw.append(np.eye(17)[BN.index(b_n)]); suv.append((u,j/nr_))
    bs=len(sp); 
    for i in range(7):
        u=i/6; y=.075+(SHY-.075)*u; r1,r2=.049+(SHC[s_][1][0]*.96-.049)*u,.057+(SHC[s_][1][2]*.96-.057)*u; bx,bz=(SHC[s_][0][0]-hx)*u**1.5,(SHC[s_][0][2]-hz+.018)*u**1.5
        for j in range(nr_): a=2*np.pi*j/nr_; X=np.cos(a)*r1; z=np.sin(a)*r2-.022*(1-u)-.0*u; t_=s_*.30*(1-u*.5); sp.append([hx+bx+X*np.cos(t_)+z*np.sin(t_),y,hz+bz+z*np.cos(t_)-X*np.sin(t_)]); q=np.zeros(17); q[BN.index(b_n)]=1-u*.8; q[BN.index(b_n.replace('foot','shin'))]=u*.8; sw.append(q)
    for i in range(6):
        for j in range(nr_): A1,B1=bs+i*nr_+j,bs+i*nr_+(j+1)%nr_; st+=[(A1,B1,A1+nr_),(A1+nr_,B1,B1+nr_)]
    idx=lambda i,j:b0+i*nr_+j%nr_
    for i in range(ns):
        for j in range(nr_): st+=[(idx(i,j),idx(i,j+1),idx(i+1,j)),(idx(i+1,j),idx(i,j+1),idx(i+1,j+1))]
    for i,fl in((0,1),(ns,0)):
        for j in range(1,nr_-1): st.append((idx(i,0),idx(i,j+1),idx(i,j)) if fl else (idx(i,0),idx(i,j),idx(i,j+1)))
sp=np.array(sp); P.append(['shoes',sp,np.array(sw),np.array(st)[:,[0,2,1]] if np.cross(sp[st[0][1]]-sp[st[0][0]],sp[st[0][2]]-sp[st[0][0]])@(sp[st[0][0]]-sp[:nr_].mean(0)-[0,0,0])<0 else np.array(st),None,2])
cp=[];ct_=[];na=40
for lay,off in((0,0.),(1,.006)):
    for i in range(5):
        u=i/4
        for j in range(na+1):
            a=np.radians(38+284*j/na); X=np.sin(a); Z=np.cos(a); fw=ss(-.2,1,Z); yb_=yct-.012-.045*fw; rx=.082+.016*u+off; rz=.080+.014*u+off; cp.append([X*rx,yb_+(.052-.012*fw)*u,Z*rz-.012])
R5=na+1
for lay in(0,1):
    for i in range(4):
        for j in range(na): p0=lay*5*R5+i*R5+j; q_=[(p0,p0+1,p0+R5),(p0+R5,p0+1,p0+R5+1)]; ct_+=q_ if lay else [t[::-1] for t in q_]
for j in range(na): p0=4*R5+j; p1=9*R5+j; ct_+=[(p0,p0+1,p1),(p1,p0+1,p1+1)]
for j in(0,na):
    for i in range(4): p0=i*R5+j; p1=5*R5+i*R5+j; ct_+=[(p0,p1,p0+R5),(p0+R5,p1,p1+R5)]
cp=np.array(cp); cw=np.zeros((len(cp),17)); cw[:,2]=.8; cw[:,3]=.2; P.append(['collar',cp,cw,np.array(ct_),None,5])
# arms: skin from inside the sleeve to the fingertips
fs_=np.where((g=='body')&(isarm[f].min(1)>.5)&(Vsk[f][:,:,1].max(1)<SL+.040))[0]; ARMUV=vt[tris(ftx[fs_])]; P.append(['arms',Vsk,W.copy(),tris(f[fs_]),None,3])
# pants and shirt must not poke through each other
def refine(p,A,t):
    e=np.sort(np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1); u,inv=np.unique(e,axis=0,return_inverse=True); inv=inv.ravel(); n_=len(t); m=len(p)+inv; a,b_,c_=m[:n_],m[n_:2*n_],m[2*n_:]
    return np.vstack([p,(p[u[:,0]]+p[u[:,1]])/2]),np.vstack([A,(A[u[:,0]]+A[u[:,1]])/2]),np.vstack([np.column_stack(q) for q in((t[:,0],a,c_),(a,t[:,1],b_),(c_,b_,t[:,2]),(a,b_,c_))])
# ------------------------------------------------ outlines for colour lookup
def halfw(p,arr): pass
def rowint(a): y_=np.arange(len(rows)); ok=np.isfinite(a[:,0]); return np.stack([np.interp(y_,y_[ok],a[ok,j]) for j in(0,1)],1)
Tr,ARr,ALr,LLr,LRr=[rowint(q) for q in(T_,AR,AL,LL,LR)]
bi0,bi1={'CHAR_04':(904,1224)}[ID]; bcx=1064; Bk=np.zeros_like(F); Bk[:,bi0:bi1]=mk[:,bi0:bi1]>120
def fill(img,m,er=3): fg=nd.binary_erosion(m,iterations=er); ix=nd.distance_transform_edt(~fg,return_distances=False,return_indices=True); return img[ix[0],ix[1]]
Fi=fill(im,F); Bi=fill(im,Bk)
A_=2048; atl=np.zeros((A_,A_,3),'f4'); dn=np.zeros((A_,A_,4),'f4'); cov=np.zeros((A_,A_),bool); hgt=np.zeros((A_,A_),'f4')
VV=[];NN=[];UU=[];WW=[];TT=[];nv=0; rng=np.random.default_rng(1)
LAST=[0,0]
def emit(p,Aw,t,n,uvs):
    global nv
    ix,ti,uv=uvs; VV.append(p[ix]);NN.append(n[ix]);UU.append(uv);WW.append(Aw[ix]);TT.append(ti+nv); nv+=len(ix); q=np.column_stack([uv*A_-.5,np.zeros(len(uv))]); tid,bc=raster(q,ti,A_,A_); m=tid>=0; c=ti[tid[m]]; b=bc[m][...,None]; LAST[:]=[c,bc[m]]; return m,(p[ix][c]*b).sum(1),(n[ix][c]*b).sum(1)
def look(pos,nor,tgt,ymin=0,ymax=9999):
    """photo colour for a tube surface: straight projection in front, mirrored round the sides"""
    ry=np.clip(px(pos[:,1])-top,0,len(rows)-1); lo=np.interp(ry,np.arange(len(rows)),tgt[:,0]); hi=np.interp(ry,np.arange(len(rows)),tgt[:,1]); c=(lo+hi)/2; hw=(hi-lo)/2; a=np.arctan2(nor[:,0],np.abs(nor[:,2])); a=np.clip(a,-np.pi/2,np.pi/2); lim=1.0; fold=np.where(np.abs(a)>lim,np.sign(a)*(2*lim-np.abs(a)),a); u=np.sin(fold); xr=(pos[:,0]/S+cx-c)/np.maximum(hw,1); k=ss(.75,.92,np.abs(xr)); u=(1-k)*np.clip(xr,-1,1)+k*u; X=c+u*hw*.94; Y=np.clip(ry+top,ymin,ymax)
    s=lambda im_,x_:cv2.remap(im_,x_.astype('f4')[None],Y.astype('f4')[None],cv2.INTER_CUBIC)[0].astype('f4') if len(x_)<32000 else np.concatenate([cv2.remap(im_,x_[i:i+30000].astype('f4')[None],Y[i:i+30000].astype('f4')[None],cv2.INTER_CUBIC)[0].astype('f4') for i in range(0,len(x_),30000)])
    w=ss(-.22,.22,nor[:,2])[:,None]; return s(Fi,X)*w+s(Bi,2*bcx-(bcx+(X-cx)))*(1-w)
from scipy.ndimage import map_coordinates as mc
vol=rng.standard_normal((48,48,48)); vol=nd.gaussian_filter(vol,1.,mode='wrap'); vol/=vol.std()
def noise(p,f,o=0): return np.concatenate([mc(vol,((q*f+o)%48).T,order=1,mode='grid-wrap') for q in np.array_split(p,max(1,len(p)//200000))])
def crease(p,f,o): n=noise(p,f,o); return 1-np.sqrt(n*n+.02)
def folds(po,no,kind):
    x,y,z_=po.T; w1=np.stack([noise(po,[8,8,8],7),noise(po,[8,8,8],19),noise(po,[8,8,8],31)],1)*.016; q=po+w1; bell=lambda c,s_:np.exp(-((y-c)/s_)**2)
    if kind=='leg':
        d1=np.column_stack([x,y+.55*z_*1.0,z_])+w1; back=ss(.3,-.5,no[:,2]); front=1-back
        k=Jd['shin_l'][1]; j=np.maximum.reduce([bell(k,.07)*(.45+.55*back),bell(SHY+.05,.075),bell(Jd['thigh_l'][1]-.05,.06)]); return crease(d1,[9,42,9],11)*.0150*j+crease(q,[16,70,16],23)*.0050*j+crease(np.column_stack([x,y*.35,z_])+w1,[22,22,22],3)*.0085*(1-j)
    if kind=='torso': j=bell(BELT+.05,.10); tw=np.column_stack([x,y+x*.5,z_])+w1; return crease(tw,[8,34,8],11)*.0045*j+crease(np.column_stack([x,y-np.abs(x)*.8,z_])+w1,[10,24,10],5)*.0032*(1-j)
    if kind=='jacket': ar=np.abs(x)>.20; j=np.where(ar,bell(SL+.06,.08),bell(JH+.05,.08)); return crease(q,[9,38,9],41)*.0050*j+crease(np.column_stack([x,y-np.abs(x)*1.0,z_])+w1,[11,26,11],15)*.0036*(1-j)
    return crease(q,[10,44,10],11)*.005
gr=lambda d,w:np.exp(-(d/w)**2)          # stitched seam
def put(m,c,rough,h=0): atl[m]=c; dn[m,2]=rough; cov[m]=1; hgt[m]=h
skin=np.median(im[int(px(1.0)),:][F[int(px(1.0)),:]&(im[int(px(1.0)),:,2]>im[int(px(1.0)),:,0]+25)],0) if True else 0; rs_=np.arange(425,480); skin=np.median(np.vstack([im[y,int(ARr[y-top,0])+8:int(ARr[y-top,1])-8] for y in rs_]),0); print('skin',skin)
skin=255*(skin/255)**1.16*np.array([.96,.97,.97])
R={'torso':(0,0,.5,.40),'sl':(0,.41,.12,.08),'sr':(.12,.41,.12,.08),'ll':(.5,0,.25,.62),'lr':(.75,0,.25,.62),'fl':(.25,.41,.24,.08),'fr':(.405,.5,.09,.36),'jt':(0,.5,.40,.36),'jl':(0,.87,.2,.12),'jr':(.2,.87,.2,.12),'jc':(.40,.92,.6,.075),'al':(.5,.64,.25,.27),'ar':(.75,.64,.25,.27)}
pad=lambda r:(r[0]+.004,r[1]+.004,r[2]-.008,r[3]-.008)
uvv=np.zeros((len(V),2)); uvv[f[g=='body'].ravel()]=vt[ftx[g=='body'].ravel()]
from scipy.spatial import cKDTree as cKD
fing=np.zeros(len(V))
for bn,l_ in full.items():
    if bn.startswith('finger') and not bn.split('.')[0].endswith('-1'): fing[l_[:,0].astype(int)]+=l_[:,1]
def mhuv(p,t,r0,s1):
    from scipy.spatial import cKDTree
    q=np.unique(t); ix=q; m=-np.ones(len(p),int); m[q]=np.arange(len(q)); d,j=cKDTree(Vsk[bodyi]).query(p[q],k=3); w=1/(d+1e-6); w/=w.sum(1,keepdims=True); uv=(uvv[bodyi][j]*w[...,None]).sum(1); uv=(uv-uv.min(0))/np.ptp(uv,0); return ix,m[t],np.column_stack([r0[0]+uv[:,0]*r0[2],r0[1]+uv[:,1]*r0[3]])
import scipy.sparse as sps
def soft(A,t_,it):
    n_=len(A); e=np.vstack([t_[:,[0,1]],t_[:,[1,2]],t_[:,[2,0]]]); M=sps.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n_,n_)).tocsr(); M=((M+M.T)>0).astype(float)+sps.eye(n_); M=sps.diags(1/np.asarray(M.sum(1)).ravel())@M
    for _ in range(it): A=M@A
    return A
def waist(name,p,A,t_):
    A=A.copy(); y=p[:,1]; th=[11,12,14,15]; hj=Jd['thigh_l'][1]
    if name=='trousers':
        A=soft(A,t_,14); up=ss(hj-.03,hj+.075,y); A*=(1-up)[:,None]; A[:,0]+=up        # belt and seat belong to the hips
    else:
        A[:,0]+=A[:,th].sum(1); A[:,th]=0; arm=A[:,[5,6,8,9]].sum(1)
        lowb=(ss(BELT+.10,BELT+.01,y) if name=='shirt' else .45*ss(JH+.10,JH-.02,y))*(arm<.2); A*=(1-lowb)[:,None]; A[:,0]+=lowb; A=soft(A,t_,6 if name=='shirt' else 12)
    return A/A.sum(1,keepdims=True)
for q_ in P:
    if q_[0] in('shirt','trousers','jacket'):
        q_[2]=waist(q_[0],q_[1],q_[2],q_[3])
        p,Aw,t=refine(q_[1],q_[2],q_[3]); n=normals(p,t); kind={'shirt':'torso','trousers':'leg','jacket':'jacket'}[q_[0]]; h_=folds(p,n,kind);
        if q_[0]=='jacket':
            js=Jd['upper_arm_l']; dd=np.hypot(np.abs(p[:,0])-abs(js[0])+.005,(p[:,1]-js[1]+.075)*.8); cz=np.exp(-(dd/.075)**4); h_=h_*(1-cz)+np.mean(h_)*.5*cz; p=p*(1-cz[:,None])+soft(p,t,30)*cz[:,None]; n=normals(p,t)
        if q_[0]=='trousers':
            hj=Jd['thigh_l'][1]; cz=np.exp(-(np.abs(p[:,0])/.055)**4)*ss(hj-.22,hj-.10,p[:,1])*ss(BELT-.02,BELT-.06,p[:,1]); h_=h_*(1-cz)+np.mean(h_)*.5*cz; p=p*(1-cz[:,None])+soft(p,t,25)*cz[:,None]; n=normals(p,t)
        pin=1. if q_[0]!='trousers' else ss(BELT-.03,BELT-.07,p[:,1]); p=p+n*((h_-.5*np.mean(h_))*pin*(.6 if q_[0]=='shirt' else 1.))[:,None]; q_[1],q_[2],q_[3]=p,Aw,t
WHITE=np.array([214,216,218.]); LEA=np.array([50,38,33.]); PAN=np.array([66,60,57.]); CLO=np.array([50,47,46.])
for name,p,Aw,t,_,mat in P:
    ax=lambda s:Aw[:,[BN.index(n+s) for n in('upper_arm_','lower_arm_','hand_')]].sum(1); n=normals(p,t); lg=np.sign(p[:,0])
    if name=='shirt':
        k=Aw[:,[5,6,8,9]].sum(1)[t].mean(1)>.5; sx=p[t][:,:,0].mean(1)
        for sel,rc,tg in((~k,'torso',Tr),(k&(sx>0),'sl',ALr),(k&(sx<0),'sr',ARr)):
            if not sel.any(): continue
            tt_=t[sel]; q=np.unique(tt_); cf=axisc(p[q]); ix,ti,uv=cyl(p*1.,tt_,cf,(0,0,1,1),0); uv[:,1]=(uv[:,1]-uv[:,1].min())/np.ptp(uv[:,1]); r0=pad(R[rc]); uv=np.column_stack([r0[0]+uv[:,0]*r0[2],r0[1]+uv[:,1]*r0[3]])
            m,po,no=emit(p,Aw,tt_,n,(ix,ti,uv)); c=look(po,no,tg)
            if rc!='torso': hx=px(po[:,1]); 
            nb=neckf(po) if rc=='torso' else np.full(len(po),1.); rib=ss(.021,.018,nb); shade=(1-.35*np.exp(-((nb-.020)/.0022)**2)-.10*rib*(np.sin(np.arctan2(po[:,0],po[:,2])*150)>0))[:,None]*.93; put(m,shade*look(po,no,tg,C['colf']+9,(C['hem'] if rc=='torso' else C['sleeve'])-5),.80,(.0006*crease(po,[30,30,30],2))*(1-rib)+rib*.0022)
    elif name in('trousers','jacket','collar'):
        k=Aw[:,[5,6,8,9]].sum(1)[t].mean(1)>.5; sx=p[t][:,:,0].mean(1)
        sels={'trousers':((sx>=0,'ll'),(sx<0,'lr')),'jacket':((~k,'jt'),(k&(sx>0),'jl'),(k&(sx<0),'jr')),'collar':((sx>-9,'jc'),)}[name]
        for sel,rc in sels:
            tt_=t[sel]; q=np.unique(tt_); cf=axisc(p[q]); ix,ti,uv=cyl(p*1.,tt_,cf,(0,0,1,1),0); uv[:,1]=(uv[:,1]-uv[:,1].min())/np.ptp(uv[:,1])
            if name=='collar': lay=(ix>=5*R5); uv[:,1]=uv[:,1]*.48+.52*lay
            r0=pad(R[rc]); uv=np.column_stack([r0[0]+uv[:,0]*r0[2],r0[1]+uv[:,1]*r0[3]]); m,po,no=emit(p,Aw,tt_,n,(ix,ti,uv)); x,y,z_=po.T; ax_=np.abs(x); grain=noise(po,[380,380,380],6)*.7; wear=noise(po,[26,26,26],12)
            if name=='trousers':
                twill=np.sin((x+z_)*2600+y*2600); c=CLO*(1+.05*twill+.07*wear)[:,None]; h=.00010*twill; lx=ax_-np.interp(y,[SHY,Jd['shin_l'][1],Jd['thigh_l'][1]],[.150,.128,.100]); ky=Jd['shin_l'][1]+.005
                box=np.maximum(np.abs(lx)/.056,np.abs(y-ky)/.088); r_=(np.abs(lx)/.056)**4+(np.abs(y-ky)/.088)**4; pad_=ss(1.05,.95,r_)*(no[:,2]>.05); quilt=np.abs(np.sin((y-ky)*np.pi/.0285)); c=c*(1-pad_[:,None])+LEA*1.15*(1+.10*grain[:,None])*pad_[:,None]; h=h+pad_*(.0016+.0030*quilt**.5); edge=gr(r_-1.05,.10)*(no[:,2]>.05); c=c*(1-.55*edge[:,None])
                seam=gr(no[:,2]-.02,.05)*(lx>0); st=gr(y-(BELT-.085-1.1*np.maximum(.17-ax_,0)),.0016)*(no[:,2]>0)*(ax_>.09)*(y>BELT-.17); c=c*(1-.5*np.maximum(seam,st)[:,None]); h=h-.0014*np.maximum(seam,st)
                yt=(Jd['thigh_l'][1]+Jd['shin_l'][1])/2-.005; out_=no[:,0]*np.sign(x); zc=z_-np.median(z_); cq=(np.abs(zc)/.062)**8+(np.abs(y-yt)/.078)**8; cg=ss(1.06,.94,cq)*ss(.35,.55,out_)*(lx>.01); ce=gr(cq-1,.30)*ss(.35,.55,out_)*(lx>.01); cfl=gr(y-(yt+.036),.0020)*cg; plt=np.maximum(gr(zc-.022,.0018),gr(zc+.022,.0018))*cg*(y<yt+.034); csn=(np.hypot(np.abs(zc)-.036,y-yt-.022-.002)<.0055)&(cg>.5)
                c=c*(1+.16*cg-.55*np.maximum.reduce([ce,cfl,plt*.7]))[:,None]; h=h+.0042*cg+.0016*cg*(y>yt+.036)-.0018*np.maximum(cfl,plt); c[csn]=[176,180,184]
                side_s=gr(zc+.004,.0016)*ss(.6,.8,out_)*(1-cg); c=c*(1-.45*side_s)[:,None]; h=h-.0014*side_s; fade=ss(-.2,.9,noise(po,[14,14,14],77))*ss(SHY+.42,SHY+.02,y); c=c*(1+.10*fade)[:,None]
                rough=np.where(pad_>.5,.46,.82); rough=np.where(csn,.25,rough); bt=ss(BELT-.046,BELT-.043,y); c=c*(1-bt[:,None])+np.array([26,30,38.])*(1+.12*grain[:,None])*bt[:,None]; h=h*(1-bt)+bt*(.004+.0002*grain-.0012*gr(y-(BELT-.007),.0012)-.0012*gr(y-(BELT-.038),.0012)); rough=np.where(bt>.5,.42,rough); bk=(ax_<.030)&(no[:,2]>0)&(bt>.5); fr__=bk&((ax_>.021)|(np.abs(y-(BELT-.023))>.014)); c[fr__]=[190,192,196]; rough=np.where(fr__,.22,rough); h=h+.004*fr__
            else:
                c=LEA*(1+.10*grain+.16*wear)[:,None]; h=.00016*grain; rough=np.full(len(po),.40)+.06*wear
                if rc=='jt':
                    yk=1.335-.25*np.maximum(ax_-.10,0); side_=ss(.62,.66,np.abs(np.arctan2(no[:,0],np.abs(no[:,2])))/1.57); pn=side_*ss(yk-.012,yk-.016,y); c=c*(1-pn[:,None])+PAN*(1+.08*grain+.1*wear)[:,None]*pn[:,None]; g1_=np.maximum.reduce([gr(y-yk,.0022),gr(side_-.5,.25)*(y<yk-.012),gr(y-(JH+.030),.0020)]); c=c*(1-.6*g1_[:,None]); h=h-.0022*g1_
                    pipe=gr(y-(yk-.009),.0032)[:,None]; c=c*(1-pipe)+WHITE*.92*pipe; h=h+.0014*pipe[:,0]
                    od=np.where(no[:,2]>-.2,ax_-opn(y),1.); trim=ss(.017,.015,od)*(z_>0); c=c*(1-trim[:,None])+np.array([34,28,26.])*trim[:,None]; h=h+.0016*trim; zp=ss(.007,.006,od)*(z_>0)*(ax_<.082)*(no[:,2]>.25); tooth=(np.sin(y*1500)>0); c=np.where((zp>.5)[:,None],np.where(tooth[:,None],[175,178,182],[45,45,48]),c); rough=np.where(zp>.5,.28,rough); h=h+zp*tooth*.0012
                    px_,py_=ax_-.118,y-(JH+.105); pk=ss(1.06,.96,(np.abs(px_)/.040)**6+(np.abs(py_)/.036)**6)*(no[:,2]>.1); pe=gr((np.abs(px_)/.040)**6+(np.abs(py_)/.036)**6-1,.35)*(no[:,2]>.1); flap=gr(py_-.012+.10*0*px_,.0016)*pk; c=c*(1-.45*np.maximum(pe,flap)[:,None]); h=h+.0022*pk-.0012*flap; sn=np.hypot(px_,py_-.002)<.0052; c[sn&(no[:,2]>.1)]=[185,188,192]; rough=np.where(sn,.25,rough)
                elif rc!='jc':
                    s_l=gr(y-(SL+.024),.0020); st2=gr(y-(SL+.060),.007)[:,None]; c=c*(1-st2)+PAN*st2; st3=np.maximum(gr(y-(SL+.049),.0016),gr(y-(SL+.071),.0016)); c=c*(1-st3[:,None])+WHITE*.9*st3[:,None]; c=c*(1-.6*s_l[:,None]); h=h-.002*s_l+.0012*st3
                else: s_l=gr(np.modf(np.abs(y*60))[0]-.5,.10)*.5; c=c*(1-.35*s_l[:,None]); h=h-.0010*s_l
            put(m,c,rough,h)
    elif name=='shoes':
        sx=p[t][:,:,0].mean(1)
        for sel,rc,tg in((sx>=0,'fl',LLr),(sx<0,'fr',LRr)):
            tt_=t[sel]; pr2=p[:,[0,2,1]]*1.; q=np.unique(tt_); cf=axisc(pr2[q],10); ix,ti,uv=cyl(pr2,tt_,cf,(0,0,1,1),0); r0=pad(R[rc]); uv[:,1]=(uv[:,1]-uv[:,1].min())/np.ptp(uv[:,1]); uv=np.column_stack([r0[0]+uv[:,0]*r0[2],r0[1]+uv[:,1]*r0[3]]); m,po,no=emit(p,Aw,tt_,n,(ix,ti,uv))
            yy=slice(C['shoe']+14,C['shoe']+34); base=np.median(im[yy][F[yy]],0); sole=ss(.027,.024,po[:,1])[:,None]; edge=np.exp(-((po[:,1]-.029)/.003)**2)[:,None]; lea=(1+.10*noise(po,[120,120,120],2))[:,None]; tr=(np.sin(po[:,2]*420)>.2)*ss(.016,.012,po[:,1]); strp=np.maximum(gr(po[:,1]-.135,.011),gr(po[:,1]-.195,.011)); strp=ss(.35,.55,strp); bkl=(strp>.5)&(np.abs(np.abs(po[:,0])-np.abs(sp[:,0]).mean()-.052)<.03)&(np.abs(no[:,2]-.35)<.22)&(np.abs(no[:,0])>.6); cuff_=ss(SHY-.022,SHY-.018,po[:,1]); c=LEA*.80*lea*(1-.5*edge)*(1-sole)+np.array([30,29,29.])*sole*(1-.45*tr[:,None]); c=c*(1-.35*strp[:,None]); c[bkl]=[182,186,190]; hh=noise(po,[330,330,330],8)*.00022+(1-sole[:,0])*0+.003*sole[:,0]-tr*.002+strp*.0034+cuff_*.0025+bkl*.003-edge[:,0]*.0012; put(m,c,np.where(bkl,.24,.40+.4*sole[:,0]),hh)
    else:
        sx=p[t][:,:,0].mean(1)
        for sel,rc,tg in((sx>=0,'al',ALr),(sx<0,'ar',ARr)):
            # MakeHuman's own unwrap keeps every finger separate
            tt_=t[sel]; 
            q=np.unique(tt_); r0=pad(R[rc]); s1=1 if rc=='al' else -1; b='l' if rc=='al' else 'r'; pr2=p*1.
            uc=ARMUV[sel]; a0,a1=uc.reshape(-1,2).min(0),np.ptp(uc.reshape(-1,2),0); kk=np.column_stack([tt_.reshape(-1),np.round(uc.reshape(-1,2)*1e5).astype(int)]); _,i0,ti=np.unique(kk,axis=0,return_index=True,return_inverse=True); ti=ti.reshape(-1,3); ix=tt_.reshape(-1)[i0]; uv=(uc.reshape(-1,2)[i0]-a0)/a1; uv=np.column_stack([r0[0]+uv[:,0]*r0[2],r0[1]+uv[:,1]*r0[3]]); fv=fing[ix]; m,po,no=emit(p,Aw,tt_,n,(ix,ti,uv)); hy=Jd['hand_'+b][1]; c=look(po,no,tg,C['sleeve']+24); w=ss(hy+.02,hy+.10,po[:,1])[:,None]; kn=ss(hy-.055,hy-.09,po[:,1])[:,None]; fl=skin*(1-.10*kn*[1.2,1.1,.5]); lum=c/np.maximum(c.mean(1,keepdims=True),1); c=(c*.35+skin*.65)*w+fl*(1-w); hh=noise(po,[260,260,260])*.00004; fa=(fv[LAST[0]]*LAST[1]).sum(1)
            gl=ss(.62,.38,fa)*ss(hy+.118,hy+.115,po[:,1]); strap=gl*ss(hy+.018,hy+.021,po[:,1])*ss(hy+.049,hy+.046,po[:,1]); edge=np.clip(1-np.abs(gl-.5)*2,0,1); s2=gl*np.maximum(gr(po[:,1]-hy-.075,.0018),gr(po[:,1]-hy-.095,.0018)); plate=gl*ss(.35,.6,np.abs(no[:,0]))*(np.sign(no[:,0])==s1)*ss(hy+.055,hy+.06,po[:,1])*ss(hy+.112,hy+.108,po[:,1]); hh=hh+plate*.003-s2*.0014; lea=(np.array([42,33,30.])[None]*(1-plate[:,None])+PAN*plate[:,None])*(1+.14*noise(po,[150,150,150],9))[:,None]*(1-.5*s2[:,None]); st_=np.array([205,205,208.]); c=c*(1-gl[:,None])+gl[:,None]*(lea*(1-strap[:,None])+st_*strap[:,None])*(1-.5*edge[:,None]); hh=hh+gl*.0016+strap*.0012+gl*noise(po,[420,420,420],4)*.00025
            put(m,c,.52-.10*gl+.2*strap,hh)

print('body verts',nv,'tris',sum(map(len,TT)),'cover',cov.mean())
hg=np.where(cov,hgt,0); ixd=nd.distance_transform_edt(~cov,return_distances=False,return_indices=True); hg=hgt[ixd[0],ixd[1]]
pm_=np.zeros((A_,A_,3)); 
VA=np.vstack(VV); TA=np.vstack(TT); UA=np.vstack(UU); tid,bc=raster(np.column_stack([UA*A_-.5,np.zeros(len(UA))]),TA,A_,A_); m_=tid>=0; pm_[m_]=(VA[TA[tid[m_]]]*bc[m_][...,None]).sum(1); pm_=pm_[ixd[0],ixd[1]]
su=np.clip(np.linalg.norm(np.gradient(nd.gaussian_filter(pm_,(2,2,0)),axis=1),axis=2),2e-4,3e-3); sv=np.clip(np.linalg.norm(np.gradient(nd.gaussian_filter(pm_,(2,2,0)),axis=0),axis=2),2e-4,3e-3)
lumh=cv2.cvtColor(np.clip(atl[ixd[0],ixd[1]],0,255).astype('u1'),cv2.COLOR_BGR2GRAY).astype('f4'); hl_=(nd.gaussian_filter(lumh,1.2)-nd.gaussian_filter(lumh,14))/255*.004
hs_=nd.gaussian_filter(hg,1.0)+hl_*(np.abs(dn[ixd[0],ixd[1]][...,2]-.80)<.012)*.6; gx_=np.gradient(hs_,axis=1)/su; gy_=np.gradient(hs_,axis=0)/sv; il=1/np.sqrt(1+gx_**2+gy_**2)
cav=np.clip(1+(nd.gaussian_filter(hg,1.2)-nd.gaussian_filter(hg,9))/.0018*.5,.35,1.12)
ixd=nd.distance_transform_edt(~cov,return_distances=False,return_indices=True); atl=np.clip(atl[ixd[0],ixd[1]]*np.clip(cav,.5,1.0)[...,None],0,255); dn=dn[ixd[0],ixd[1]]; cl_=(dn[...,2]>.55)[...,None]; atl=np.where(cl_,atl,np.clip(atl/np.clip(cav,.5,1.0)[...,None],0,255)*np.clip(cav,.82,1)[...,None]); dn[...,0]=-gx_*il*.5+.5; dn[...,1]=-gy_*il*.5+.5; dn[...,3]=np.clip(cav,0,1)
np.savez('/tmp/b5.npz',V=np.vstack(VV),N=np.vstack(NN),U=np.vstack(UU),W=np.vstack(WW),T=np.vstack(TT),atl=atl,dn=dn,cov=cov,Vh=Vh,Wa=W,sc=sc,oy=oy,oz=oz,J=J)
VA=np.vstack(VV);TA=np.vstack(TT); UA=np.vstack(UU); ci=atl[np.clip((UA[:,1]*A_).astype(int),0,A_-1),np.clip((UA[:,0]*A_).astype(int),0,A_-1)]
h=np.load('/tmp/head4.npz'); n0=len(VA); T2=np.vstack([TA,tris(hf)+n0]); V2=np.vstack([VA,Vh]); x=np.clip(hv[:,0]+h['cx'],0,485).astype(int); y=np.clip(-hv[:,1],0,635).astype(int); C2=np.vstack([ci,np.load('/tmp/hd4.npz')['fr'][y,x].astype(float)])
o=[view(V2,T2,a,440,1000,520,0,.88,c_)[0] for a,c_ in((0,None),(.7,None),(1.57,None),(0,C2),(.7,C2),(3.14,C2))]; cv2.imwrite('/tmp/s5.jpg',np.hstack(o)); cv2.imwrite('/tmp/s5a.jpg',cv2.resize(atl.astype('u1'),(1000,1000)))
