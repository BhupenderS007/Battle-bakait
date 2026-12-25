"""Body and clothes for any fighter, from the turnaround sheet.  body.py <index 0-9>   (head.py first)
Anatomy: MakeHuman CC0. Outline, depth and cloth colours: the character's own sheet. Output: CHAR_xx.glb, body.webp, body_d.webp"""
import sys,os; HD=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HD); I=int(sys.argv[1]); ID='CHAR_%02d'%(I+1); WK='/tmp/claude-0/s/195377494562/scratchpad/'
REP=os.path.abspath(HD+'/../../..')+'/'
sys.argv=['x',str(I),WK+'w',WK+'lm/face.task']
_o=open(REP+'tools/characters/build_char.py').read().split('# ------------------------------------------------------------------ skeleton')[0]
_o=_o.replace("os.path.abspath(os.path.dirname(__file__)+'/../..')",repr(REP[:-1])).replace('A=1024','A=2048').replace('512','1024').replace('500/(b-a+8)','1000/(b-a+8)').replace('256','512').replace('sigma_s=8,sigma_r=.18','sigma_s=2,sigma_r=.05').replace('*1.10,0,255','*1.0,0,255')
exec(_o); PHOTO=atl
if I==5:
    bdq=atl[:,:1024].astype('u1'); bdy0_=int(4+.12*(bot-top)*sc); bdy1_=int(4+.42*(bot-top)*sc); bdg_=bdq[...,2].astype(int); bdmk_=np.zeros(bdq.shape[:2],'u1'); bdmk_[bdy0_:bdy1_,300:724]=((bdg_<165)[bdy0_:bdy1_,300:724]*255).astype('u1'); bdmk_=cv2.dilate(bdmk_,np.ones((9,9),'u1')); PHOTO=atl.copy(); PHOTO[:,:1024]=cv2.inpaint(bdq,bdmk_,7,cv2.INPAINT_TELEA)
SC=sc; fs_sheet=None
TYo,WL,WR=TY.copy(),wl.copy(),wr.copy(); AYo,AI,AO=AY.copy(),ai.copy(),ao.copy(); FF=F.copy(); CX,TOP,BOT,CROTCH,CHIN,YS,YA,YE,SG=cx,top,bot,crotch,chin,ys,ya,ye,s; depth0=depth; HH_=H; LONG=long_skirt; DZ_=np.array([depth(y) for y in np.arange(top,bot)],float)*S
G={0:dict(hem=.505,sl=.97,cuff=.062,foot='sandal',scarf=1,stiff=.4),1:dict(hem=.945,sl=.70,foot='shoe',shoe=(222,224,228),sari=1),2:dict(hem=.725,sl=.97,cuff=.075,foot='sandal',vest=.535,band=1),
4:dict(hem=.715,sl=.97,cuff=.075,foot='sandal',vest=.525),5:dict(hem=.60,sl=.95,cuff=.095,foot='sandal',mala=1,baggy=1),6:dict(hem=.66,sl=.78,cuff=.10,foot='sandal',band=1,baggy=1),
7:dict(hem=.975,sl=.96,foot='shoe',shoe=(40,42,96),sari=1,vest=.475),8:dict(hem=.965,sl=.40,foot='sandal',sari=1),9:dict(hem=.535,sl=.97,cuff=.055,foot='shoe',shoe=(34,44,70),suit=1,stiff=1)}[I]
_p=open(HD+'/step3_pose.py').read().split("np.savez('/tmp/body4")[0].replace("ID='CHAR_04'; I=3;","").replace("'/tmp/base_m.npy'","f'/tmp/h/base{I}.npy'").replace("REP='/home/user/Battle-bakait/'","pass").replace("WK='/tmp/claude-0/s/195377494562/scratchpad/w/'","WK=WK+'w/'").replace("C=dict(cx=184,front=(16,352),side=(720,864),sleeve=388,hem=503,cuff=866,shoe=850,colb=213,colf=243)","C=dict(cx=CX,front=K['front'],side=K['side'])").replace("[1.35,1.6,1.05]","[1.25,1.5,.9]").replace("[1.4,1.65,1.05]","[1.3,1.55,.9]").replace("[1.45,1.65,1.05]","[1.35,1.55,.9]").replace("[1.5,1.6,1.05]","[1.4,1.5,.9]").replace("full={}\n","full={}\nK_=K\n")
exec(_p); S=1.72/(BOT-TOP); px=lambda y:BOT-y/S; wy=lambda p:(BOT-p)*S; cx=CX; top,bot=TOP,BOT
g1=lambda a,s:nd.gaussian_filter1d(np.asarray(a,float),s,mode='nearest'); ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1)); vt,ftx=load_uv(); OUT=REP+f'assets/characters/{ID}/'
W=W0/np.maximum(W0.sum(1),1e-9)[:,None]; armw=lambda s_:W[:,[BN.index(n+s_) for n in('upper_arm_','lower_arm_','hand_')]].sum(1); legw=lambda s_:W[:,[BN.index(n+s_) for n in('thigh_','shin_','foot_')]].sum(1)
al,ar_,ll,lr=armw('l'),armw('r'),legw('l'),legw('r'); isarm=al+ar_; isleg=ll+lr; bodyi=np.unique(f[g=='body']); CF=f[g=='body']; Tb=tris(CF)
frac=lambda t:wy(TOP+t*(BOT-TOP)); RY=np.arange(TOP,BOT); 
wlm=lambda y:np.interp(px(y),TYo,WL)*S; wrm=lambda y:np.interp(px(y),TYo,WR)*S
dz=DZ_; zfm=lambda y:np.interp(px(y),RY,dz[:,0]); zbm=lambda y:np.interp(px(y),RY,dz[:,1])
if G.get('sari'): # the loose end of the sari must not become part of the body outline
    WR=np.minimum(WR,WL*1.05); WL=np.minimum(WL,WR*1.05); yT=wy(TYo); med=lambda a,b,q:np.median(q[(yT>a)&(yT<b)]); u=np.clip((.92-yT)/(.92-.12),0,1); lowr=ss(.97,.88,yT)
    for q in(WL,WR): t_=med(.84,.96,q)*(1-u)+med(.10,.24,q)*u; q[:]=q*(1-lowr)+t_*lowr
    yR=wy(RY); u=np.clip((.92-yR)/(.92-.12),0,1); lowr=ss(1.0,.88,yR); 
    for j in(0,1): q=dz[:,j]; m0=lambda a,b:np.median(q[(yR>a)&(yR<b)]); t_=m0(.84,.97)*(1-u)+m0(.10,.24)*u; dz[:,j]=q*(1-lowr)+np.sign(t_)*min(abs(t_).max(),.17)*np.abs(t_)/abs(t_).max()*lowr
    if I==8: dz[:,0]=np.minimum(dz[:,0],.118)
yarm=wy(YA); ysh=wy(YS); YH=Jd['hips'][1]; HEM=frac(G['hem']); YW=max(YH+.07,HEM+.03) if not G.get('sari') else YH+.07
import scipy.sparse as sps
def soft_(A,t_,it):
    e=np.vstack([t_[:,[0,1]],t_[:,[1,2]],t_[:,[2,0]]]); M=sps.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(len(A),)*2).tocsr(); M=((M+M.T)>0).astype(float)+sps.eye(len(A)); M=sps.diags(1/np.asarray(M.sum(1)).ravel())@M
    for _ in range(it): A=M@A
    return A
# ------------------------------------------------ fit the anatomy to the outline
def rowfit(ids,lo_,hi_,ax,w,s1=.012,sm=3):
    """move a tube of vertices so its outline follows the target rows"""
    p=V[ids]; yy=np.arange(p[:,1].min(),p[:,1].max()+.006,.006); a=np.array([(lambda q:(p[q,ax].min(),p[q,ax].max()) if q.sum()>4 else (np.nan,)*2)(np.abs(p[:,1]-y)<s1) for y in yy]); ok=np.isfinite(a[:,0])
    if ok.sum()<4: return
    lo=g1(np.interp(yy,yy[ok],a[ok,0]),sm); hi=g1(np.interp(yy,yy[ok],a[ok,1]),sm); l_,h_=np.interp(p[:,1],yy,lo),np.interp(p[:,1],yy,hi); A_,B_=lo_(p[:,1]),hi_(p[:,1]); n=A_+(p[:,ax]-l_)/(h_-l_+1e-9)*(B_-A_); V[ids,ax]+=w*(n-V[ids,ax])
