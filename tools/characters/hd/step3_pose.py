import sys; sys.path.insert(0,'/home/user/Battle-bakait/tools/characters/hd')
from mh import *; import cv2; from scipy import ndimage as nd
REP='/home/user/Battle-bakait/'; ID='CHAR_04'; I=3; WK='/tmp/claude-0/s/195377494562/scratchpad/w/'
C=dict(cx=184,front=(16,352),side=(720,864),sleeve=388,hem=503,cuff=866,shoe=850,colb=213,colf=243)
v=np.load('/tmp/base_m.npy'); _,f,g=load(); rg,rw=rig(); W0=weights(rw,len(v)); jt=rg['joints']; Jm=lambda n,e='head':v[jt[f'{n}____{e}']].mean(0)
b=open(REP+f'assets/characters/{ID}/{ID}.glb','rb').read(); js=json.loads(b[20:20+struct.unpack_from('<I',b,12)[0]]); J=np.zeros((17,3))
for i in range(17): J[i]=np.array(js['nodes'][i]['translation'])+(J[PA[i]] if PA[i]>=0 else 0)
Jd=dict(zip(BN,J))
# ---- fists: curl every finger joint about its own hinge
full={}
for bn,l in rw.items(): full[bn]=np.array(l)
par={k:x['parent'] for k,x in rg['bones'].items()}
def under(b,r):
    while b: 
        if b==r: return True
        b=par[b]
    return False
vp=v.copy()
for sd,sg in(('.L',1),('.R',-1)):
    M4={}
    pn=np.cross(Jm('metacarpal1'+sd,'tail')-Jm('wrist'+sd),Jm('metacarpal4'+sd,'tail')-Jm('wrist'+sd)); pn/=np.linalg.norm(pn)
    mid=(Jm('finger3-3'+sd,'tail')-Jm('metacarpal2'+sd,'tail')); pn*=np.sign(pn@np.cross(np.cross(mid,pn),mid))*1
    hb=[k for k in full if under(k,'wrist'+sd)]; X={}
    def mat(b):
        if b in X: return X[b]
        if b=='wrist'+sd or b not in par: X[b]=(np.eye(3),np.zeros(3)); return X[b]
        R,t=mat(par[b]); a=0.; n=b.split('.')[0]
        if n.startswith('finger') : 
            k,j=n[6:].split('-'); a={'1':[.25,.55,.7],'2':[1.35,1.6,1.05],'3':[1.4,1.65,1.05],'4':[1.45,1.65,1.05],'5':[1.5,1.6,1.05]}[k][int(j)-1]
            d=Jm(b,'tail')-Jm(b); h=np.cross(d,pn)*CURL[sd]
            if k=='1': h=np.cross(d,(Jm('finger3-1'+sd)-Jm(b))); 
            Q=axis(h,a); jn=Jm(b); X[b]=(R@Q,R@(jn-Q@jn)+t)
        else: X[b]=(R,t)
        return X[b]
    # choose the curl direction that brings the fingertip to the palm, away from the back of the hand
    best=None
    for cs in(1,-1):
        CURL={sd:cs}; X={}; R,t=mat('finger3-3'+sd); tip=R@Jm('finger3-3'+sd,'tail')+t; th=Jm('finger1-3'+sd,'tail'); q=np.linalg.norm(tip-th)
        if best is None or q<best[0]: best=(q,cs)
    CURL={sd:best[1]}; X={}; num=np.zeros_like(v); den=np.zeros(len(v))
    for k in hb:
        R,t=mat(k); i=full[k][:,0].astype(int); w=full[k][:,1]; num[i]+=w[:,None]*(v[i]@R.T+t); den[i]+=w
    m=den>.02; vp[m]=(num[m]+(1-den[m])[:,None]*v[m]) if den.max()<=1.01 else num[m]/den[m,None]
