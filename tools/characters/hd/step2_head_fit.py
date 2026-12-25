import sys; sys.path.insert(0,'/home/user/Battle-bakait/tools/characters/hd')
exec(open('/home/user/Battle-bakait/tools/characters/hd/step1_landmarks.py').read().split("fs=sorted")[0])
from scipy.interpolate import RBFInterpolator as RB
from scipy import ndimage as nd
z=np.load('/tmp/hd4.npz'); fr,pr,fm,pm,l=[z[k] for k in('fr','pr','fm','pm','l')]; v=np.load('/tmp/base_m.npy'); _,f,g=load(); W0=weights(rig()[1],len(v))
EAR=(247,187,309,281) # profile ear box, sheet pixels
hf=f[np.isin(g,['body','helper-l-eye','helper-r-eye'])]; hf=hf[(v[hf][:,:,1].min(1)>5.2)&(np.abs(v[hf][:,:,0]).max(1)<1.6)]
ids=np.unique(hf); t=tris(hf); col=np.tile(np.array([140,165,205.]),(len(v),1))
for e in 'lr':
    q=np.unique(f[g==f'helper-{e}-eye']); c=v[q].mean(0); col[q]=235; d=np.hypot(*(v[q]-c)[:,:2].T); col[q[(d<.055*np.ptp(v[q],0)[0]*5)&(v[q][:,2]>c[2])]]=30
im,T,B=view(v,t,0,900,1100,430,0,7.25,col); lm,_=lms(im)
S=np.full((478,3),np.nan)
for i,p in enumerate(lm[:478]):
    x,y=int(round(p[0])),int(round(p[1]))
    if 0<=x<900 and 0<=y<1100 and T[y,x]>=0: S[i]=(v[t[T[y,x]]]*B[y,x][:,None]).sum(0)
ear=[]
N0=normals(v,t)
for sd_ in'lr':
    i,d=target(f'ears/{sd_}-ear-rot-forward' if os.path.exists(D+'/targets/ears/l-ear-rot-forward.target') else f'ears/{sd_}-ear-scale-incr'); d=np.linalg.norm(d,axis=1); CORE=globals().setdefault('CORE',[]); CORE.append(i[d>.42*d.max()]); i=i[d>.12*d.max()]; ear.append(i); print(sd_,len(i),v[i].min(0),v[i].max(0))
ear=np.intersect1d(np.concatenate(ear),ids)
# profile <-> front scale: hair top, nose tip
ft=np.where((fm>128).any(1))[0][0]; pt=np.where((pm>128).any(1))[0][0]; edge=np.array([(np.where(r>128)[0][:1].tolist() or [999])[0] for r in pm]); back=np.array([(np.where(r>128)[0][-1:].tolist() or [0])[0] for r in pm])
py=np.arange(150,300)[np.argmin(edge[150:300])]; ps=(py-pt)/(l[4,1]-ft); f2p=lambda y:pt+(y-ft)*ps; print('scale',ps,'nose',py,'ear rows front',(EAR[1]-pt)/ps+ft,(EAR[3]-pt)/ps+ft)
edge=nd.gaussian_filter1d(edge.astype(float),1.2); cx=(l[33,0]+l[263,0])/2*.5+l[168,0]*.5; zr=(EAR[0]+EAR[2])/2 # depth origin: ear centre
zp=lambda y:(zr-np.interp(f2p(y),np.arange(len(edge)),edge))/ps
MID=[10,151,9,8,168,6,197,195,5,4,1,2,164,0,17,18,200,199,175,152]
A=np.stack([l[:,0]-cx,-l[:,1]],1); zm=-l[:,2]; k=np.polyfit(zm[MID],zp(l[MID,1]),1); print('depth fit',k); o=np.argsort(l[MID,1]); my=l[MID,1][o]; mz=zm[MID][o]
Z=zp(l[:,1])+k[0]*(zm-np.interp(l[:,1],my,mz)); sd=np.abs(l[:,0]-cx)/90; 
for i_,k_ in((152,1),(148,.95),(377,.95),(176,.8),(400,.8),(149,.55),(378,.55),(175,.55),(171,.5),(396,.5)): A[i_,1]-=22*k_
D3=np.column_stack([A,Z]); D3[468:]=np.nan
ok=np.isfinite(S).all(1)&np.isfinite(D3).all(1); ok&=~np.isin(np.arange(478),[13,14,312,311,82,81,78,308,317,87,402,178,95,88,324,318,80,310,191,415]); ok[[13]]=np.isfinite(S[13]).all()
NL=np.full((478,3),0.)
for i,p in enumerate(lm[:478]):
    x,y=int(round(p[0])),int(round(p[1]))
    if 0<=x<900 and 0<=y<1100 and T[y,x]>=0: NL[i]=(N0[t[T[y,x]]]*B[y,x][:,None]).sum(0)