cols=np.arange(K['front'][0],K['front'][1]); mt=np.array([np.where(mk[:,c]>120)[0][0] if (mk[:,c]>120).any() else 9999 for c in cols],float); nohead=np.setdiff1d(bodyi,np.where(W[:,[3,4]].sum(1)>.25)[0])
xs=np.arange(-.26,.261,.01); mtop=np.array([V[q][:,1].max() if len(q:=nohead[np.abs(V[nohead][:,0]-x)<.012]) else np.nan for x in xs]); dlt=wy(np.interp(CX+xs/S,cols,mt))-mtop; dlt=(dlt+dlt[::-1])/2; use=(xs>.09)&(xs<max(.12,Jd['upper_arm_l'][0]+.02))&np.isfinite(dlt)
D_=np.interp(np.abs(V[:,0]),xs[use],np.clip(dlt[use],-.05,.05)); V[:,1]+=D_*ss(yarm-.02,ysh,V[:,1])*(1-W[:,[3,4]].sum(1))
tor=bodyi[(isarm[bodyi]<.35)&(W[bodyi][:,4]<.3)&(V[bodyi][:,1]>CROTCH*0+Jd['thigh_l'][1]-.12)]; dn=1-ss(yarm-.03,ysh-.005,V[tor][:,1])
rowfit(tor,lambda y:-wlm(y),lambda y:wrm(y),0,(1-ss(yarm-.02,yarm+.05,V[tor][:,1]))*(1-np.clip(isarm[tor]*2,0,1)))
rowfit(tor,zbm,zfm,2,np.clip(dn*1.0+.35*(1-dn),0,1)*(1-W[tor][:,3]))
VSKIN=V.copy()
for q,s_,sd in((al,'l',1),(ar_,'r',-1)):
    ye_=Jd['upper_arm_'+s_][1]+(Jd['hand_'+s_][1]-Jd['upper_arm_'+s_][1])*G['sl']; ids=bodyi[(q[bodyi]>.6)&(V[bodyi][:,1]>ye_-.03)]; ab=lambda y:np.sort(np.abs(np.stack([np.interp(px(y),AYo,AI),np.interp(px(y),AYo,AO)])-CX),0)*S
    x0=V[ids].copy(); w=(1-ss(yarm-.05,yarm+.03,V[ids][:,1])); mid=lambda y:ab(np.maximum(y,ye_+.03)).mean(0); hf_=lambda y:np.minimum((ab(np.maximum(y,ye_+.03))[1]-ab(np.maximum(y,ye_+.03))[0])/2*.93,np.interp(y,[ye_,ysh],[.054 if G.get('baggy') else .046 if G['sl']>.9 else .054,.064])); lo,hi=(lambda y:mid(y)-hf_(y)),(lambda y:mid(y)+hf_(y)); 
    if sd>0: rowfit(ids,lo,hi,0,w)
    else: rowfit(ids,lambda y:-hi(y),lambda y:-lo(y),0,w)
    jz=np.interp(V[ids][:,1],[Jd['hand_'+s_][1],Jd['lower_arm_'+s_][1],Jd['upper_arm_'+s_][1]],[Jd[n+s_][2] for n in('hand_','lower_arm_','upper_arm_')]); yy=V[ids][:,1]; half=hf_(yy); cur=np.array([np.ptp(x0[np.abs(x0[:,1]-y)<.012][:,2])/2 for y in yy]); V[ids,2]+=w*((V[ids,2]-jz)*(np.clip(half/np.maximum(cur,.01),.75,1.3)-1))
# legs: each follows its own half of the outline
def legrow(sd):
    o=[]
    for y in RY:
        r=FF[y,CX:] if sd>0 else FF[y,:CX+1][::-1]
        if y<CROTCH+3: o.append((0.,np.interp(y,TYo,WR if sd>0 else WL)*.97)); continue
        e=ext(r); o.append((e[0],e[1]) if e else (np.nan,)*2)
    a=np.array(o,float); a=np.stack([g1(fixnan(a[:,j]),4) for j in(0,1)],1)*S; y_=wy(RY)
    if not G.get('baggy'):
        hipw=np.interp(YH+.02,y_[::-1],a[::-1,1])*.93; ank=np.median(a[(y_>CUF_+.02)&(y_<CUF_+.10),1]); a[:,1]=np.minimum(a[:,1],ank+(hipw-ank)*np.clip((y_-CUF_)/(YH-CUF_),0,1)**1.15+.006); inn=a[:,1]-a[:,0]; a[:,0]=np.maximum(a[:,0],a[:,1]-np.interp(y_,[CUF_,.45,YH-.08],[.125,.150,.21] if I in(0,9) else [.098,.125,.19]))
    under=ss(HEM-.04,HEM+.05,y_) if I not in(0,9) else .55*ss(HEM-.02,HEM+.03,y_); a[:,1]*=1-.22*under; return a
CUF_=G.get('cuff',.06)*1.72
LROW={1:legrow(1),-1:legrow(-1)}; CUF=G.get('cuff',.06)*1.72
for q,sd in((ll,1),(lr,-1)):
    ids=bodyi[(q[bodyi]>.5)&(V[bodyi][:,1]>CUF-.02)&(V[bodyi][:,1]<Jd['thigh_l'][1]+.02)]; R_=LROW[sd]; f0=lambda y,j:np.interp(px(y),RY,R_[:,j]); w=ss(CUF-.02,CUF+.02,V[ids][:,1])
    if G.get('sari'): w=w*.0
    if sd>0: rowfit(ids,lambda y:f0(y,0),lambda y:f0(y,1),0,w)
    else: rowfit(ids,lambda y:-f0(y,1),lambda y:-f0(y,0),0,w)
    sh=lambda y:1-.20*(ss(HEM-.04,HEM+.05,y) if I not in(0,9) else .4*ss(HEM-.02,HEM+.03,y))-(.10 if not G.get('baggy') else 0); cz_=lambda y:(zbm(y)+zfm(y))/2*.8; hz=lambda y:np.minimum((zfm(y)-zbm(y))/2*sh(y),9 if G.get('baggy') else (f0(y,1)-f0(y,0))/2*1.12+.004); rowfit(ids,lambda y:cz_(y)-hz(y),lambda y:cz_(y)+hz(y),2,w*.9)
Vs=smooth(V,Tb,6); clothv=isarm<2; V=np.where((W[:,4]<.05)[:,None]&(W[:,[7,10,13,16]].sum(1)<.3)[:,None],Vs,V)
# ------------------------------------------------ head on the shoulders
h=np.load(f'/tmp/h/head{I}.npz'); hv,hid,hf,lm_=h['hv'],h['ids'],h['hf'],h['l']; Lx=im[TOP-10:TOP+int(.2*HH_),CX-90:CX+90]; lt=lms(cv2.resize(Lx,None,fx=4,fy=4,interpolation=3)); lt=lt/4+[CX-90,TOP-10,0]
hs=np.linalg.norm(lt[10,:2]-lt[152,:2])/np.linalg.norm(lm_[10,:2]-lm_[152,:2])*S*.98; oy=wy(lt[152,1])+lm_[152,1]*hs; noz=np.interp(lt[4,1],RY,dz[:,0]); ozz=noz-hv[hid][:,2].max()*hs; print(ID,'head scale %.5f top %.3f nose z %.3f crotch %.2f long %s hem %.2f waist %.2f'%(hs,hv[hid][:,1].max()*hs+oy,noz,wy(CROTCH),LONG,HEM,YW))
hw=hv*hs+[0,oy,ozz]; base=np.load(f'/tmp/h/base{I}.npy')[:,1]; nb0=base[W0[:,3]>.5].min(); wh=ss(nb0+.05,nb0+.75,base); Vh=V.copy(); Vh[hid]=V[hid]*(1-wh[hid,None])+hw[hid]*wh[hid,None]
nkr=h['nkw']*hs; yn=Jd['neck'][1]; ncz=(lambda q:(q[:,2].min()+q[:,2].max())/2)(Vh[hid][np.abs(Vh[hid][:,1]-yn-.02)<.015])
# ------------------------------------------------ pieces
A_=2048; Atl=np.zeros((A_,A_,3),'f4'); DN=np.zeros((A_,A_,4),'f4'); cov=np.zeros((A_,A_),bool); hgt=np.zeros((A_,A_),'f4'); VV=[];NN=[];UU=[];WW=[];TT=[];nv=0; LAST=[0,0]; rng=np.random.default_rng(I+1)
RC={'torso':(0,0,.5,.36),'skirt':(0,.365,.62,.36),'sl':(.5,0,.25,.30),'sr':(.75,0,.25,.30),'ll':(.64,.31,.18,.42),'lr':(.82,.31,.18,.42),'al':(0,.73,.25,.26),'ar':(.25,.73,.25,.26),'fl':(.5,.74,.2,.25),'fr':(.7,.74,.2,.25),'col':(.905,.74,.09,.12),'bead':(.905,.87,.09,.05),'vest':(.905,.93,.09,.05)}
pad=lambda r:(r[0]+.004,r[1]+.004,r[2]-.008,r[3]-.008)
def emit(p,Aw,uv,ti,n):
    global nv
    VV.append(p);NN.append(n);UU.append(uv);WW.append(Aw);TT.append(ti+nv); nv+=len(p); tid,bc=raster(np.column_stack([uv*A_-.5,np.zeros(len(uv))]),ti,A_,A_); m=tid>=0; c=ti[tid[m]]; b=bc[m][...,None]; LAST[:]=[c,bc[m]]; return m,(p[c]*b).sum(1),(n[c]*b).sum(1)
