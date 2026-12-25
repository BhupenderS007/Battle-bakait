"""Step 2. Builds rigged GLB + textures for one character from the sheets.
usage: build_char.py <index 0-9> <mask workdir> <face_landmarker.task>
Body: ring lofts fitted to the front/side silhouettes. Head: lat-long loft fitted to the
front + profile silhouettes with landmark depth relief. Colours: projected sheet art."""
import sys,os,json,glob,struct,numpy as np,cv2
from scipy import ndimage as nd
import mediapipe as mp
from mediapipe.tasks import python as P
from mediapipe.tasks.python import vision as V
R=os.path.abspath(os.path.dirname(__file__)+'/../..'); I=int(sys.argv[1]); W=sys.argv[2]
K=json.load(open(R+'/tools/characters/config.json'))[I]; ID=K['id']
OUT=f'{R}/assets/characters/{ID}'; os.makedirs(OUT,exist_ok=True)
LMK=V.FaceLandmarker.create_from_options(V.FaceLandmarkerOptions(base_options=P.BaseOptions(model_asset_path=sys.argv[3]),num_faces=1,min_face_detection_confidence=.2,min_face_presence_confidence=.2))
OVAL=[10,338,297,332,284,251,389,356,454,323,361,288,397,365,379,378,400,377,152,148,176,149,150,136,172,58,132,93,234,127,162,21,54,103,67,109]
def lms(im):
    h,w=im.shape[:2]; r=LMK.detect(mp.Image(image_format=mp.ImageFormat.SRGB,data=np.ascontiguousarray(im[...,::-1])))
    return np.array([[p.x*w,p.y*h,p.z*w] for p in r.face_landmarks[0]]) if r.face_landmarks else None
def rd(n): return cv2.imread(f'{W}/{n}{I}.png'), cv2.imread(f'{W}/{n}{I}_m.png',0)
def fillbg(im,m,er=2):
    fg=nd.binary_erosion(m>150,iterations=er); ix=nd.distance_transform_edt(~fg,return_distances=False,return_indices=True)
    return im[ix[0],ix[1]]
def ext(row):
    q=np.where(row)[0]; return (q[0],q[-1]) if len(q) else None
def smooth(a,s): return nd.gaussian_filter1d(np.asarray(a,float),s,mode='nearest')
def fixnan(a):
    a=np.array(a,float); q=np.isfinite(a); return np.interp(np.arange(len(a)),np.where(q)[0],a[q])
def stylise(im):   # painterly, saturated arcade finish so nothing reads as a photograph
    x=cv2.edgePreservingFilter(im,flags=1,sigma_s=8,sigma_r=.18); h=cv2.cvtColor(x,cv2.COLOR_BGR2HSV).astype('f4')
    h[...,1]=np.clip(h[...,1]*1.10,0,255); return cv2.cvtColor(h.astype('u1'),cv2.COLOR_HSV2BGR)
interp=lambda y,t:np.interp(y,[p[0] for p in t],[p[1] for p in t])
sst=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))

# ------------------------------------------------------------------ body measurements
im,mk=rd('turn'); a,b=K['front']; cx=K['cx']; s=K['clean']
M=nd.binary_fill_holes(mk>120) if I in(0,3,5,7) else mk>120
F=np.zeros_like(M); F[:,a:b]=M[:,a:b]
lab,n=nd.label(F); F=lab==lab[int(np.where(F[:,cx])[0][0])+200,cx]
top,bot=np.where(F.any(1))[0][[0,-1]]; H=bot-top; S=1.72/H           # metres per px
hc=im[top-10:top+int(.2*H),cx-90:cx+90]; l=lms(cv2.resize(hc,None,fx=4,fy=4,interpolation=3))
chin=int(l[152,1]/4+top-10) if l is not None else top+int(.145*H)
ya=ye=None; ain={};aout={};tor={}
if 'arm_in' in K:
    ya=K['arm_in'][0][0]; ye=K['hand_y']
    for y in range(ya,ye):
        ain[y]=interp(y,K['arm_in']); e=ext(F[y]) ; aout[y]=interp(y,K['arm_out']) if 'arm_out' in K else (e[0] if s<0 else e[1]); tor[y]=interp(y,K['torso'])
else:
    for y in range(top+int(.2*H),top+int(.66*H)):
        ln=F[y,cx:] if s>0 else F[y,:cx+1][::-1]; off=np.where(~ln)[0]
        if not len(off): continue
        on=np.where(ln[off[0]:])[0]
        if len(on) and off[0]>.05*H:
            if ya is None: ya=y
            ye=y; q=np.where(ln)[0]; ain[y]=cx+s*(off[0]+on[0]); aout[y]=cx+s*q[-1]; tor[y]=cx+s*off[0]
    ye+=1
ar=np.arange(ya,ye); Ain=smooth(fixnan([ain.get(y,np.nan) for y in ar]),3); Aout=smooth(fixnan([aout.get(y,np.nan) for y in ar]),2)
Tor=smooth(fixnan([tor.get(y,np.nan) for y in ar]),4)
sx=cx+s*(abs(Tor[0]-cx)*.86)                                   # inner shoulder line
ys=int(np.where(F[:,int(round(sx))])[0]. astype(int)[0]); ys=max(ys,chin)
# arm rows
AY=np.arange(ys,ye); ai=np.empty(len(AY)); ao=np.empty(len(AY))
for i,y in enumerate(AY):
    if y<ya:
        t=(y-ys)/(ya-ys); ai[i]=sx+(Ain[0]-sx)*t-s*.012*H*(1-t); e=ext(F[y]); ao[i]=interp(y,K['arm_out']) if 'arm_out' in K and y>=K['arm_out'][0][0] else (e[1] if s>0 else e[0])
        if s*(ao[i]-ai[i])<3: ao[i]=ai[i]+s*3
    else: ai[i]=Ain[y-ya]; ao[i]=Aout[y-ya]
