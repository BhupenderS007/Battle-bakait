import sys; sys.path.insert(0,'/home/user/Battle-bakait/tools/characters/hd')
exec(open('/home/user/Battle-bakait/tools/characters/hd/step1_landmarks.py').read().split("s=ort")[0]); from scipy import ndimage as nd
REP='/home/user/Battle-bakait/'; ID='CHAR_04'; OUT=REP+f'assets/characters/{ID}/'
b=dict(np.load('/tmp/b5.npz')); h=np.load('/tmp/head4.npz'); z=np.load('/tmp/hd4.npz'); fr,pr,fm,pm=[z[k] for k in('fr','pr','fm','pm')]; hv,hf,cx,zr,ps,ft,pt,l=[h[k] for k in('hv','hf','cx','zr','ps','ft','pt','l')]
_,f,g=load(); vt,ftx=load_uv(); Vh=b['Vh']; Wa=b['Wa']; J=b['J']; ss=lambda a,c,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(c-a),0,1))
# ---- mesh with UVs: skin keeps MakeHuman's unwrap, eyeballs get their own tiles
key={tuple(q):i for i,q in enumerate(map(tuple,f))}; fi=np.array([key[tuple(q)] for q in hf]); sel=g[fi]; uvq=vt[ftx[fi]].copy(); sk_=sel=='body'
lo,hi=uvq[sk_].reshape(-1,2).min(0),uvq[sk_].reshape(-1,2).max(0); print('uv box',lo,hi); uvq[sk_]=(uvq[sk_]-lo)/(hi-lo)*[.98,.88]+[.01,.11]
eyew=np.zeros(len(fi),int)
for k,e in enumerate('lr'):
    m=sel==f'helper-{e}-eye'; p=hv[hf[m]]; c=p.reshape(-1,3).mean(0); r=np.ptp(p.reshape(-1,3)[:,0])/2; fwd=p[:,:,2].mean(1)>c[2]; uvq[m]=np.clip((p[:,:,:2]-c[:2])/r*.5+.5,0,1)*[.09,.09]+[.01+.12*k,.01]
    bi=np.where(m)[0][~fwd]; uvq[bi]=[.30,.05]; eyew[m]=1
corner=np.column_stack([hf.reshape(-1),np.round(uvq.reshape(-1,2)*1e5).astype(int)]); u,ix,inv=np.unique(corner,axis=0,return_index=True,return_inverse=True); hu=uvq.reshape(-1,2)[ix].copy(); hu[:,1]=1-hu[:,1]; vi=u[:,0]; qd=inv.reshape(-1,4); ht_=tris(qd); hp=hv[vi]; nn=normals(hv,tris(hf))[vi]
N=2048; tid,bc=raster(np.column_stack([hu*N-.5,np.zeros(len(hu))]),ht_,N,N); m=tid>=0; cc=ht_[tid[m]]; B_=bc[m][...,None]; po=(hp[cc]*B_).sum(1); no=(nn[cc]*B_).sum(1); no/=np.linalg.norm(no,axis=1,keepdims=True)+1e-9; iseye=np.isin(tid[m]%len(qd),np.where(eyew)[0]); print('cover',m.mean())
def fill(im,mk,er=3): fg=nd.binary_erosion(mk>150,iterations=er); ix=nd.distance_transform_edt(~fg,return_distances=False,return_indices=True); return im[ix[0],ix[1]]
def rm(im,x,y): return np.concatenate([cv2.remap(im,x[i:i+30000].astype('f4')[None],y[i:i+30000].astype('f4')[None],cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)[0] for i in range(0,len(x),30000)]).astype('f4')
# the shirt collar in the photo must not end up on the neck
skn=lambda im,mk,y1,ch: None
Ff=fill(fr,fm); cy=int(l[152,1]); neck=np.median(fr[cy+38:cy+48,int(cx)-40:int(cx)+40].reshape(-1,3),0); yc=cy+44
Pf=fill(pr,np.where(np.arange(pr.shape[0])[:,None]<pt+(cy+70-ft)*ps,pm,0),4)
a=np.abs(po[:,0]); prx=zr-po[:,2]*ps; pry=pt+(-po[:,1]-ft)*ps; P_=rm(Pf,prx,np.minimum(pry,pt+(cy+55-ft)*ps)); 
side=ss(.62,.30,np.abs(no[:,2]))*ss(30,60,a); side=np.maximum(side,ss(.15,-.10,no[:,2])); side=np.where(po[:,2]>90,side*ss(115,60,po[:,2]),side)
yb=l[8,1]; side=np.maximum(side,ss(98,118,a)*ss(-(yb-5),-(yb+15),po[:,1])*ss(120,95,po[:,2])); topw=ss(.45,.75,no[:,1])*ss(-(l[10,1]-14),-(l[10,1]-60),po[:,1]) # crown: hair direction taken from the side view
T_=rm(Pf,205+np.abs((prx-205)%160-80)*1.0,pt+16+a*.40*ps); back=ss(-.55,-.85,no[:,2]); K_=rm(Pf,np.clip(zr-(po[:,2].min()+18+np.abs(po[:,0])*.5)*ps,0,pr.shape[1]-1),np.minimum(pry,pt+(cy-10-ft)*ps))
under=ss(-.35,-.75,no[:,1])
def bake(front):
    x=po[:,0]+cx; y=-po[:,1]; F_=rm(front,x,np.minimum(y,yc)); band=(side>.4)&(side<.6)&(po[:,1]<-yb)&(po[:,1]>-l[152,1]); gn=np.clip(np.median(F_[band],0)/np.median(P_[band],0),.8,1.25)
    c=F_*(1-side[:,None])+P_*gn*side[:,None]; c=c*(1-back[:,None])+K_*gn*back[:,None]; c=c*(1-topw[:,None])+T_*gn*topw[:,None]
    nk=ss(-(cy+24),-(cy+46),po[:,1])[:,None]*ss(-.4,.2,no[:,2])[:,None]; c=c*(1-nk)+neck*nk
    e=iseye; c[e]=rm(front,x[e],y[e]); im=np.zeros((N,N,3),'f4'); im[m]=c; ix=nd.distance_transform_edt(~m,return_distances=False,return_indices=True); return np.clip(im[ix[0],ix[1]],0,255).astype('u1')