def put_(m,c,rough,hh=0): Atl[m]=c; DN[m,2]=rough; cov[m]=1; hgt[m]=hh
def ph(x,y,back):
    u=np.where(back,(512+(CX-x)*SC+1024),(512+(x-CX)*SC)); v_=4+(y-TOP)*SC; return np.concatenate([cv2.remap(PHOTO,u[i:i+30000].astype('f4')[None],v_[i:i+30000].astype('f4')[None],cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)[0] for i in range(0,len(u),30000)]).astype('f4')
def look(po,no,lo,hi,c0=0,ymin=-9,ymax=9,sgn=1.,inset=.95,rnd=False):
    """sheet colour on a tube: straight in front and behind, mirrored round the sides so nothing smears"""
    c=(lo+hi)/2; hwd=(hi-lo)/2
    if rnd: zf,zb=zfm(po[:,1]),zbm(po[:,1]); no=np.stack([(po[:,0]-c)/np.maximum(hwd,.02),no[:,1]*0,(po[:,2]-(zf+zb)/2)/np.maximum((zf-zb)/2,.02)],1); no=no/(np.linalg.norm(no,axis=1,keepdims=True)+1e-9)
    a=np.arctan2(no[:,0],np.abs(no[:,2])); lim=1.0; fo=np.where(np.abs(a)>lim,np.sign(a)*(2*lim-np.abs(a)),a); u=np.sin(fo); xr=(po[:,0]-c0-c)/np.maximum(hwd,.005); k=ss(.72,.92,np.abs(xr)); u=(1-k)*np.clip(xr,-1,1)+k*u; X=c+u*hwd*inset; Y=px(np.clip(po[:,1],ymin,ymax)); w=ss(-.25,.25,no[:,2])[:,None]; X=X*sgn/S+CX; return ph(X,Y,np.zeros(len(X),bool))*w+ph(X,Y,np.ones(len(X),bool))*(1-w)