ao=smooth(ao,3); aw=np.abs(ao-ai); ac=(ao+ai)/2
# torso half-widths (clean side mirrored while arms are present)
crotch=None
for y in range(top+int(.42*H),bot-8):
    seg=F[y,cx-int(.07*H):cx+int(.07*H)]
    if (~seg).sum()>=3 and all((~F[yy,cx-int(.08*H):cx+int(.08*H)]).any() for yy in range(y,min(y+12,bot-10))): crotch=y;break
if crotch is None: crotch=bot-int(.045*H)
long_skirt=crotch>top+.8*H
tb=min(crotch+int(.012*H),bot-3); TY=np.arange(chin+2,tb); wl=np.full(len(TY),np.nan); wr=wl.copy()
for i,y in enumerate(TY):
    if y<ys: e=ext(F[y]); wl[i]=cx-e[0]; wr[i]=e[1]-cx
    elif y<ya: t=(y-ys)/(ya-ys); w=abs(sx-cx)+(abs(Tor[0]-cx)-abs(sx-cx))*t+.03*H*(1-t)*min(1,(y-ys)/6+.2); wl[i]=wr[i]=w
    elif y<ye: wl[i]=wr[i]=abs(Tor[y-ya]-cx)
    elif y>ye+3:
        ro=np.where(~F[y,cx:])[0]; lo=np.where(~F[y,:cx+1][::-1])[0]
        if y<crotch-2: wr[i]=ro[0] if len(ro) else np.nan; wl[i]=lo[0] if len(lo) else np.nan
        else: wl[i]=wr[i]=np.nan
near=(TY>ye-.05*H)&(TY<ye+.045*H)                               # finger tips touch the clothes here
if 'arm_in' not in K: wl[near]=np.nan; wr[near]=np.nan
if I in(2,6): (wr if s<0 else wl)[TY>=ye]=(wl if s<0 else wr)[TY>=ye]   # other side carries a prop
wl=smooth(nd.median_filter(fixnan(wl),9),3); wr=smooth(nd.median_filter(fixnan(wr),9),3)
if not long_skirt or I in(5,6):       # drop hands from the silhouette before the legs are measured
    for y in range(ya,min(ye+48,bot)): 
        lim=np.interp(y,TY,np.maximum(wl,wr))+3; F[y,:int(cx-lim)]=False; F[y,int(cx+lim):]=False
# side depth
sa,sb=K['side']; G=np.zeros_like(M); G[:,sa:sb]=mk[:,sa:sb]>120; lab,n=nd.label(G)
if n>1: G=lab==1+np.argmax(nd.sum(G,lab,range(1,n+1)))
st,sbm=np.where(G.any(1))[0][[0,-1]]; q=np.array([ext(G[y]) or (np.nan,np.nan) for y in range(st,sbm+1)],float)
if not K.get('side_right'): q=np.stack([-q[:,1],-q[:,0]],1)     # now larger = towards the front
q=np.stack([fixnan(q[:,0]),fixnan(q[:,1])],1); wd=q[:,1]-q[:,0]; md=nd.median_filter(wd,151); bad=wd<.72*md
bad[:int(.2*H)]=False; bad[int(.9*H):]=False; q[bad]=np.nan; q=np.stack([smooth(nd.median_filter(fixnan(q[:,j]),15),4) for j in(0,1)],1)
hh=len(q); q*=H/hh; axis=q[int(.25*hh):int(.6*hh)].mean()
def depth(y):
    t=(y-top)/H*(hh-1); return np.interp(t,range(hh),q[:,1])-axis, np.interp(t,range(hh),q[:,0])-axis