v=vp
# ---- pose onto the game skeleton
H=dict(hips='root',spine='spine04',chest='spine02',neck='neck01',head='head')
S0=[('upper_arm_','upperarm01','lowerarm01'),('lower_arm_','lowerarm01','wrist'),('hand_','wrist',None),('thigh_','upperleg01','lowerleg01'),('shin_','lowerleg01','foot'),('foot_','foot',None)]
im=cv2.imread(WK+f'turn{I}.png'); mk=cv2.imread(WK+f'turn{I}_m.png',0); a_,b_=C['front']; F=np.zeros(mk.shape,bool); F[:,a_:b_]=mk[:,a_:b_]>120
top,bot=np.where(F.any(1))[0][[0,-1]]; S=1.72/(bot-top); px=lambda y:bot-y/S; wy=lambda p:(bot-p)*S; cx=C['cx']
tr={}; k0=(Jd['neck'][1]-Jd['thigh_l'][1])/(Jm('neck01')[1]-Jm('upperleg01.L')[1])
ys=[Jm('foot.L')[1],Jm('upperleg01.L')[1],Jm('upperarm01.L')[1],Jm('neck01')[1],Jm('head')[1]]; yt=[Jd['foot_l'][1],Jd['thigh_l'][1],Jd['upper_arm_l'][1]+.015,Jd['neck'][1],Jd['neck'][1]+k0*(Jm('head')[1]-Jm('neck01')[1])]
z0=Jm('upperleg01.L')[2]
sxT=Jd['upper_arm_l'][0]/Jm('upperarm01.L')[0]
def tors(p):
    y=np.interp(p[:,1],ys,yt); y=np.where(p[:,1]>ys[-1],yt[-1]+(p[:,1]-ys[-1])*k0,y); return np.column_stack([p[:,0]*(sxT*.6+k0*.4),y,(p[:,2]-z0)*k0])
V=np.zeros_like(v); acc=np.zeros(len(v)); w5=W0[:,:5].sum(1); V+=w5[:,None]*tors(v); acc+=w5
for sd,s in(('.L','l'),('.R','r')):
    Rp=None
    for n,h,tl in S0:
        a=Jm(h+sd); A=Jd[n+s]
        if tl: d0=Jm(tl+sd)-a; d1=Jd[{'upper_arm_':'lower_arm_','lower_arm_':'hand_','thigh_':'shin_','shin_':'foot_'}[n]+s]-A; R=rot(d0,d1); st=np.linalg.norm(d1)/np.linalg.norm(d0)
        else: 
            st=k0*1.0
            if n=='foot_': R=np.eye(3)
            else: R=Rp@axis(Jd['hand_'+s]-Jd['lower_arm_'+s],(1 if s=='l' else -1)*.0)
        d=d0/np.linalg.norm(d0) if tl else np.array([0,1.,0]); q=v-a; al=(q@d)[:,None]*d; loc=(q-al)*k0+al*st; w=W0[:,BN.index(n+s)]
        V+=w[:,None]*(loc@R.T+A); acc+=w; Rp=R
print('weights',acc[np.unique(f[np.isin(g,['body','helper-tights'])])].min(),'k0',k0)
V/=np.maximum(acc,1e-6)[:,None]
np.savez('/tmp/body4.npz',V=V,J=J,S=S,top=top,bot=bot)
o=[]
for a in(0,.7,1.57,3.14): 
    i1=view(V,tris(f[np.isin(g,['body'])]),a,420,1000,520,0,.88)[0]; o.append(i1)
fr=im[top-40:bot+40,a_-10:b_+10]; fr=cv2.resize(fr,None,fx=S*520,fy=S*520); q=np.zeros((1000,fr.shape[1],3),'u1'); q[:min(1000,fr.shape[0])]=fr[:1000]; o.append(q)
hl=np.array(Jd['hand_l']); 
for a in(0,1.57,-1.57,3.14):
    c,s=np.cos(a),np.sin(a); o.append(view(V,tris(f[np.isin(g,['body'])]),a,330,1000,1900,c*hl[0]-s*hl[2],hl[1]-.05)[0])
cv2.imwrite('/tmp/s4.jpg',np.hstack(o))