from scipy.ndimage import map_coordinates as mc
vol=nd.gaussian_filter(rng.standard_normal((48,48,48)),1.,mode='wrap'); vol/=vol.std()
noise=lambda p,f_,o=0:np.concatenate([mc(vol,((q*f_+o)%48).T,order=1,mode='grid-wrap') for q in np.array_split(p,max(1,len(p)//200000))]); crease=lambda p,f_,o:1-np.sqrt(noise(p,f_,o)**2+.02)
import scipy.sparse as sps
def soft(A,t_,it):
    e=np.vstack([t_[:,[0,1]],t_[:,[1,2]],t_[:,[2,0]]]); M=sps.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(len(A),)*2).tocsr(); M=((M+M.T)>0).astype(float)+sps.eye(len(A)); M=sps.diags(1/np.asarray(M.sum(1)).ravel())@M
    for _ in range(it): A=M@A
    return A
def refine(p,A,t):
    e=np.sort(np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1); u,inv=np.unique(e,axis=0,return_inverse=True); inv=inv.ravel(); n_=len(t); m=len(p)+inv; a,b_,c_=m[:n_],m[n_:2*n_],m[2*n_:]; return np.vstack([p,(p[u[:,0]]+p[u[:,1]])/2]),np.vstack([A,(A[u[:,0]]+A[u[:,1]])/2]),np.vstack([np.column_stack(q) for q in((t[:,0],a,c_),(a,t[:,1],b_),(c_,b_,t[:,2]),(a,b_,c_))])
def cyl(p,t,cen,rect,ax=(0,2),yax=1):
    ce=cen(p[:,yax]); a=np.arctan2(p[:,ax[0]]-ce[:,0],p[:,ax[1]]-ce[:,1])/(2*np.pi)+.5; yy=p[:,yax]; q_=np.unique(t); vv=(yy[q_].max()-yy)/(np.ptp(yy[q_])+1e-9); ua=a[t]; wrap=np.ptp(ua,1)>.5; ua=np.where(wrap[:,None]&(ua<.5),ua+1,ua); k=np.column_stack([t.reshape(-1),(ua.reshape(-1)>1).astype(int)]); u,ix,inv=np.unique(k,axis=0,return_index=True,return_inverse=True); q=np.stack([ua,vv[t]],-1).reshape(-1,2)[ix]; r0=pad(rect); return u[:,0],inv.reshape(-1,3),np.column_stack([r0[0]+q[:,0]/1.2*r0[2],r0[1]+q[:,1]*r0[3]])
def cen_(p,n=20,yax=1,ax=(0,2)):
    e=np.linspace(p[:,yax].min(),p[:,yax].max(),n+1); m=(e[1:]+e[:-1])/2; c=np.array([(lambda q:(q.min(0)+q.max(0))[list(ax)]/2 if len(q)>3 else np.full(2,np.nan))(p[(p[:,yax]>=e[i]-.01)&(p[:,yax]<=e[i+1]+.01)]) for i in range(n)])
    for j in(0,1): ok=np.isfinite(c[:,j]); c[:,j]=g1(np.interp(m,m[ok],c[ok,j]),1.5)
    return lambda y:np.column_stack([np.interp(y,m,c[:,0]),np.interp(y,m,c[:,1])])
idx=lambda *n:[BN.index(x) for x in n]
def rimlip(p,A,t,at,d=.010,up=0.):
    """fold a cut edge inwards so cloth has thickness"""
    E=np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]); key=set(map(tuple,E)); ed=np.array([e for e in key if (e[1],e[0]) not in key]); ed=ed[at(p[ed]).all(1)]
    if not len(ed): return p,A,t
    n_=normals(p,t); u=np.unique(ed); m=-np.ones(len(p),int); m[u]=len(p)+np.arange(len(u)); dn_=n_[u]*1.; dn_[:,1]=0; dn_/=np.linalg.norm(dn_,axis=1,keepdims=True)+1e-9; q=p[u]-dn_*d; q[:,1]+=up; return np.vstack([p,q]),np.vstack([A,A[u]]),np.vstack([t]+[np.array([(b,a,m[a]),(b,m[a],m[b])]) for a,b in ed])
CLROUGH=.82 if not G.get('suit') else .74
def relief(c): return None
# ---- upper garment: one skin over chest and sleeves
SLE={s_:Jd['upper_arm_'+s_][1]+(Jd['hand_'+s_][1]-Jd['upper_arm_'+s_][1])*G['sl'] for s_ in 'lr'}
def sheet(P,aw,y0,y1,sy=.045,sa=22.):
    q=(aw<.45)&(P[:,1]>y0-.12)&(P[:,1]<y1+.06)&(W[:,4]<.1); yy=np.arange(y0-.12,y1+.07,.01); zc=(np.interp(yy,wy(RY)[::-1],(dz[::-1,0]+dz[::-1,1])/2)); zc=g1(zc,6); zq=lambda y:np.interp(y,yy,zc); th=lambda P:np.arctan2(P[:,0],P[:,2]-zq(P[:,1])); rr=lambda P:np.hypot(P[:,0],P[:,2]-zq(P[:,1])); nb=72; ai=(th(P[q])/(2*np.pi)+.5)*nb; yi=(P[q][:,1]-yy[0])/.01; H=np.zeros((len(yy),nb)); C=H.copy()
    np.add.at(H,(np.clip(yi.astype(int),0,len(yy)-1),ai.astype(int)%nb),rr(P[q])); np.add.at(C,(np.clip(yi.astype(int),0,len(yy)-1),ai.astype(int)%nb),1); one=(C>0).astype(float); M=np.where(C>0,H/np.maximum(C,1),0); f_=lambda a:nd.gaussian_filter1d(nd.gaussian_filter1d(a,sy/.01,0,mode='nearest'),sa/5,1,mode='wrap'); G_=f_(M)/np.maximum(f_(one),1e-6)
    k=(aw<.5)&(P[:,1]>y0-.06)&(P[:,1]<y1); G2=np.hstack([G_[:,-1:],G_,G_[:,:1]]); t=th(P); new=nd.map_coordinates(G2,[(P[:,1]-yy[0])/.01,(t/(2*np.pi)+.5)*nb+.5],order=1,mode='nearest'); w=k*ss(y0-.06,y0,P[:,1])*(1-ss(y1-.07,y1,P[:,1]))*(1-ss(.08,.42,aw)); R0=rr(P); Rn=R0*(1-w)+new*w; o=P.copy(); o[:,0]=np.sin(t)*Rn; o[:,2]=zq(P[:,1])+np.cos(t)*Rn; return np.where((w>0)[:,None],o,P)
V=sheet(V,isarm,YW-.02,ysh+.01)
yy_=np.linspace(.92,1.22,30); print('BELLY "%s": Vector4(%.3f, %.3f, %.3f, %.3f)'%(ID,max(wlm(yy_).max(),wrm(yy_).max()),zfm(yy_).max()-Jd['chest'][2],zbm(yy_).min()-Jd['chest'][2],Jd['chest'][1]))
nrm=normals(V,Tb); isT=isarm<.5; oft=.006+.004*ss(YW+.2,YW,V[:,1]); vest=G.get('vest') is not None; oft=oft+(.009*ss(.55,.30,isarm)*(1 if vest and I!=7 else 0))+(.004 if I in(7,9) else 0)
Vg=V+nrm*oft[:,None]; ny=yn+(-.004 if not(G.get('sari') and I!=7) else -.012); nr=nkr+.012
def neckd(p): # distance outside the neck opening, lower in front
    fr_=ss(-.04,.06,p[:,2]-ncz); lowy=ny+.022-.030*fr_*(1 if G.get('band') or G.get('scarf') or I==5 else 1.7); return np.maximum(np.hypot(p[:,0]/1.0,(p[:,2]-ncz)*.95)-nr,lowy-p[:,1])
Fs=[np.where(isarm>.5,Vg[:,1]-np.where(V[:,0]>0,SLE['l'],SLE['r']),Vg[:,1]-YW),neckd(Vg)]
T0=Tb[(W[Tb][:,:,4].max(1)<.5)&(isleg[Tb].max(1)<.95)]; p,A,t,_=clip(Vg,np.column_stack([W]+Fs),T0,Fs[0]); p,A,t,_=clip(p,A,t,A[:,18]); A=A[:,:17]
# weights: waist belongs to hips and spine, soft shoulders
A[:,0]+=A[:,idx('thigh_l','thigh_r')].sum(1); A[:,idx('thigh_l','thigh_r')]=0; A=soft(A,t,6); p0=p.copy()
p,A,t=rimlip(p,A,t,lambda q:(np.abs(q[...,1]-SLE['l'])<.02)&(np.abs(q[...,0])>.12),.008,.004); p,A,t=refine(p,A,t); A/=A.sum(1,keepdims=True)
armk=A[:,idx('upper_arm_l','lower_arm_l','upper_arm_r','lower_arm_r','hand_l','hand_r')].sum(1); n=normals(p,t); q_=p+np.stack([noise(p,[8,8,8],o) for o in(7,19,31)],1)*.016
jnt=np.exp(-((p[:,1]-Jd['lower_arm_l'][1])/.07)**2); fo=np.where(armk>.5,crease(q_,[10,44,10],11)*.0075*(.35+.65*jnt),crease(np.column_stack([q_[:,0],q_[:,1]-np.abs(q_[:,0])*.7,q_[:,2]]),[9,22,9],5)*.0038)*(1-.5*G.get('stiff',0)); p=p+n*(fo-fo.mean())[:,None]; n=normals(p,t)
k=armk[t].mean(1)>.5; sx=p[t][:,:,0].mean(1); TOPR=p.copy(); from scipy.spatial import cKDTree as KDT; KD=KDT(p[armk<.4]); TN=n[armk<.4]
def sew(t_): u=np.unique(t_); m=-np.ones(len(p),int); m[u]=np.arange(len(u)); return u,m[t_]
TOPL=lambda x:wy(np.interp(CX+x/S,cols,nd.maximum_filter1d(mt,7)))
SLC=None
if vest and I!=7:
    yy_=np.linspace(SLE['l']+.05,SLE['l']+.14,60); SLC=np.median(ph(CX+SG*(np.abs(np.interp(px(yy_),AYo,AI)-CX)+np.abs(np.interp(px(yy_),AYo,AO)-CX))/2,px(yy_),np.zeros(60,bool)),0); print(ID,'sleeve',SLC)
def cloth(c,po,rough=None,kind=0):
    weave=np.sin(po[:,0]*2600)*np.sin(po[:,1]*2600); return c*(1+.025*weave)[:,None],.00008*weave
for sel,rc in((~k,'torso'),(k&(sx>0),'sl'),(k&(sx<0),'sr')):
    tt_=t[sel]; ix,ti,uv=cyl(p,tt_,cen_(p[np.unique(tt_)]),RC[rc]); m,po,no=emit(p[ix],A[ix],uv,ti,n[ix])
    if rc=='torso':
        b_=ss(yarm-.04,yarm+.03,po[:,1]); c=look(po,no,-(wlm(po[:,1])*(1-b_)+.25*b_),wrm(po[:,1])*(1-b_)+.25*b_,ymax=np.minimum(wy(CHIN)-.012,np.where(np.abs(po[:,0])>.075,np.minimum(TOPL(po[:,0]),TOPL(-po[:,0]))-.022,9)),inset=.95+.05*b_,rnd=True); ak=(armk[ix][LAST[0]]*LAST[1]).sum(1)
        if vest or I==5:
            side_=(np.abs(po[:,0])>.095)&(po[:,1]>YW-.05); mc_=np.median(c[side_&(ak<.05)&(np.abs(no[:,2])>.5)],0); far=ss(38,62,np.linalg.norm(c-mc_,axis=1))*side_*(1-((np.abs(po[:,0])<.14)&(po[:,0]>0)&(I==2)&(np.abs(po[:,1]-1.24)<.05))); c=c*(1-far[:,None])+(mc_*(1+.03*noise(po,[90,240,90],6))[:,None])*far[:,None]
        for sd in(1,-1):
            z_=(ak>.12)&(po[:,0]*sd>0); q=po[z_]*[sd,1,1]; b_=np.sort(np.abs(np.stack([np.interp(px(q[:,1]),AYo,AI),np.interp(px(q[:,1]),AYo,AO)])-CX),0)*S; cs=look(q,no[z_]*[sd,1,1],b_[0],b_[1],ymax=ysh-.05,sgn=SG,inset=.82); cs=np.tile(SLC,(len(q),1)) if SLC is not None else cs; wb=ss(.27,.30,ak[z_])[:,None] if vest and I!=7 else ss(.16,.46,ak[z_])[:,None]; c[z_]=c[z_]*(1-wb)+cs*wb
    else:
        sd=1 if rc=='sl' else -1; b_=np.sort(np.abs(np.stack([np.interp(px(po[:,1]),AYo,AI),np.interp(px(po[:,1]),AYo,AO)])-CX),0)*S; q=po*[sd,1,1]; nq=no*[sd,1,1]; yt=ysh-.05; c=look(q,nq,b_[0],b_[1],ymin=SLE['l']+.012 if G['sl']>.9 else SLE['l'],ymax=yt,sgn=SG,inset=.82)
        if SLC is not None: w_=ss(ysh-.20,ysh-.10,po[:,1])[:,None]; c=c*(1-w_)+SLC*w_
    c,hh=cloth(c,po); put_(m,c,CLROUGH,hh)
# ---- lower drape: jacket / kurta / sari skirt, ring by ring from the outline
def drape(y0,y1,rc,off,seg,rows,flare,amp,cont=None):
    ys_=np.r_[np.linspace(y0+.05,y0,4)[:-1],np.linspace(y0,y1,rows)]; P_=[];N_=len(ys_); th=np.linspace(-np.pi,np.pi,seg+1); phs=rng.uniform(0,6.28,6)
    if cont is not None:
        q=cont[(np.abs(cont[:,1]-y0)<.02)&(armk<.4)]; cz=(q[:,2].min()+q[:,2].max())/2; a=np.arctan2(q[:,0],q[:,2]-cz); r=np.hypot(q[:,0],q[:,2]-cz); r0=np.array([(lambda z:np.median(r[z]) if z.any() else np.nan)(np.abs((a-x+np.pi)%(2*np.pi)-np.pi)<.10) for x in th]); r0=nd.gaussian_filter1d(fixnan(r0),1.5,mode='wrap')
    for y in ys_:
        yy=max(y,y1); w_l,w_r=wlm(yy)+off,wrm(yy)+off; zf,zb=zfm(yy)+off,zbm(yy)-off
        if I in(1,8,7) : zf,zb=max(zf,.10),min(zb,-.10)
        c_,s_=np.cos(th),np.sin(th); e=2/2.25; x=np.sign(s_)*np.abs(s_)**e*np.where(s_>0,w_r,w_l); z=(zf+zb)/2+np.sign(c_)*np.abs(c_)**e*(zf-zb)/2; u=np.clip((y0-y)/max(.05,y0-y1),0,1)
        if cont is not None: k_=np.clip((y0-y)/.10,0,1); k_=k_*k_*(3-2*k_); x=(np.sin(th)*r0+(np.sin(th)*off))*(1-k_)+x*k_; z=(cz+np.cos(th)*(r0+off))*(1-k_)+z*k_
        fw=sum(np.sin(th*n_+phs[i]+.9*np.sin(y*7+phs[i]))*w for i,(n_,w) in enumerate(((7,.5),(13,.8),(21,.6),(34,.3)))); d=amp*(.12+.88*u)*fw+flare*u; nx,nz=np.sin(th),np.cos(th); q=np.stack([x+nx*d,np.full(seg+1,y),z+nz*d],1); q[-1]=q[0]
        if y>y0: q[:,[0,2]]=(q[:,[0,2]]-[0,(zf+zb)/2])*(1-.10*(y-y0)/.05)+[0,(zf+zb)/2]
        P_.append(q)
    q=P_[-1].copy(); q[:,[0,2]]*=.95; q[:,1]+=.012; P_.append(q); P_=np.array(P_); R_=len(P_); p=P_.reshape(-1,3); r0_=pad(RC[rc]); vv=np.r_[(ys_[0]-ys_)/(ys_[0]-y1)*.985,1]; uv=np.stack([np.tile(r0_[0]+(th/2/np.pi+.5)*r0_[2],R_),np.repeat(r0_[1]+vv*r0_[3],seg+1)],1); ti=np.array([q for i in range(R_-1) for j in range(seg) for a_ in[i*(seg+1)+j] for q in((a_,a_+seg+1,a_+1),(a_+1,a_+seg+1,a_+seg+2))])
    x,y=p[:,0],p[:,1]; Aw=np.zeros((len(p),17)); ykn=Jd['shin_l'][1]; lw=Jd['thigh_l'][0]*(2.3 if G.get('sari') else 1.5); r=ss(-lw,lw,x); d=YH+.03-y; a=.90*ss(0,.24,d); k_=ss(ykn+.10,ykn-.14,y)*.78; sp_=ss(YH+.02,YH+.11,y); Aw[:,0]=(1-a)*(1-sp_); Aw[:,1]=(1-a)*sp_; Aw[:,idx('thigh_l')[0]]=a*r*(1-k_); Aw[:,idx('thigh_r')[0]]=a*(1-r)*(1-k_); Aw[:,idx('shin_l')[0]]=a*r*k_; Aw[:,idx('shin_r')[0]]=a*(1-r)*k_
    n_=normals(p,ti); s0=np.arange(R_)*(seg+1); av=n_[s0]+n_[s0+seg]; av/=np.linalg.norm(av,axis=1,keepdims=True)+1e-9; n_[s0]=av; n_[s0+seg]=av; return p,Aw,uv,ti,n_
ONEP=I in(2,4) # the vest ends higher than the shirt under it
def dress(y0,y1,rc,off,flare,amp,cont,ylo,yhi,seg=96,rows=54):
    p,Aw,uv,ti,n_=drape(y0,y1,rc,off,seg,rows,flare,amp,cont); _,jn=KD.query(p); wk=ss(y0-.09,y0-.01,p[:,1])[:,None]*(rc!='skirt' or not vest); n_=n_*(1-wk)+TN[jn]*wk; m,po,no=emit(p,Aw,uv,ti,n_); c=look(po,no,-wlm(po[:,1]),wrm(po[:,1]),ymin=ylo,ymax=yhi,rnd=True); c,hh=cloth(c,po); hh=hh+.0012*np.exp(-((po[:,1]-y1-.022)/.0025)**2)*-1; put_(m,c,CLROUGH,hh); return p
if vest:
    RC['skirt'],RC['vestd']=(0,.365,.62,.23),(0,.60,.62,.125); vh=frac(G['vest']); dress(YW,vh,'vestd',.004 if I!=7 else .006,.004,.0012,TOPR,vh+.008,9,96,16); dress(YW,HEM,'skirt',-.008,.010 if I!=7 else .02,.0055 if I!=7 else .009,TOPR,HEM+.006,vh-.012 if I!=7 else vh-.02)
else: dress(YW,HEM,'skirt',.0 if not G.get('suit') else .002,{0:-.012,5:.012,6:.012,9:.004}.get(I,.02),{0:.0012,9:.0010}.get(I,.0075 if G.get('sari') else .0055),TOPR,HEM+.008,9,96,24 if HEM>.7 else 60)
# ---- trousers, churidar, dhoti legs
q_leg=lambda s_:ll if s_=='l' else lr
VF_=V.copy()
if G['foot']=='sandal':
    for s_ in 'lr':
        q=q_leg(s_); ids=bodyi[(q[bodyi]>.5)&(V[bodyi][:,1]<CUF+.12)]; lo=V[ids[W[ids][:,BN.index('foot_'+s_)]>.5]][:,1].min(); VF_[ids,1]+=(.018-lo)*ss(CUF+.10,CUF-.02,V[ids][:,1])
CTR=CUF if G['foot']=='sandal' and I not in(0,) else .045
if not G.get('sari'):
    for s_,rc,sd in(('l','ll',1),('r','lr',-1)):
        ns,nr_=90,56; R_=LROW[sd]; yT_=min(YW+.02,HEM+.17); ys_=np.linspace(yT_,CTR,ns); yc=np.maximum(ys_,CUF+.01); a0=g1(np.interp(px(yc),RY,R_[:,0]),5); a1=g1(np.interp(px(yc),RY,R_[:,1]),5); hipo=ss(HEM-.02,HEM+.06,ys_); a1=a1-.012*hipo; a0=np.where(ys_>YH-.10,np.minimum(a0,.012),a0); a0=g1(a0,4)
        jz=np.interp(ys_,[Jd['foot_'+s_][1],Jd['shin_'+s_][1],Jd['thigh_'+s_][1]],[Jd[n_+s_][2] for n_ in('foot_','shin_','thigh_')]); hx=(a1-a0)/2; cxl=(a1+a0)/2; hz=np.minimum(hx*1.18+.004,.115) if not G.get('baggy') else np.clip((zfm(yc)-zbm(yc))/2*.86,hx*.9,.15); hz=g1(np.where(ys_>HEM,np.minimum(hz,(zfm(yc)-zbm(yc))/2*.66),hz),4); cz_=jz+.35*((zfm(yc)+zbm(yc))/2-jz)*ss(.3,.9,ys_)-.004
        aq=VF_[bodyi[(q_leg(s_)[bodyi]>.5)&(np.abs(VF_[bodyi][:,1]-max(CTR,.07)-.012)<.02)]]; ac_=(aq.min(0)+aq.max(0))/2; ah=np.ptp(aq,0)/2; wa=ss(CTR+.20,CTR+.02,ys_); d0=(abs(ac_[0])-cxl)*wa; cxl=cxl+d0; a0=a0+d0; a1=a1+d0; cz_=cz_*(1-wa)+ac_[2]*wa; hx=np.maximum(hx,(ah[0]+.008)*wa); hz=np.maximum(hz,(ah[2]+.008)*wa)
        th=np.linspace(-np.pi,np.pi,nr_+1); e=2/2.2; ct,st_=np.cos(th),np.sin(th); X=cxl[:,None]+hx[:,None]*np.sign(st_)*np.abs(st_)**e; Z=cz_[:,None]+hz[:,None]*np.sign(ct)*np.abs(ct)**e; P_=np.stack([X,np.repeat(ys_[:,None],nr_+1,1),Z],-1); inn=P_[-1].copy(); inn[:,0]=(inn[:,0]-cxl[-1])*.9+cxl[-1]; inn[:,2]=(inn[:,2]-cz_[-1])*.9+cz_[-1]; inn[:,1]+=.014; P_=np.vstack([P_,inn[None]]); p=P_.reshape(-1,3); p[:,0]*=sd; R=len(P_)
        ti=np.array([q for i in range(R-1) for j in range(nr_) for a_ in[i*(nr_+1)+j] for q in((a_,a_+nr_+1,a_+1),(a_+1,a_+nr_+1,a_+nr_+2))]); ti=ti if sd>0 else ti[:,::-1]; n=normals(p,ti); q_=p+np.stack([noise(p,[8,8,8],o) for o in(7,19,31)],1)*.018; kn=np.exp(-((p[:,1]-Jd['shin_l'][1])/.07)**2); an=np.exp(-((p[:,1]-CTR-.05)/.06)**2); bg=1.35 if G.get('baggy') else .8
        fo=crease(q_,[10,38,10],11)*.0065*np.maximum(kn*.7,an*(1.3 if I in(2,4) else .7))+crease(np.column_stack([q_[:,0],q_[:,1]*.30,q_[:,2]]),[24,24,24],3)*.0045*bg; p=p+n*((fo-fo.mean())*ss(CTR,CTR+.014,p[:,1]))[:,None]
        if I in(0,9): p[:,2]+=.006*np.exp(-((np.abs(np.tile(th,R)))/.10)**2) # pressed crease
        j0=np.arange(R)*(nr_+1); p[j0+nr_]=p[j0]; n=normals(p,ti); av=n[j0]+n[j0+nr_]; av/=np.linalg.norm(av,axis=1,keepdims=True)+1e-9; n[j0]=n[j0+nr_]=av
        Aw=np.zeros((len(p),17)); y=p[:,1]; hj=Jd['thigh_l'][1]; ky=Jd['shin_l'][1]; up=ss(hj-.07,hj+.07,y); k_=ss(ky+.055,ky-.055,y); fo_=ss(.075,.03,y)*.35; Aw[:,0]=up; Aw[:,BN.index('thigh_'+s_)]=(1-up)*(1-k_); Aw[:,BN.index('shin_'+s_)]=(1-up)*k_*(1-fo_); Aw[:,BN.index('foot_'+s_)]=(1-up)*k_*fo_
        r0=pad(RC[rc]); uv=np.column_stack([r0[0]+np.tile(np.linspace(0,1,nr_+1),R)*r0[2],r0[1]+np.repeat(np.linspace(0,1,R),nr_+1)*r0[3]]); m,po,no=emit(p,Aw,uv,ti,n); lo,hi=np.interp(-po[:,1],-ys_,a0),np.interp(-po[:,1],-ys_,a1); q=po*[sd,1,1]; c=look(q,no*[sd,1,1],lo,hi,ymin=CUF+(.045 if I in(0,9) else .012),ymax=max(min(HEM-.016,.9),CUF+.06),sgn=SG*0+1. if sd>0 else -1.,inset=.86); c,hh=cloth(c,po); hh=hh-.0012*np.exp(-((po[:,1]-CTR-.022)/.0025)**2); put_(m,c,CLROUGH,hh)
# ---- skin: arms and feet
SK=h['skt'].astype(float); uvt=lambda sel:vt[tris(ftx[sel])]
def skinpiece(sel,rc,Vsk,Aw,paint):
    tt_=tris(f[sel]); uc=uvt(sel); a0,a1=uc.reshape(-1,2).min(0),np.ptp(uc.reshape(-1,2),0); kk=np.column_stack([tt_.reshape(-1),np.round(uc.reshape(-1,2)*1e5).astype(int)]); _,i0,ti=np.unique(kk,axis=0,return_index=True,return_inverse=True); ix=tt_.reshape(-1)[i0]; uv=(uc.reshape(-1,2)[i0]-a0)/a1; r0=pad(RC[rc]); uv=np.column_stack([r0[0]+uv[:,0]*r0[2],r0[1]+(1-uv[:,1])*r0[3]]); n=normals(Vsk,Tb); m,po,no=emit(Vsk[ix],Aw[ix],uv,ti.reshape(-1,3),n[ix]); paint(m,po,no)
VA=VSKIN.copy()
for s_,rc in(('l','al'),('r','ar')):
    q=armw(s_); sel=np.where((g=='body')&(q[f].min(1)>.5)&(V[f][:,:,1].max(1)<SLE[s_]+.035))[0]; hy=Jd['hand_'+s_][1]
    def pa(m,po,no):
        kn=ss(hy-.045,hy-.09,po[:,1])[:,None]; c=SK*(1-.10*kn*[1.2,1.1,.5])*(1+.03*noise(po,[60,60,60],3))[:,None]; hh=noise(po,[260,260,260])*.00005
        if I in(1,7,8): bang=np.exp(-((po[:,1]-hy-.035)/.004)**4); c=c*(1-bang[:,None])+np.array([70,150,205.])*bang[:,None]; hh=hh+bang*.0015
        put_(m,c,.55,hh)
    skinpiece(sel,rc,VA,W,pa)
if G['foot']=='sandal':
    Vf=V.copy()
    for s_,q in(('l',ll),('r',lr)):
        fm_=W[:,BN.index('foot_'+s_)]; ids=bodyi[(q[bodyi]>.5)&(V[bodyi][:,1]<CUF+.12)]; lo=V[ids[fm_[ids]>.5]][:,1].min(); Vf[ids,1]+=(.018-lo)*ss(CUF+.10,CUF-.02,V[ids][:,1])
    for s_,rc,q in(('l','fl',ll),('r','fr',lr)):
        top_=bodyi[(q[bodyi]>.5)&(np.abs(Vf[bodyi][:,1]-CTR)<.02)]; tc_=(Vf[top_].min(0)+Vf[top_].max(0))/2; al_=bodyi[(q[bodyi]>.5)&(Vf[bodyi][:,1]>CTR-.05)]; ws_=.30*ss(CTR-.05,CTR+.01,Vf[al_][:,1])[:,None]; Vf[al_]=Vf[al_]*(1-ws_*[1,0,1])+tc_*(ws_*[1,0,1])
        ids=bodyi[(q[bodyi]>.5)&(Vf[bodyi][:,1]<.06)]; fp=Vf[ids]; z0,z1=fp[:,2].min(),fp[:,2].max(); L_=z1-z0; sel=np.where((g=='body')&(q[f].min(1)>.5)&(Vf[f][:,:,1].max(1)<CTR+.045 if CTR>.06 else Vf[f][:,:,1].max(1)<.10))[0]
        def pa(m,po,no):
            u=(po[:,2]-z0)/L_; c=SK*(1+.04*noise(po,[50,50,50],3))[:,None]; st=np.maximum.reduce([ss(.060,.052,np.abs(u-.69)),ss(.060,.052,np.abs(u-.45-.35*(po[:,1]-.06))),ss(.011,.009,np.abs(po[:,1]-.062-.05*u))*(u<.45)])*(po[:,1]>.026)*(po[:,1]<.105); lea=np.array([38,58,92.])*(1+.12*noise(po,[160,160,160],8))[:,None]; c=c*(1-st[:,None])+lea*st[:,None]; put_(m,c,.55+.0*st,st*.004+noise(po,[260,260,260])*.00005)
        skinpiece(sel,rc,Vf,W,pa)
        # sole that follows the foot outline
        c0=np.array([fp[:,0].mean(),fp[:,2].mean()]); a=np.arctan2(fp[:,0]-c0[0],fp[:,2]-c0[1]); r=np.hypot(fp[:,0]-c0[0],fp[:,2]-c0[1]); th=np.linspace(-np.pi,np.pi,41); rr=nd.gaussian_filter1d(np.array([r[np.abs((a-x+np.pi)%(2*np.pi)-np.pi)<.16].max() if (np.abs((a-x+np.pi)%(2*np.pi)-np.pi)<.16).any() else np.nan for x in th]),1,mode='wrap'); rr=fixnan(rr)+.007; ring=lambda y,k_:np.stack([c0[0]+np.sin(th)*rr*k_,np.full(41,y),c0[1]+np.cos(th)*rr*k_],1); p=np.vstack([ring(.022,.02),ring(.022,.97),ring(.019,1),ring(.003,1),ring(0,.97),ring(0,.02)]); ti=np.array([z for i in range(5) for j in range(40) for a_ in[i*41+j] for z in((a_,a_+41,a_+1),(a_+1,a_+41,a_+42))]); Aw=np.zeros((len(p),17)); Aw[:,BN.index('foot_'+s_)]=1; r0=pad(RC['vest']); uv=np.column_stack([r0[0]+np.tile(np.linspace(0,1,41),6)*r0[2],r0[1]+np.repeat(np.linspace(0,1,6),41)*r0[3]]); m,po,no=emit(p,Aw,uv,ti,normals(p,ti)); put_(m,np.array([30,44,70.])*(1+.1*noise(po,[120,120,120],2))[:,None],.8)
else:
    for s_,rc,sd in(('l','fl',1),('r','fr',-1)):
        J_f=Jd['foot_'+s_]; ns,nr_=26,28; sp=[];Lz=.262 if I!=9 else .285; k_=.88 if I in(1,7) else 1.
        for i in range(ns+1):
            u=i/ns; z=-.072+Lz*u; e=max(0.,1-(2*u-1)**8)**.42; hwd=np.interp(u,[0,.12,.3,.5,.7,.86,1],[.032,.040,.041,.045,.050,.044,.026])*(.35+.65*e)*k_; ht=np.interp(u,[0,.08,.2,.34,.48,.66,.85,1],[.080,.100,.108,.104,.084,.066,.054,.034])
            for j in range(nr_+1): a=2*np.pi*(j%nr_)/nr_; ca,sa=np.cos(a),np.sin(a); X=np.sign(ca)*abs(ca)**.72*hwd; Y=ht*.5+np.sign(sa)*abs(sa)**.60*ht*.5; X*=1-.38*max(0,(Y/ht-.35))**1.3*(1.0 if u>.25 else .7); X*=1.07 if Y<.020 else 1; tt=sd*.22; sp.append([J_f[0]+X*np.cos(tt)+z*np.sin(tt),Y,J_f[2]+z*np.cos(tt)-X*np.sin(tt)])
        p=np.array(sp); ti=np.array([z for i in range(ns) for j in range(nr_) for a_ in[i*(nr_+1)+j] for z in((a_,a_+1,a_+nr_+1),(a_+nr_+1,a_+1,a_+nr_+2))]); cp_=[(i0,i0+j+1,i0+j) if i0==0 else (i0,i0+j,i0+j+1) for i0 in(0,ns*(nr_+1)) for j in range(1,nr_-1)]; ti=np.vstack([ti,cp_]); nn=normals(p,ti)
        if (nn*(p-p.mean(0))).sum()<0: ti=ti[:,::-1]; nn=-nn
        Aw=np.zeros((len(p),17)); Aw[:,BN.index('foot_'+s_)]=1; r0=pad(RC[rc]); uv=np.column_stack([r0[0]+np.tile(np.linspace(0,1,nr_+1),ns+1)*r0[2],r0[1]+np.repeat(np.linspace(0,1,ns+1),nr_+1)*r0[3]]); m,po,no=emit(p,Aw,uv,ti,nn); sole=ss(.020,.017,po[:,1])[:,None]; q=(po[:,2]-J_f[2]); lace=(np.abs(q-.075)<.045)&(no[:,1]>.55)&(np.sin(q*330)>.3)&(I!=7); c=np.array(G['shoe'],float)*(1+.06*noise(po,[120,120,120],2))[:,None]*(1-.25*lace[:,None]); c=c*(1-sole)+(np.array([205,206,208.]) if I==1 else np.array([26,26,28.]))*sole; put_(m,c,np.full(len(po),.42),lace*.0015+sole[:,0]*.0015)
RC['thr']=(.905,.985,.09,.012)
# throat: skin under collar and head
prs=[(nkr*.93,yn+.055),(nkr*.97,yn+.02),(nkr+.002,yn-.01),(nkr+.004,yn-.03),(nkr+.002,yn-.05)]
def pt(m,po,no): put_(m,SK*(1+.03*noise(po,[60,60,60],3))[:,None],.55)
# ---- neck wear
def ringpiece(prof,wfn,rc,paint,n_=56,front=0.,gap=0.):
    a=np.linspace(-np.pi+gap,np.pi-gap,n_+1); P_=[]
    for r,y,dz_ in prof: fr_=(np.cos(a)+1)/2; P_.append(np.stack([np.sin(a)*r,y-front*fr_**1.5,ncz+np.cos(a)*r*1.02+dz_],1))
    P_=np.array(P_); R_=len(P_); p=P_.reshape(-1,3); r0=pad(RC[rc]); uv=np.column_stack([r0[0]+np.tile(np.linspace(0,1,n_+1),R_)*r0[2],r0[1]+np.repeat(np.linspace(0,1,R_),n_+1)*r0[3]]); ti=np.array([z for i in range(R_-1) for j in range(n_) for a_ in[i*(n_+1)+j] for z in((a_,a_+n_+1,a_+1),(a_+1,a_+n_+1,a_+n_+2))]); m,po,no=emit(p,wfn(p),uv,ti,normals(p,ti)); paint(m,po,no)
def wn(p): A=np.zeros((len(p),17)); u=ss(yn-.01,yn+.09,p[:,1])*.7; A[:,2]=1-u; A[:,3]=u; return A
ringpiece([(a,b,0) for a,b in prs],lambda p:wn(p),'thr',pt,front=.012)
if G.get('band'):
    wc=np.median(ph(np.array([CX+dx for dx in(-6,-3,0,3,6)],float),np.full(5,px(yn+.0)+(4 if I!=9 else 14)),np.zeros(5,bool)),0) if I in(2,6,9) else np.array([222,224,226.]); wc=np.maximum(wc,[196,198,200]) if I!=6 else np.array([224,226,228.]); g_=.10 if I!=9 else .32
    ringpiece([(nr+.018,ny-.012,0),(nr+.006,ny+.012,0),(nr+.002,ny+.036,0),(nr-.003,ny+.037,0),(nr-.005,ny+.005,0)][::-1],wn,'col',lambda m,po,no:put_(m,cloth(np.tile(wc,(len(po),1)),po)[0],.82),front=.004,gap=g_*.5)
if G.get('scarf'):
    pr=[]; 
    for t_ in np.linspace(0,2*np.pi,15): pr.append((nr+.026+.026*np.cos(t_+np.pi)*-1,ny+.014+.036*np.sin(t_),0))
    def ps_(m,po,no):
        a=np.arctan2(po[:,0],po[:,2]-ncz); u=a*.10; w=po[:,1]-.35*np.cos(a)*.03; sq=lambda x:(np.sin(x)>0).astype(float); r_=sq(u*2*np.pi/.062); q=sq(w*2*np.pi/.046+a); k_=(r_+q)/2; c=np.array([26,20,24.])*(1-k_[:,None])+np.array([42,32,128.])*k_[:,None]; fz=noise(po,[180,180,180],5); put_(m,c*(1+.10*fz)[:,None],.9,fz*.0003+crease(po,[14,60,14],4)*.004)
    ringpiece(pr[::-1],wn,'col',ps_,front=.034)
    # hanging ends
    for sd,x0,L_,r_ in(): # the sheet's own scarf ends are on the chest already
        qf=TOPR[(TOPR[:,2]>0)&(armk[:len(TOPR)]<.4)]; from scipy.spatial import cKDTree as kd; tr_=kd(qf[:,:2]); P_=[]; yy=np.linspace(yn-.005,yn-L_,26)
        for y in yy:
            for u in np.linspace(-1,1,9): x=sd*x0+u*.040+.006*np.sin(y*22); _,j=tr_.query([x,y],k=4); z=qf[j,2].mean()+.013+.004*np.sin(u*5+y*9)*(abs(u)<.99); P_.append([x,y,z])
        p=np.array(P_); p[:,2]=soft(p[:,2:3],np.array([(i*9+j,i*9+j+1,i*9+j+9) for i in range(25) for j in range(8)]),3)[:,0]; ti=np.array([z for i in range(25) for j in range(8) for a_ in[i*9+j] for z in((a_,a_+9,a_+1),(a_+1,a_+9,a_+10))]); 
        r0=pad(RC['bead']); r0=(r0[0]+(0 if sd>0 else r0[2]/2),r0[1],r0[2]/2-.002,r0[3]); uv=np.column_stack([r0[0]+np.tile(np.linspace(0,1,9),26)*r0[2],r0[1]+np.repeat(np.linspace(0,1,26),9)*r0[3]]); Aw=np.zeros((len(p),17)); u=ss(Jd['spine'][1]+.05,Jd['chest'][1]+.06,p[:,1]); Aw[:,2]=u; Aw[:,1]=1-u; m,po,no=emit(p,Aw,uv,ti,normals(p,ti)); k_=((np.sin(po[:,0]*2*np.pi/.040)>0).astype(float)+(np.sin(po[:,1]*2*np.pi/.040)>0))/2; put_(m,np.array([26,20,24.])*(1-k_[:,None])+np.array([40,30,150.])*k_[:,None],.9)
if G.get('mala'):
    from scipy.spatial import cKDTree as kd; qf=TOPR[(armk[:len(TOPR)]<.4)]; ff_=qf[qf[:,2]>ncz-.02]; tr_=kd(ff_[:,:2]); sph=[(np.sin(a)*np.cos(b_),np.cos(a),np.sin(a)*np.sin(b_)) for a in np.linspace(0,np.pi,6) for b_ in np.linspace(0,2*np.pi,9)]; sph=np.array(sph); st=np.array([z for i in range(5) for j in range(8) for a_ in[i*9+j] for z in((a_,a_+1,a_+9),(a_+1,a_+10,a_+9))]); P_=[];Tq=[];Aq=[];Uq=[]; r0=pad(RC['bead'])
    for i,t_ in enumerate(np.linspace(-1,1,58)):
        x=.088*np.sign(t_)*(1-(1-abs(t_))**2.2)**.8 if abs(t_)>0 else 0; y=yn+.03-.30*(1-abs(t_)**2.4); _,j=tr_.query([x,y],k=5); z=ff_[j,2].mean()+.008; c=np.array([x,y,z]); P_.append(c+sph*.0092); Tq.append(st+i*len(sph)); w=np.zeros((len(sph),17)); u=float(ss(Jd['spine'][1]+.05,Jd['chest'][1]+.06,y)); w[:,2]=u; w[:,1]=1-u; Aq.append(w); Uq.append(np.column_stack([np.full(len(sph),r0[0]+r0[2]*.5)+sph[:,0]*.03,np.full(len(sph),r0[1]+r0[3]*.5)+sph[:,1]*.015]))
    p,A,uv,ti=[np.vstack(x) for x in(P_,Aq,Uq,Tq)]; nn=np.vstack([sph]*58); _=normals(p,ti); 
    if (_*nn).sum()<0: ti=ti[:,::-1]
    m,po,no=emit(p,A,uv,ti,nn); bx=[int(q*A_) for q in RC['bead']]; Atl[bx[1]:bx[1]+bx[3],bx[0]:bx[0]+bx[2]]=[30,42,78]; DN[bx[1]:bx[1]+bx[3],bx[0]:bx[0]+bx[2],2]=.45; cov[bx[1]:bx[1]+bx[3],bx[0]:bx[0]+bx[2]]=1
# ------------------------------------------------ relief from the sheet's own folds + weave
ixd=nd.distance_transform_edt(~cov,return_distances=False,return_indices=True); hg=hgt[ixd[0],ixd[1]]; Atl=Atl[ixd[0],ixd[1]]; DN=DN[ixd[0],ixd[1]]
VAll=np.vstack(VV); TAll=np.vstack(TT); UAll=np.vstack(UU); tid,bc=raster(np.column_stack([UAll*A_-.5,np.zeros(len(UAll))]),TAll,A_,A_); m_=tid>=0; pm_=np.zeros((A_,A_,3)); pm_[m_]=(VAll[TAll[tid[m_]]]*bc[m_][...,None]).sum(1); pm_=pm_[ixd[0],ixd[1]]; gp=nd.gaussian_filter(pm_,(2,2,0)); su=np.clip(np.linalg.norm(np.gradient(gp,axis=1),axis=2),2e-4,3e-3); sv=np.clip(np.linalg.norm(np.gradient(gp,axis=0),axis=2),2e-4,3e-3)
lum=cv2.cvtColor(np.clip(Atl,0,255).astype('u1'),cv2.COLOR_BGR2GRAY).astype('f4'); clm=(np.abs(DN[...,2]-CLROUGH)<.02); lb=nd.gaussian_filter(lum,16); hl=(nd.gaussian_filter(lum,1.3)-lb)/np.maximum(lb,40)*(.010 if I in(1,2,4,5,6) else .0045); hs2=nd.gaussian_filter(hg,1.)+np.clip(hl,-.0025,.0025)*clm; gx=np.gradient(hs2,axis=1)/su; gy=np.gradient(hs2,axis=0)/sv; il=1/np.sqrt(1+gx**2+gy**2); cav=np.clip(1+(nd.gaussian_filter(hs2,1.2)-nd.gaussian_filter(hs2,9))/.0018*.4,.45,1.08)
DN[...,0]=-gx*il*.5+.5; DN[...,1]=-gy*il*.5+.5; DN[...,3]=np.clip(cav,0,1); Atl=np.clip(Atl,0,255)
cv2.imwrite(OUT+'body.webp',Atl.astype('u1'),[cv2.IMWRITE_WEBP_QUALITY,92]); d=np.clip(DN*255,0,255).astype('u1'); cv2.imwrite(OUT+'body_d.webp',d[...,[2,1,0,3]],[cv2.IMWRITE_WEBP_QUALITY,101])
# ------------------------------------------------ GLB
vi,hu,ht=h['vi'],h['hu'],h['ht']; pos=Vh[vi]; hn=normals(Vh,tris(hf))[vi]; hW=W[vi].copy(); low=ss(yn+.05,yn+.02,pos[:,1]); pos=pos-hn*(low*.010+.035*ss(yn+.01,yn-.05,pos[:,1]))[:,None]; hW[:,3]+=hW[:,4]*0
# skull rigid, neck bends, bottom of the neck follows the chest
hb=W[vi]; BV,BT_,BU=h['BV'],h['BT'],h['BU']
if len(BV):
    bp=BV*hs+[0,oy,ozz]; bn=normals(bp,BT_); 
    if (bn*(bp-bp.mean(0))).sum()<0: BT_=BT_[:,::-1]; bn=-bn
    bw=np.zeros((len(bp),17)); bw[:,4]=1; ht=np.vstack([ht,BT_+len(pos)]); pos=np.vstack([pos,bp]); hn=np.vstack([hn,bn]); hu=np.vstack([hu,BU]); hb=np.vstack([hb,bw])
def top4(W): i=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,i,1); w=w/w.sum(1,keepdims=True); i=np.where(w>0,i,0); return i.astype('u1'),w.astype('f4')
buf=b'';bv=[];ac=[]
def acc(a,ct,ty,tg=None,mm=False):
    global buf
    buf+=b'\0'*(-len(buf)%4); bv.append({k:x for k,x in dict(buffer=0,byteOffset=len(buf),byteLength=a.nbytes,target=tg).items() if x is not None}); buf+=a.tobytes(); q=dict(bufferView=len(bv)-1,componentType=ct,count=len(a) if ty!='SCALAR' else a.size,type=ty)
    if mm: q['min']=a.min(0).tolist();q['max']=a.max(0).tolist()
    ac.append(q); return len(ac)-1