neutral=bake(Ff); faces={'neutral':neutral}
ex=cv2.imread(fs[17]) if 'fs' in globals() else cv2.imread(sorted(glob.glob(REP+'source_refs/character_sheets/grok_*.jpg'))[17]); H_,W_=ex.shape[:2]; ANC=[33,133,362,263,168,6,197,195,5,4]
OV=[10,338,297,332,284,251,389,356,454,323,361,288,397,365,379,378,400,377,152,148,176,149,150,136,172,58,132,93,234,127,162,21,54,103,67,109]
for nm,i in(('angry',2),('happy',9),('hurt',4)):
    c,r=i%6,i//6; ce=cv2.resize(ex[r*H_//2:(r+1)*H_//2,c*W_//6:(c+1)*W_//6],None,fx=2,fy=2,interpolation=3); le,_=lms(ce)
    if le is None: faces[nm]=neutral; print('no face',nm); continue
    M,_=cv2.estimateAffinePartial2D(le[ANC,:2].astype('f4'),l[ANC,:2].astype('f4'),method=cv2.LMEDS); w=cv2.warpAffine(ce,M,(fr.shape[1],fr.shape[0]),flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
    msk=np.zeros(fr.shape[:2],'u1'); cv2.fillPoly(msk,[l[OV,:2].astype(int)],255); m2=np.zeros_like(msk); cv2.fillPoly(m2,[(le[OV,:2]@M[:,:2].T+M[:,2]).astype(int)],255); msk&=m2; msk=cv2.GaussianBlur(cv2.erode(msk,np.ones((23,23),'u1')),(0,0),9)[...,None]/255.
    s_=msk[...,0]>.7; gn=np.clip(Ff[s_].mean(0)/w[s_].mean(0),.75,1.3); faces[nm]=bake(np.clip(Ff*(1-msk)+w*gn*msk,0,255).astype('u1'))
# the sheet is a bright flat-lit photo: bring skin back to its own tone and give the greying beard its depth
def tone(q):
    c=q[m].astype('f4'); y=-po[:,1]; lum=c@np.array([.11,.59,.30],'f4'); warm=(c[:,2]-c[:,0])/(lum+1); reg=np.maximum(ss(l[2,1]-6,l[2,1]+10,y),ss(l[6,1],l[4,1],y)*ss(62,80,np.abs(po[:,0])))*ss(cy+62,cy+34,y); lipd=np.hypot(po[:,0]/((l[291,0]-l[61,0])*.52),(y-(l[13,1]+l[14,1])/2)/max(12,(l[17,1]-l[0,1])*.50)); reg=reg*ss(.9,1.15,lipd)
    bm=reg*ss(.42,.20,warm); im=np.zeros((N,N),'f4'); wt=np.zeros((N,N),'f4'); im[m]=lum; wt[m]=1; lo_=nd.gaussian_filter(im,7)/(nd.gaussian_filter(wt,7)+1e-3); det=(lum/(lo_[m]+1)).clip(.5,1.6)
    sk=255*(c/255)**1.16*np.array([.96,.97,.97],'f4'); hr=c*.80*(det**1.0)[:,None]; r=sk*(1-bm[:,None])+hr*bm[:,None]; r[iseye]=c[iseye]*.92; o=np.zeros((N,N,3),'f4'); o[m]=r; ix=nd.distance_transform_edt(~m,return_distances=False,return_indices=True); return np.clip(o[ix[0],ix[1]],0,255).astype('u1')
faces={k:tone(q) for k,q in faces.items()}; neutral=faces['neutral']
for k,q in faces.items(): cv2.imwrite(f'{OUT}face_{k}.webp',q,[cv2.IMWRITE_WEBP_QUALITY,92])
cv2.imwrite(OUT+'body.webp',b['atl'].astype('u1'),[cv2.IMWRITE_WEBP_QUALITY,92]); d=np.clip(b['dn']*255,0,255).astype('u1'); cv2.imwrite(OUT+'body_d.webp',d[...,[2,1,0,3]],[cv2.IMWRITE_WEBP_QUALITY,101])
# ---- GLB: neck skin follows chest and neck, the skull is rigid
wh=Wa[vi]; pos=Vh[vi]; hn=normals(Vh,tris(hf))[vi]; low=wh[:,4]<.05; pos=pos-hn*(low*.010)[:,None]; yv=-hv[vi][:,1]; xv=hv[vi][:,0]; mc_=(l[13,1]+l[14,1])/2; bw=ss(mc_-25,mc_+20,yv)*ss(cy+34,cy+4,yv)*ss(1.0,1.7,np.hypot(xv/((l[291,0]-l[61,0])*.52),(yv-mc_)/26))*ss(-.3,.1,hn[:,2]); pos=pos+hn*(bw*.0065)[:,None]
xe=np.abs(hv[vi][:,0]); ey=-hv[vi][:,1]
eh=np.load('/tmp/head4.npz')['ear']; em=(np.isin(vi,eh) if eh.dtype.kind in 'iu' and eh.size>8 else (eh[vi] if eh.shape[0]==len(hv) else np.zeros(len(vi)))).astype(float); print('ear verts',int((em>0).sum()))
for s_ in(1,-1):
    q=(em>0)&(hv[vi][:,0]*s_>0)
    if q.sum()<20: continue
    c_=pos[q].mean(0); root=np.abs(pos[q][:,0]).min(); lift=np.clip((np.abs(pos[q][:,0])-root)/.012,0,1)[:,None]; pos[q]=pos[q]+(pos[q]-c_)*np.array([.10,.17,.17])*lift
def top4(W): i=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,i,1); w=w/w.sum(1,keepdims=True); i=np.where(w>0,i,0); return i.astype('u1'),w.astype('f4')
fr_=lambda t:t.astype('u4')
buf=b'';bv=[];ac=[]
def acc(a,ct,ty,tg=None,mm=False):
    global buf
    buf+=b'\0'*(-len(buf)%4); bv.append({k:x for k,x in dict(buffer=0,byteOffset=len(buf),byteLength=a.nbytes,target=tg).items() if x is not None}); buf+=a.tobytes(); q=dict(bufferView=len(bv)-1,componentType=ct,count=len(a) if ty!='SCALAR' else a.size,type=ty)
    if mm: q['min']=a.min(0).tolist();q['max']=a.max(0).tolist()
    ac.append(q); return len(ac)-1