ok&=NL[:,2]>.55; print('landmarks',ok.sum())
# ears
e=v[ear]; Es=[];Ed=[]
ey=lambda y:-((y-pt)/ps+ft); ez=lambda x:(zr-x)/ps; fmx=[np.where(fm[int(-ey(230))]>128)[0][[0,-1]]][0]
for s_ in(1,-1):
    q=ear[v[ear][:,0]*s_>0]; p=v[q]; cr=np.concatenate(CORE); cr=cr[v[cr][:,0]*s_>0]; lo,hi=v[cr].min(0),v[cr].max(0); lo[0],hi[0]=p[:,0].min(),p[:,0].max(); print('ear core',lo,hi)
    for i in range(0,len(q),max(1,len(q)//24)):
        a=(p[i]-lo)/(hi-lo); ax=a[0] if s_>0 else 1-a[0]; out=abs((fmx[1] if s_>0 else fmx[0])-cx); inn=out-26
        Es.append(p[i]); Ed.append([s_*(inn+ax*26),ey(EAR[3])+a[1]*(ey(EAR[1])-ey(EAR[3])),ez(EAR[2])+a[2]*(ez(EAR[0])-ez(EAR[2]))])
src=[S[ok],np.array(Es)]; dst=[D3[ok],np.array(Ed)]
sm=[np.full(ok.sum(),.6),np.full(len(Es),.05)]
def fit(): 
    a,b,s_=np.vstack(src),np.vstack(dst),np.concatenate(sm); _,u=np.unique(np.round(a,3),axis=0,return_index=True); return RB(a[u],b[u],kernel='linear',degree=1,smoothing=s_[u])
noear=np.setdiff1d(ids[W0[ids,4]>.5],ear); hv=v.copy()
yb=l[8,1]; ear_t,ear_b=-ey(EAR[1])-6,-ey(EAR[3])+6
mk=nd.gaussian_filter((fm>128).astype(float),1.5)>.5; ext=np.array([np.where(r)[0][[0,-1]] if r.any() else [0,0] for r in mk],float)
for s_ in(0,1): r=np.arange(len(ext)); b_=(r>ear_t)&(r<ear_b); ext[b_,s_]=np.interp(r[b_],[ear_t,ear_b],[ext[int(ear_t)-1,s_],ext[int(ear_b)+1,s_]])
bot=l[152,1]+20
def ray(x0,y0,dx,dy,inside):
    r=5.
    while inside(x0+dx*r,y0+dy*r): r+=.5
    return r
infr=lambda x,y:0<=int(y)<bot+20 and ext[int(y),0]<x<ext[int(y),1]
pmk=nd.gaussian_filter((pm>128).astype(float),1.5)>.5
inpr=lambda x,y:0<=int(y)<pm.shape[0] and 0<=int(x)<pm.shape[1] and pmk[int(y),int(x)]
for it in range(4):
    hv=v.copy(); F=fit(); hv[ids]=F(v[ids]); p=hv[noear]; Cs=[];Cd=[]
    c=np.array([0,-yb]); th=np.arctan2(p[:,1]-c[1],p[:,0]-c[0]); R_=np.hypot(p[:,0]-c[0],p[:,1]-c[1])
    for a in np.radians(np.arange(-48,229,7)):
        q=np.where(np.abs((th-a+np.pi)%(2*np.pi)-np.pi)<.07)[0]
        if not len(q): continue
        i=q[np.argmax(R_[q])]; r=ray(cx,yb,np.cos(th[i]),-np.sin(th[i]),infr); d=p[i].copy(); d[:2]=c+r*np.array([np.cos(th[i]),np.sin(th[i])]); Cs.append(v[noear[i]]); Cd.append(d)
    # side outline: crown, back of head, nape
    zc=(zr-(back[int(f2p(yb))]*.5+edge[int(f2p(yb))]*.5))/ps; c=np.array([zc,-yb]); m=np.abs(p[:,0])<14; pp=p[m]; pi_=noear[m]; th=np.arctan2(pp[:,1]-c[1],-(pp[:,2]-c[0])); R_=np.hypot(pp[:,2]-c[0],pp[:,1]-c[1])
    for a in np.radians(np.arange(-42,146,7)):
        q=np.where(np.abs(th-a)<.07)[0]
        if not len(q): continue
        i=q[np.argmax(R_[q])]; r=ray(zr-c[0]*ps,f2p(yb),np.cos(th[i])*ps,-np.sin(th[i])*ps,inpr); d=pp[i].copy(); d[2]=c[0]-np.cos(th[i])*r; d[1]=c[1]+np.sin(th[i])*r; Cs.append(v[pi_[i]]); Cd.append(d)
    # neck: width from the front, depth from the side
    for yy in(bot+34,bot+50):
        nk=ids[(np.abs(hv[ids][:,1]+yy)<9)&(W0[ids,3]>.2)]
        if len(nk)<6: continue
        q=hv[nk]; xa,xb=ext[int(yy)]; P0=int(f2p(yy)); fz=(zr-edge[P0])/ps; bz=(zr-min(back[P0],back[int(f2p(bot))]+6))/ps
        lo,hi=q.min(0),q.max(0)
        for i in range(0,len(nk),3):
            a=(q[i]-lo)/(hi-lo); Cs.append(v[nk[i]]); Cd.append([(xa-cx)*.97+a[0]*(xb-xa)*.97,q[i][1],bz+a[2]*(fz-bz)])
    src=src[:2]+[np.array(Cs)]; dst=dst[:2]+[np.array(Cd)]; sm=sm[:2]+[np.full(len(Cs),.3)]
hv=v.copy(); hv[ids]=fit()(v[ids]); print('top',hv[ids][:,1].max(),-ft)
np.savez('/tmp/head4.npz',hv=hv,ids=ids,hf=hf,cx=cx,zr=zr,ps=ps,ft=ft,pt=pt,l=l,ear=ear)
# preview: photo projected straight from the front
c2=np.zeros((len(v),3)); x=np.clip(hv[:,0]+cx,0,fr.shape[1]-1); y=np.clip(-hv[:,1],0,fr.shape[0]-1); c2[:]=fr[y.astype(int),x.astype(int)]
o=[view(hv,t,a,560,760,1.1,[0,0,130][(a>.5)+(a>1)],-300,c_)[0] for c_,a in((None,0),(None,.6),(None,1.57),(c2,.35))]+[cv2.resize(fr,(560,733))]; o[-1]=np.vstack([o[-1],np.zeros((27,560,3),'u1')]); cv2.imwrite('/tmp/s3.jpg',np.hstack(o))