def prim(p,n,u,W,t,mt): j,w=top4(W); return dict(attributes=dict(POSITION=acc(p.astype('f4'),5126,'VEC3',34962,True),NORMAL=acc((n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-9)).astype('f4'),5126,'VEC3',34962),TEXCOORD_0=acc(u.astype('f4'),5126,'VEC2',34962),JOINTS_0=acc(j,5121,'VEC4',34962),WEIGHTS_0=acc(w,5126,'VEC4',34962)),indices=acc(t.astype('u4').ravel(),5125,'SCALAR',34963),material=mt)
pb=prim(VAll,np.vstack(NN),UAll,np.vstack(WW),TAll,0); ph_=prim(pos,hn,hu,hb,ht,1); ibm=np.tile(np.eye(4,dtype='f4'),(17,1,1)); ibm[:,3,:3]=-J
nodes=[dict(name=n,translation=(J[i]-(J[PA[i]] if PA[i]>=0 else 0)).tolist()) for i,n in enumerate(BN)]
for i,p in enumerate(PA):
    if p>=0: nodes[p].setdefault('children',[]).append(i)
sk=dict(joints=list(range(17)),inverseBindMatrices=acc(ibm.reshape(17,16),5126,'MAT4'),skeleton=0); nodes+=[dict(name='Body',mesh=0,skin=0),dict(name='Head',mesh=1,skin=0),dict(name=ID,children=[0,17,18])]
Gx=dict(asset=dict(version='2.0',generator='battle-bakait hd builder'),scene=0,scenes=[dict(nodes=[19])],nodes=nodes,meshes=[dict(name='Body',primitives=[pb]),dict(name='Head',primitives=[ph_])],skins=[sk],materials=[dict(name=n,pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.9)) for n in('body','head')],accessors=ac,bufferViews=bv,buffers=[dict(byteLength=0)])
buf+=b'\0'*(-len(buf)%4); Gx['buffers'][0]['byteLength']=len(buf); js=json.dumps(Gx,separators=(',',':')).encode(); js+=b' '*(-len(js)%4); open(f'{OUT}{ID}.glb','wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(buf),0x4E4942)+buf)
# ------------------------------------------------ preview: sheet beside the model
V2=np.vstack([VAll,pos]); T2=np.vstack([TAll,ht+len(VAll)]); U2=np.vstack([UAll,hu]); isH=np.arange(len(T2))>=len(TAll); face=cv2.imread(OUT+'face_neutral.webp').astype('f4'); print(ID,'tris',len(T2))
def shot(a_,w=420,h_=940,s_=520):
    c_,q_s=np.cos(a_),np.sin(a_); R=np.array([[c_,0,-q_s],[0,1,0],[q_s,0,c_]]); q=V2@R.T; p=np.stack([w/2+q[:,0]*s_,h_/2-(q[:,1]-.88)*s_,q[:,2]],1); T,B=raster(p,T2,w,h_); m=T>=0; uv=(U2[T2[T[m]]]*B[m][...,None]).sum(1); n=normals(q,T2); L=np.clip(((n[T2[T[m]]]*B[m][...,None]).sum(1))@np.array([.35,.5,.79]),0,1)*.65+.4; o=np.full((h_,w,3),84,'f4'); u,v_=np.clip((uv[:,0]*2048).astype(int),0,2047),np.clip((uv[:,1]*2048).astype(int),0,2047); hd_=isH[T[m]]; o[m]=np.where(hd_[:,None],face[v_,u],Atl[v_,u])*L[:,None]; return np.clip(o,0,255).astype('u1')
r=cv2.resize(im[TOP-10:BOT+10,K['front'][0]:K['front'][1]],None,fx=S*520,fy=S*520); q=np.zeros((940,r.shape[1],3),'u1'); q[:min(940,len(r))]=r[:940]; cv2.imwrite(f'/tmp/h/b{I}.jpg',np.hstack([q]+[shot(a) for a in(0,.7,1.57,3.14)])); cv2.imwrite(f'/tmp/h/n{I}.jpg',np.hstack([shot(a,700,2400,1900)[150:900] for a in(0,.6)])); os._exit(0)