# ------------------------------------------------------------------ atlas (left front, right back)
A=1024; atl=np.zeros((A,A,3),'u1'); sc=min((A-8)/(H+20),500/(b-a+8))
valid=[]
def put(view,ox):
    va,vb=K[view]; vm=mk[:,va:vb].copy(); vi=im[:,va:vb].copy(); 
    rows=np.where((vm>120).any(1))[0]; t0,b0=rows[0],rows[-1]
    if view=='front' and 'clone' in K:
        x0,y0,x1,y1=K['clone'][0]; u,v=K['clone'][1]; w,h=x1-x0,y1-y0; patch=im[v:v+h,u:u+w]
        base=im.copy(); mm=np.full((h,w),255,'u1'); base=cv2.seamlessClone(patch,base,mm,(x0+w//2,y0+h//2),cv2.NORMAL_CLONE); vi=base[:,va:vb]
    c0=(cx if view=='front' else K['bcx'])-va; tm=K.get('tex_mirror',{}).get(view)
    if tm:
        d=np.abs(np.arange(vb-va)-c0); xs=np.arange(vb-va); side=(xs-c0)*tm[0]>tm[1]; src=np.clip(2*c0-xs,0,vb-va-1)
        yy0=tm[2] if len(tm)>2 else 0; vi[yy0:,side]=vi[yy0:][:,src[side]]; vm[yy0:,side]=vm[yy0:][:,src[side]]
    # keep only pixels that belong to the shells; arms of the unused side and props vanish
    ok=np.zeros(vm.shape,bool); xs=np.arange(vb-va); d=1 if view=='front' else -1
    for y in range(t0,b0+1):
        yf=top+(y-t0)/(b0-t0)*H; q_=(xs-c0)*d
        if yf<=TY[-1]: ok[y]|=(q_>-np.interp(yf,TY,wl)+2)&(q_<np.interp(yf,TY,wr)-2)
        if yf>crotch-4: ok[y]=True
        if ys-4<=yf<ye: lo_,hi_=sorted((np.interp(yf,AY,ai)-cx,np.interp(yf,AY,ao)-cx)); ok[y]|=(q_>lo_)&(q_<hi_)
    vm=np.where(ok,vm,0).astype('u1'); valid.append((vm>150,c0,t0,b0))
    vi=stylise(fillbg(vi,vm,3)); xx,yy=np.meshgrid(np.arange(512),np.arange(A)); fy=(yy-4)/sc
    fx=(xx-256)/sc if view=='front' else -(xx-256)/sc*-1
    atl[:,ox:ox+512]=cv2.remap(vi,(fx+c0).astype('f4'),(fy*(b0-t0)/H+t0).astype('f4'),cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
put('front',0); put('back',512)
def warp_valid(v,sg):
    m_,c0,t0,b0=v; xx,yy=np.meshgrid(np.arange(512),np.arange(A)); return cv2.remap(m_.astype('f4'),((xx-256)/sc+c0).astype('f4'),((yy-4)/sc*(b0-t0)/H+t0).astype('f4'),1)>.5
# equalise front/back light and colour towards the silhouette so the side seam disappears
ff=atl[:,:512].astype('f4'); bb_=atl[:,512:][:,::-1].astype('f4'); bb_=np.roll(bb_,1,1)
blur=lambda x:cv2.GaussianBlur(x,(0,0),14)+2; lf_,lb_=blur(ff),blur(bb_); mv=warp_valid(valid[0],1)
dist=nd.distance_transform_edt(mv); wgt=np.exp(-(dist/11.)**2)[...,None]; mid=(lf_+lb_)/2
ff=np.clip(ff*(mid/lf_)**wgt,0,255); bb_=np.clip(bb_*(mid/lb_)**wgt,0,255)
atl[:,:512]=ff.astype('u1'); atl[:,512:]=np.roll(bb_,-1,1)[:,::-1].astype('u1')
# clothes next to a hand or a carried prop: reflect clean cloth outwards so no skin or prop colour bleeds in
if not long_skirt or I in(5,6):
    src=atl.copy(); gx=np.arange(512)
    for ya_ in range(A):
        yy_=top+(ya_-4)/sc; rw=min(max((yy_-(ye-95))/18,0),max((ye+75-yy_)/18,0),1)
        if rw<=0: continue
        for ox,dr in((0,1),(512,-1)):
            q_=(gx-256)/sc*dr; w_=np.where(q_>0,np.interp(yy_,TY,wr),np.interp(yy_,TY,wl)); f_=np.abs(q_)/w_
            sx=256+np.sign(q_)*dr*(1.36*w_-np.abs(q_))*sc; al=np.clip((f_-.68)/.12,0,1)*rw*(f_<1.0)
            row=np.stack([np.interp(sx,gx,src[ya_,ox:ox+512,c]) for c in range(3)],1); atl[ya_,ox:ox+512]=(src[ya_,ox:ox+512]*(1-al[:,None])+row*al[:,None]).astype('u1')
def uv(x,y,back): return ((256+(cx-x)*sc+512) if back else 256+(x-cx)*sc)/A, (4+(y-top)*sc)/A

# ------------------------------------------------------------------ skeleton
zy=lambda y:(bot-y)*S; hipy=top+.475*H; X=lambda x:(x-cx)*S
arm_t=lambda t:(np.interp(ys+(ye-ys)*t,AY,ac), ys+(ye-ys)*t)
r0=.45*aw[int(.25*len(aw))]; shx,shy=np.interp(ys+r0*1.1,AY,ac),ys+r0*1.1; elx,ely=arm_t(.46); wrx,wry=arm_t(.80); hdx,hdy=arm_t(.9)
legx=min(.052*H,.55*np.interp(hipy,TY,wr)); kneey=top+.72*H; anky=bot-.05*H
lf=[ext(F[y,cx:]) for y in range(int(max(crotch+4,top+.93*H)),bot-4)]; footx=np.mean([np.where(F[y,cx+2:])[0].mean()+2 for y in range(bot-int(.035*H),bot-4) if F[y,cx+2:].any()])
zt=lambda y:sum(depth(y))/2*S
BN=['hips','spine','chest','neck','head','upper_arm_l','lower_arm_l','hand_l','upper_arm_r','lower_arm_r','hand_r','thigh_l','shin_l','foot_l','thigh_r','shin_r','foot_r']
PA=[-1,0,1,2,3,2,5,6,2,8,9,0,11,12,0,14,15]
az=lambda t:.012+.03*t
J={'hips':(0,zy(hipy),0),'spine':(0,zy(top+.40*H),0),'chest':(0,zy(top+.29*H),0),'neck':(0,zy(ys-.0*H),0),'head':(0,zy(chin+.004*H),0.0)}
for sd,k in((1,'l'),(-1,'r')):          # +x is the character's left
    J['upper_arm_'+k]=(sd*abs(X(shx)),zy(shy),az(0)-.012); J['lower_arm_'+k]=(sd*abs(X(elx)),zy(ely),az(.4)-.012); J['hand_'+k]=(sd*abs(X(wrx)),zy(wry),az(.8)-.012)
    J['thigh_'+k]=(sd*legx*S,zy(hipy),0); J['shin_'+k]=(sd*(legx+footx)/2*S,zy(kneey),0); J['foot_'+k]=(sd*footx*S,zy(anky),0)
bi={n:i for i,n in enumerate(BN)}
Vv=[];N=[];U=[];B=[];WT=[];T=[]
def shell(rings,cap0=True,cap1=True):
    """rings: list of (cx,cz_front,cz_back,halfw_l,halfw_r,y,weights fn,ypos) -> two half rings front/back"""
    nseg=RS; pos=[];uvs=[];ws=[]
    for r in rings:
        for back in(0,1):
            th=np.linspace(-np.pi/2,np.pi/2,nseg+1)
            for t in th:
                sn,cs=np.sin(t),np.cos(t); e=2/r['n']; sn=np.sign(sn)*abs(sn)**e; cs=abs(cs)**e
                if back: sn=-sn
                x=r['cx']+(r['wr'] if sn>0 else r['wl'])*sn; z=r['z0']+(r['zf']-r['z0'])*cs if not back else r['z0']+(r['zb']-r['z0'])*cs
                p=(r['px'](x) if 'px' in r else X(x), r['py'], z*S); pos.append(p)
                ux=r['cx']+(x-r['cx'])*r.get('in',.95); uvs.append(uv(ux,r['y'],back)); ws.append(r['w'](p))
    pos=np.array(pos); m=2*(nseg+1); nr=len(rings); tri=[]
    for i in range(nr-1):
        for k in range(m):
            if k==nseg or k==m-1: continue
            a0=i*m+k; tri+= [(a0,a0+m,a0+1),(a0+1,a0+m,a0+m+1)]
    for cap,i in((cap0,0),(cap1,nr-1)):
        if cap:
            c=len(pos); ctr=pos[i*m:(i+1)*m].mean(0); pos=np.vstack([pos,ctr]); uvs.append(tuple(np.mean(uvs[i*m:i*m+nseg+1],0))); ws.append(rings[i]['w'](tuple(ctr)))
            for k in range(m):
                if k==nseg or k==m-1: continue
                tri.append((c,i*m+k,i*m+k+1) if i==0 else (c,i*m+k+1,i*m+k))
    return pos,np.array(uvs),ws,np.array(tri)
def add(pos,uvs,ws,tri,mirror=False):
    if mirror:
        pos=pos*[-1,1,1]; tri=tri[:,::-1]; ws=[{BN[bi[k]].replace('_l','_#').replace('_r','_l').replace('_#','_r') if k[-2:] in('_l','_r') else k:v for k,v in w.items()} for w in ws]
    fn=np.cross(pos[tri[:,1]]-pos[tri[:,0]],pos[tri[:,2]]-pos[tri[:,0]]); key=np.round(pos*2e4).astype(int); _,inv=np.unique(key,axis=0,return_inverse=True); inv=inv.ravel()
    acc=np.zeros((inv.max()+1,3)); [np.add.at(acc,inv[tri[:,j]],fn) for j in range(3)]; nn=acc[inv]; nn/=np.linalg.norm(nn,axis=1,keepdims=True)+1e-12
    # make sure it faces outwards
    if (nn*(pos-pos.mean(0))).sum()<0: tri=tri[:,::-1]; nn=-nn
    o=sum(len(v) for v in Vv); Vv.append(pos);N.append(nn);U.append(uvs);T.append(tri+o)
    for w in ws:
        it=sorted(((v,bi[k]) for k,v in w.items() if v>1e-3),reverse=True)[:4]; t=sum(v for v,_ in it); it+=[(0,0)]*(4-len(it)); B.append([i for _,i in it]); WT.append([v/t for v,_ in it])
yh,ysp,ych,yn=(J[k][1] for k in('hips','spine','chest','neck')); ykn=J['shin_l'][1]
def wtorso(p):
    x,y,z=p; w={}
    if y>yn: t=sst(yn,yn+.05,y); return {'chest':1-t,'neck':t}
    if y>ych: return {'chest':sst(ych-.02,ych+.08,y)+1e-3,'spine':1-sst(ych-.02,ych+.08,y)}
    if y>ysp: t=sst(ysp,ych-.02,y); return {'spine':1-.0*t,'chest':.35*t}
    if y>yh: t=sst(yh+.02,ysp+.03,y); return {'hips':1-t,'spine':t}
    lw=J['thigh_l'][0]*1.5; r=sst(-lw,lw,x); d=(yh-y); a=.92*sst(0,.20,d); k=sst(ykn+.10,ykn-.12,y)*.8
    return {'hips':1-a,'thigh_l':a*r*(1-k),'thigh_r':a*(1-r)*(1-k),'shin_l':a*r*k,'shin_r':a*(1-r)*k}
RS=14; rows=np.unique(np.r_[np.linspace(TY[0],ys+4,6),np.linspace(ys+4,TY[-1],34 if long_skirt else 26)]); rg=[]
nk=np.interp(TY[0]+4,TY,(wl+wr)/2)
for y in rows:
    zf,zb=depth(y); w_l,w_r=np.interp(y,TY,wl),np.interp(y,TY,wr)
    if y<ys:     # neck / collar zone: side silhouette contains chin and hair, so ramp
        t=(y-TY[0])/(ys-TY[0]+1e-6); zs=depth(ys+.02*H); zf=min(zf,zs[0]*(.62+.38*t)); zb=max(zb,zs[1]*(.72+.28*t))
    zf=max(zf,.05*H); zb=min(zb,-.045*H); nn=2.3
    if ys-4<=y<ya: k=sst(ys-4,ys+.62*(ya-ys),y); zf*=.60+.40*k; zb*=.66+.34*k; nn=1.75+.55*k
    rg.append(dict(cx=cx,wl=w_l,wr=w_r,z0=(zf+zb)/2,zf=zf,zb=zb,y=y,py=zy(y),w=wtorso,n=nn,**{'in':.90 if y>ye-.06*H else .95}))
add(*shell(rg))
# arms, built on the clean side then mirrored
L=ye-ys; hand=.80; RS=7; rg=[]
def warm(p):
    t=(zy(ys)-p[1])/(S*L); u=sst(.40,.52,t); h=sst(.76,.84,min(t,.9)); c=.35*(1-sst(0,.12,t)); return {'chest':c,'upper_arm_l':(1-c)*(1-u),'lower_arm_l':u*(1-h)*(1-c),'hand_l':h*(1-c)}
for t in np.r_[.0,.03,.07,np.linspace(.12,hand,13),np.linspace(hand+.04,1,6)]:
    y=ys+t*(L-1); w=np.interp(y,AY,aw)/2; c=np.interp(y,AY,ac); wf=w
    dep=max(w,.02*H)*1.02 if t<hand else w*(.95 if t<.97 else .6); yy=y; mid=az(t)/S-.012/S
    if t<.10: k=(.10-t)/.10; dep=min(dep,.034*H)*(1-.45*k)
    if t>hand: yy=ys+(hand+(t-hand)*.62)*L; wf=max(w,.5*np.interp(ys+hand*L,AY,aw)*1.12)*(1 if t<.97 else .7)
    sgn=1 if s>0 else -1
    rg.append(dict(cx=c,wl=wf,wr=wf,z0=mid,zf=mid+dep,zb=mid-dep,y=y,py=zy(yy),w=warm,n=2.1,px=lambda x,sgn=sgn:sgn*X(x)))
p,u_,w_,t_=shell(rg); add(p,u_,w_,t_ if s>0 else t_[:,::-1]); add(p,u_,w_,t_ if s>0 else t_[:,::-1],mirror=True)
# legs
RS=8
for sd,k in((1,'l'),(-1,'r')):
    rg=[]
    def wleg(p,k=k):
        y=p[1]; u=sst(ykn+.06,ykn-.06,y); f=sst(zy(anky)+.03,zy(anky)-.02,y); h=.5*sst(yh-.10,yh+.02,y); return {'hips':h,'thigh_'+k:(1-h)*(1-u),'shin_'+k:u*(1-f),'foot_'+k:f}
    def run(y):
        r=F[int(y),cx:] if sd>0 else F[int(y),:cx+1][::-1]; e=ext(r); 
        if e is None: return None
        j=np.where(~r[e[0]:e[1]+1])[0]; return e
    cy=min(crotch+int(.02*H),bot-int(.05*H)); e0=run(cy); c0,w0=(e0[0]+e0[1])/2,(e0[1]-e0[0])/2
    if long_skirt: w0=min(w0,.045*H)
    for y in np.unique(np.r_[np.linspace(hipy-.01*H,cy,8 if not long_skirt else 12),np.linspace(cy,bot-.055*H,4 if long_skirt else 12),np.linspace(bot-.055*H,bot,7)]):
        zf,zb=depth(min(y,bot-2))
        if y<cy:
            t=(y-hipy)/(cy-hipy); c=legx+(c0-legx)*t; w=w0; hw=np.interp(y,TY,wr if sd>0 else wl); w=min(w,(hw-c)*.93 if hw-c>8 else w); m=(zf+zb)/2; hd=min(w*1.15,(zf-zb)/2*.9); zf,zb=m+hd,m-hd
        else:
            e=run(min(y,bot-4)) or e0; c,w=(e[0]+e[1])/2,(e[1]-e[0])/2
            if long_skirt and y<bot-.055*H: m=(zf+zb)/2; hd=w*1.1; zf,zb=m+hd,m-hd
        rg.append(dict(cx=cx+sd*c,wl=w,wr=w,z0=(zf+zb)/2,zf=zf,zb=zb,y=min(y,bot-4),py=zy(y),w=wleg,n=2.2))
    add(*shell(rg))
nb=sum(len(v) for v in Vv); nbt=sum(len(t) for t in T)

# ------------------------------------------------------------------ head
fi,fm=rd('front'); pi,pm=rd('prof'); L0=lms(fi); assert L0 is not None
fm=nd.binary_fill_holes(fm>120); pmb=nd.binary_fill_holes(pm>120); ov=L0[OVAL]
fcx=(L0[234,0]+L0[454,0])/2; ft=np.where(fm[:,int(fcx)-20:int(fcx)+20].any(1))[0][0]; fc=L0[152,1]; HH=fc-ft
pr=np.array([ext(r) or (np.nan,np.nan) for r in pmb],float); pt=np.where(np.isfinite(pr[:,0]))[0][0]
lab,n=nd.label(pmb); pmb=lab==1+np.argmax(nd.sum(pmb,lab,range(1,n+1))); 
pr=np.array([ext(r) or (np.nan,np.nan) for r in pmb],float); pt=np.where(np.isfinite(pr[:,0]))[0][0]
# nose tip in the profile = most forward point in the band 45-85 % of an estimated head height
est=HH*.68 if False else None
best=None
for ps in np.linspace(.30,1.3,101):      # scale prof/front so nose tip rows coincide AND chin is where the outline recedes
    ny=pt+(L0[1,1]-ft)*ps; cyp=pt+HH*ps
    if cyp>470: break
    r=pr[int(ny-6*ps*2):int(ny+6*ps*2)+1,0]; band=pr[int(pt+.42*HH*ps):int(pt+.86*HH*ps),0]
    if len(r)==0 or not np.isfinite(band).all(): continue
    tip=np.argmin(smooth(band,2))+int(pt+.42*HH*ps); err=abs(tip-ny)/(HH*ps)
    under=pr[int(min(cyp+.05*HH*ps,479)),0]-pr[int(cyp-.03*HH*ps),0]; sc_=err*6-np.clip(under/(HH*ps),-.1,.12)
    if best is None or sc_<best[0]: best=(sc_,ps,err,under)
ps=best[1]; py=lambda y:pt+(y-ft)*ps
yy=np.arange(ft,fc+.16*HH); pf=np.interp(py(yy),range(len(pr)),fixnan(pr[:,0]))/ps; pb=np.interp(py(yy),range(len(pr)),fixnan(pr[:,1]))/ps
eye=L0[168,1]; ei=int(eye-ft); hd=pb[ei]-pf[ei]; pax=pf[ei]+.52*hd
Zf=smooth(pax-pf,2); Zb=smooth(pb-pax,2)
# below the ears the back outline becomes collar/shoulder: hold a neck line
ni=int((L0[2,1]-ft)); 
for i in range(ni,len(yy)): Zb[i]=min(Zb[i],Zb[ni]*(1-.18*sst(0,1,(i-ni)/(len(yy)-ni))))
Zb=smooth(Zb,4); ci=int(fc-ft)
for i in range(ci,len(yy)): Zf[i]=min(Zf[i],Zf[ci]*(1-.9*sst(0,.10,(i-ci)/HH)))
e=[ext(fm[int(y)]) for y in yy]; wR=np.array([k_[1]-fcx for k_ in e]); wL=np.array([fcx-k_[0] for k_ in e])
fw=(L0[454,0]-L0[234,0])/2; earT,earB=int(L0[159,1]-.02*HH-ft),int(L0[2,1]+.05*HH-ft)
ovx=lambda y,sg:np.max([sg*(ov[j,0]+(ov[(j+1)%36,0]-ov[j,0])*((y-ov[j,1])/(ov[(j+1)%36,1]-ov[j,1]+1e-6))-fcx) for j in range(36) if min(ov[j,1],ov[(j+1)%36,1])<=y<=max(ov[j,1],ov[(j+1)%36,1])] or [0])
earw=[]
for w,sg in((wR,1),(wL,-1)):
    full=w.copy(); hold=min(w[earT],fw*1.12); 
    for i in range(earT,len(yy)):
        o=ovx(yy[i],sg); tgt=max(o*1.05,.60*fw) if i<ci else .60*fw; w[i]=min(w[i],hold if i<earB else 1e9,max(tgt,hold*(1-sst(earT,earB,i))+tgt*sst(earT,earB,i)))
    earw.append(np.clip(full-w,0,.13*fw*2)*((np.arange(len(yy))>earT)&(np.arange(len(yy))<earB))); w[:]=smooth(w,3)
NT,NV=72,56; th=np.linspace(-np.pi,np.pi,NT+1); vv=(1-np.cos(np.linspace(0,np.pi*.80,NV)))/(1-np.cos(np.pi*.80)); ri=vv*(len(yy)-1)
# landmark depth relief
nz=L0[1,2]; from scipy.interpolate import LinearNDInterpolator
Lz=LinearNDInterpolator(L0[:468,:2],-(L0[:468,2]-nz)); noseZ=Zf[int(L0[1,1]-ft)]
def head_pos(ti,r):
    f=lambda a:np.interp(r,range(len(yy)),a); sn,cs=np.sin(ti),np.cos(ti); y=ft+r
    jaw=sst(.80*ci,ci,r); nn=2.25-.35*jaw if cs>0 else 2.2; en=2/nn
    w=f(wR) if sn>0 else f(wL); xx=w*np.sign(sn)*abs(sn)**en; z=(f(Zf) if cs>0 else f(Zb))*np.sign(cs)*abs(cs)**en
    if cs>.05:
        lz=Lz(fcx+xx,y)
        if np.isfinite(lz):
            d=cv2.pointPolygonTest(ov[:,:2].astype('f4'),(float(fcx+xx),float(y)),True); k=sst(0,.13*fw*2,d); z=z*(1-k)+(noseZ+float(lz))*k
    ew=np.interp(r,range(len(yy)),earw[0 if sn>0 else 1]); a=np.degrees(abs(ti)); k=np.exp(-((a-97)/9.)**2); xx+=np.sign(sn)*ew*k*.95
    return xx,y,z
hp=np.array([[head_pos(t,r) for t in th] for r in ri])
# bake: smooth fine grid of positions, project into the three views
AW,AH=1024,640; g=np.stack([cv2.resize(hp[...,j].astype('f4'),(AW,AH),interpolation=cv2.INTER_LINEAR) for j in range(3)],-1)
gx=(np.arange(AW)+.5)/AW*NT; gy=(np.arange(AH)+.5)/AH*(NV-1); mx,my=np.meshgrid(gx,gy); g=np.stack([cv2.remap(hp[...,j].astype('f4'),mx.astype('f4'),my.astype('f4'),1) for j in range(3)],-1)
TH=np.degrees(-np.pi+2*np.pi*(np.arange(AW)+.5)/AW)[None].repeat(AH,0); aT=np.abs(TH)
pmc=pmb.copy(); fs_=stylise(fillbg(fi,(fm*255).astype('u1'),6)); ps_=stylise(fillbg(pi,(pmc*255).astype('u1'),6))
cf=cv2.remap(fs_,(fcx+g[...,0]).astype('f4'),g[...,1].astype('f4'),2)
cp=cv2.remap(ps_,((pax-g[...,2])*ps).astype('f4'),(pt+(g[...,1]-ft)*ps).astype('f4'),2)
ba,bb=K['back']; Bm=mk[:,ba:bb]>120; bt=np.where(Bm.any(1))[0][0]; bi_=fillbg(im[:,ba:bb],(Bm*255).astype('u1'),2); bs=(chin-top)/HH
cb=cv2.remap(bi_,(K['bcx']-ba-g[...,0]*bs*.93).astype('f4'),(bt+2+(g[...,1]-ft)*bs).astype('f4'),2)
band=(aT>52)&(aT<66)&(g[...,1]>L0[168,1])&(g[...,1]<L0[17,1]); gain=np.clip((cf[band].mean(0)+1)/(cp[band].mean(0)+1),.75,1.3); cp=np.clip(cp*gain,0,255)
lo=np.where(g[...,1]>fc,10,0)
ws_=sst(60,82,aT)[...,None]; wb=sst(128,150,aT)[...,None]
topk=sst(.16,.05,(g[...,1]-ft)/HH)[...,None]*sst(80,40,aT)[...,None]
base=cf*(1-ws_)+cp*ws_; base=base*(1-wb)+cb*wb
neutral=np.clip(base,0,255).astype('u1')
# expressions: similarity-align on eyes and nose, feather into the neutral bake
fs=sorted(glob.glob(R+'/source_refs/character_sheets/grok_*.jpg')); ex=cv2.imread(fs[I*5+2]); eh,ew_=ex.shape[:2]; gc,gr=K['grid']
def cell(i): c,r=i%gc,i//gc; return ex[int(r*eh/gr):int((r+1)*eh/gr),int(c*ew_/gc):int((c+1)*ew_/gc)]
ANC=[33,133,362,263,168,6,197,195,5,4]; faces={'neutral':neutral}; rep={}
for name,idx in(('angry',2),('happy',[9,9,13,9,9,11,11,11,3,9][I]),('hurt',4)):
    ce=cv2.resize(cell(idx),None,fx=2,fy=2,interpolation=3); le=lms(ce)
    if le is None: rep[name]='no landmarks'; faces[name]=neutral; continue
    Mx,_=cv2.estimateAffinePartial2D(L0[ANC,:2].astype('f4'),le[ANC,:2].astype('f4'),method=cv2.LMEDS)
    qx=g[...,0]+fcx; qy=g[...,1]; ce=stylise(ce); c_=cv2.remap(ce,(Mx[0,0]*qx+Mx[0,1]*qy+Mx[0,2]).astype('f4'),(Mx[1,0]*qx+Mx[1,1]*qy+Mx[1,2]).astype('f4'),2,borderMode=cv2.BORDER_REPLICATE)
    inv=cv2.invertAffineTransform(Mx); oe=le[OVAL,:2]@inv[:,:2].T+inv[:,2]; msk=np.zeros(fi.shape[:2],'u1'); cv2.fillPoly(msk,[oe.astype(int)],255); m0=np.zeros_like(msk); cv2.fillPoly(m0,[ov[:,:2].astype(int)],255)
    msk&=m0; k=int(.075*fw*2); msk=cv2.GaussianBlur(cv2.erode(msk,np.ones((k,k),'u1')),(0,0),k*.45)
    mt=cv2.remap(msk,qx.astype('f4'),qy.astype('f4'),1)[...,None]/255.*(aT<75)[...,None]; sel=mt[...,0]>.6
    gn=np.clip(neutral[sel].mean(0)/(c_[sel].mean(0)+1),.7,1.4); faces[name]=np.clip(neutral*(1-mt)+np.clip(c_*gn,0,255)*mt,0,255).astype('u1'); rep[name]='ok'
for k,v in faces.items(): cv2.imwrite(f'{OUT}/face_{k}.webp',v,[cv2.IMWRITE_WEBP_QUALITY,90])
cv2.imwrite(f'{OUT}/body.webp',atl,[cv2.IMWRITE_WEBP_QUALITY,90])
# place head on the body; slightly enlarged for arcade readability
hs=(chin-top)/HH*S*1.13; oy=zy(chin); hz=(depth(chin-.05*H)[0]+depth(chin-.05*H)[1])/2*S
zc=J['head'][2]+np.clip(hz,-.01,.035)-.022
pos=np.stack([hp[...,0]*hs,(fc-hp[...,1])*hs+oy-.006,hp[...,2]*hs+zc],-1).reshape(-1,3)
uu,vv_=np.meshgrid(np.linspace(0,1,NT+1),np.linspace(0,1,NV)); huv=np.stack([uu,vv_],-1).reshape(-1,2); tri=[]
for i in range(NV-1):
    for k in range(NT): a0=i*(NT+1)+k; tri+=[(a0,a0+NT+1,a0+1),(a0+1,a0+NT+1,a0+NT+2)]
add(pos,huv,[{'head':1.}]*len(pos),np.array(tri))
P_=np.vstack(Vv).astype('f4');N_=np.vstack(N).astype('f4');U_=np.vstack(U).astype('f4');B_=np.array(B,'u1');W_=np.array(WT,'f4');W_/=W_.sum(1,keepdims=True);T_=np.vstack(T).astype('u4')
# ------------------------------------------------------------------ GLB
buf=b'';bv=[];ac_=[]
def acc(arr,ct,ty,tgt=None,mm=False):
    global buf
    while len(buf)%4: buf+=b'\0'
    bv.append({k:v for k,v in dict(buffer=0,byteOffset=len(buf),byteLength=arr.nbytes,target=tgt).items() if v is not None}); buf+=arr.tobytes()
    d=dict(bufferView=len(bv)-1,componentType=ct,count=len(arr) if ty!='SCALAR' else arr.size,type=ty)
    if mm: d['min']=arr.min(0).tolist();d['max']=arr.max(0).tolist()
    ac_.append(d); return len(ac_)-1
def prim(v0,v1,t0,t1,mat): 
    return dict(attributes=dict(POSITION=acc(P_[v0:v1],5126,'VEC3',34962,True),NORMAL=acc(N_[v0:v1],5126,'VEC3',34962),TEXCOORD_0=acc(U_[v0:v1],5126,'VEC2',34962),JOINTS_0=acc(B_[v0:v1],5121,'VEC4',34962),WEIGHTS_0=acc(W_[v0:v1],5126,'VEC4',34962)),indices=acc((T_[t0:t1]-v0).astype('u4').ravel(),5125,'SCALAR',34963),material=mat)
pb_=prim(0,nb,0,nbt,0); ph=prim(nb,len(P_),nbt,len(T_),1)
gj=[np.array(J[n]) for n in BN]; ibm=[]
for j in gj: m4=np.eye(4,dtype='f4'); m4[3,:3]=-j; ibm.append(m4)
nodes=[dict(name=n,translation=(gj[i]-(gj[PA[i]] if PA[i]>=0 else 0)).tolist()) for i,n in enumerate(BN)]
for i,p_ in enumerate(PA):
    if p_>=0: nodes[p_].setdefault('children',[]).append(i)
sk=dict(joints=list(range(17)),inverseBindMatrices=acc(np.array(ibm,'f4').reshape(17,16),5126,'MAT4'),skeleton=0)
nodes+=[dict(name='Body',mesh=0,skin=0),dict(name='Head',mesh=1,skin=0),dict(name=ID,children=[0,17,18])]
J_=dict(asset=dict(version='2.0',generator='battle-bakait build_char.py'),scene=0,scenes=[dict(nodes=[19])],nodes=nodes,meshes=[dict(name='Body',primitives=[pb_]),dict(name='Head',primitives=[ph])],skins=[sk],materials=[dict(name='body',pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.9)),dict(name='head',pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.8))],accessors=ac_,bufferViews=bv,buffers=[dict(byteLength=len(buf))])
js=json.dumps(J_,separators=(',',':')).encode(); js+=b' '*(-len(js)%4); buf+=b'\0'*(-len(buf)%4)
open(f'{OUT}/{ID}.glb','wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(buf),0x4E4942)+buf)
# portrait for UI: transparent bust cut from the approved front face
pm_=nd.gaussian_filter((fm*255).astype('f4'),1.0); y0=max(0,int(ft-.10*HH)); y1=min(fi.shape[0],int(fc+.42*HH)); hw_=(y1-y0)*.5; x0=int(max(0,fcx-hw_)); x1=int(min(fi.shape[1],fcx+hw_))
al=np.where(pm_>200,255,np.clip((pm_-90)*2.3,0,255)); po=np.dstack([stylise(fillbg(fi,(fm*255).astype('u1'),2)),al.astype('u1')])[y0:y1,x0:x1]; cv2.imwrite(f'{OUT}/portrait.webp',cv2.resize(po,(int(384*po.shape[1]/po.shape[0]),384),interpolation=3),[cv2.IMWRITE_WEBP_QUALITY,90])
print(ID,'tris',len(T_),'verts',len(P_),'armpit',ya,'hand',ye,'crotch',crotch,'long' if long_skirt else '','chin',chin-top,'of',H,'profscale %.2f err %.3f under %.0f'%best[1:],rep)
os._exit(0)