def prim(p,n,u,W,t,mt): j,w=top4(W); return dict(attributes=dict(POSITION=acc(p.astype('f4'),5126,'VEC3',34962,True),NORMAL=acc((n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-9)).astype('f4'),5126,'VEC3',34962),TEXCOORD_0=acc(u.astype('f4'),5126,'VEC2',34962),JOINTS_0=acc(j,5121,'VEC4',34962),WEIGHTS_0=acc(w,5126,'VEC4',34962)),indices=acc(fr_(t).ravel(),5125,'SCALAR',34963),material=mt)
pb=prim(b['V'],b['N'],b['U'],b['W'],b['T'],0); ph=prim(pos,hn,hu,wh,ht_,1); ibm=np.tile(np.eye(4,dtype='f4'),(17,1,1)); ibm[:,3,:3]=-J
nodes=[dict(name=n,translation=(J[i]-(J[PA[i]] if PA[i]>=0 else 0)).tolist()) for i,n in enumerate(BN)]
for i,p in enumerate(PA):
    if p>=0: nodes[p].setdefault('children',[]).append(i)
sk=dict(joints=list(range(17)),inverseBindMatrices=acc(ibm.reshape(17,16),5126,'MAT4'),skeleton=0); nodes+=[dict(name='Body',mesh=0,skin=0),dict(name='Head',mesh=1,skin=0),dict(name=ID,children=[0,17,18])]
G=dict(asset=dict(version='2.0',generator='battle-bakait hd builder'),scene=0,scenes=[dict(nodes=[19])],nodes=nodes,meshes=[dict(name='Body',primitives=[pb]),dict(name='Head',primitives=[ph])],skins=[sk],materials=[dict(name=n,pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.9)) for n in('body','head')],accessors=ac,bufferViews=bv,buffers=[dict(byteLength=0)])
buf+=b'\0'*(-len(buf)%4); G['buffers'][0]['byteLength']=len(buf); js=json.dumps(G,separators=(',',':')).encode(); js+=b' '*(-len(js)%4)
open(f'{OUT}{ID}.glb','wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(buf),0x4E4942)+buf); print('tris',len(b['T'])+len(ht_))
cv2.imwrite('/tmp/s6.jpg',np.hstack([cv2.resize(neutral,(1000,1000)),cv2.resize(b['atl'].astype('u1'),(1000,1000)),cv2.resize(d[...,[2,1,0]],(1000,1000))]))
