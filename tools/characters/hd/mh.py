"""MakeHuman CC0 base body: loading, body-type targets, bone mapping, posing, small software renderer."""
import json,os,struct,numpy as np,numba as nb
D=os.environ.get('MH_DATA','/home/user/makehumancommunity/makehuman/makehuman/data')
BN=["hips","spine","chest","neck","head","upper_arm_l","lower_arm_l","hand_l","upper_arm_r","lower_arm_r","hand_r","thigh_l","shin_l","foot_l","thigh_r","shin_r","foot_r"]
PA=[-1,0,1,2,3,2,5,6,2,8,9,0,11,12,0,14,15]
def load():
    v=[];f=[];g=[];cur='';names=[]
    for l in open(D+'/3dobjs/base.obj'):
        if l[:2]=='v ': v.append([float(x) for x in l.split()[1:4]])
        elif l[:2]=='g ': cur=l[2:].strip()
        elif l[:2]=='f ': f.append([int(x.split('/')[0])-1 for x in l.split()[1:5]]); g.append(cur)
    return np.array(v),np.array(f),np.array(g)
def target(n):
    a=np.array([l.split() for l in open(f'{D}/targets/{n}.target') if l.strip() and l[0]!='#'],float).reshape(-1,4); return a[:,0].astype(int),a[:,1:4]
def morph(v,parts):
    v=v.copy()
    for n,w in parts:
        if abs(w)<1e-4: continue
        i,d=target(n); np.add.at(v,i,d*w)
    return v
def rig(): 
    d=json.load(open(D+'/rigs/default.mhskel')); w=json.load(open(D+'/rigs/default_weights.mhw'))['weights']; return d,w
def bone17(n):
    s='_l' if n.endswith('.L') else '_r'; b=n.split('.')[0]
    if b in('root','spine05') or b.startswith('pelvis'): return 'hips'
    if b in('spine04','spine03'): return 'spine'
    if b in('spine02','spine01') or b.startswith(('breast','clavicle','shoulder')): return 'chest'
    if b.startswith('neck'): return 'neck'
    if b.startswith('upperarm'): return 'upper_arm'+s
    if b.startswith('lowerarm'): return 'lower_arm'+s
    if b.startswith(('wrist','metacarpal','finger')): return 'hand'+s
    if b.startswith('upperleg'): return 'thigh'+s
    if b.startswith('lowerleg'): return 'shin'+s
    if b.startswith(('foot','toe')): return 'foot'+s
    return 'head'
def weights(w,n):
    W=np.zeros((n,17))
    for b,l in w.items():
        a=np.array(l); np.add.at(W[:,BN.index(bone17(b))],a[:,0].astype(int),a[:,1])
    return W
def rot(a,b): # shortest rotation a->b
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);c=np.cross(a,b);d=a@b
    K=np.array([[0,-c[2],c[1]],[c[2],0,-c[0]],[-c[1],c[0],0]]); return np.eye(3)+K+K@K/(1+d)
def axis(ax,t):
    ax=ax/np.linalg.norm(ax); K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]); return np.eye(3)+np.sin(t)*K+(1-np.cos(t))*K@K
def tris(q): return np.vstack([q[:,[0,1,2]],q[:,[0,2,3]]])
def normals(v,t):
    n=np.zeros_like(v); c=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]])
    for k in range(3): np.add.at(n,t[:,k],c)
    return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-12)
@nb.njit(cache=True)
def raster(p,t,w,h):
    """p: xy pixels + depth (bigger = nearer). returns tri id, barycentrics"""
    Z=np.full((h,w),-1e18); T=np.full((h,w),-1,np.int32); B=np.zeros((h,w,3),np.float32)
    for i in range(len(t)):
        a=p[t[i,0]];b=p[t[i,1]];c=p[t[i,2]]; d=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
        if abs(d)<1e-12: continue
        x0=max(0,int(np.floor(min(a[0],b[0],c[0])))); x1=min(w-1,int(np.ceil(max(a[0],b[0],c[0])))); y0=max(0,int(np.floor(min(a[1],b[1],c[1])))); y1=min(h-1,int(np.ceil(max(a[1],b[1],c[1]))))
        for y in range(y0,y1+1):
            for x in range(x0,x1+1):
                u=((b[0]-x)*(c[1]-y)-(b[1]-y)*(c[0]-x))/d; v=((c[0]-x)*(a[1]-y)-(c[1]-y)*(a[0]-x))/d; q=1-u-v
                if u<-1e-6 or v<-1e-6 or q<-1e-6: continue
                z=u*a[2]+v*b[2]+q*c[2]
                if z>Z[y,x]: Z[y,x]=z; T[y,x]=i; B[y,x,0]=u; B[y,x,1]=v; B[y,x,2]=q
    return T,B
def view(v,t,yaw,w,h,sc,cx,cy,col=None):
    """shaded picture, orthographic; sc px per unit; (cx,cy) world centre"""
    c,s=np.cos(yaw),np.sin(yaw); R=np.array([[c,0,-s],[0,1,0],[s,0,c]]); q=v@R.T
    p=np.stack([w/2+(q[:,0]-cx)*sc,h/2-(q[:,1]-cy)*sc,q[:,2]],1); T,B=raster(p,t,w,h); m=T>=0
    n=normals(q,t); N=(n[t[T[m]]]*B[m][...,None]).sum(1); L=np.clip(N@np.array([.35,.5,.79]),0,1)*.8+.2
    im=np.full((h,w,3),60.,'f4'); base=np.array([150,170,205.]) if col is None else (col[t[T[m]]]*B[m][...,None]).sum(1); im[m]=base*L[:,None]; return im.astype('u1'),T,B
def load_uv():
    vt=[];ft=[]
    for l in open(D+'/3dobjs/base.obj'):
        if l[:3]=='vt ': vt.append([float(x) for x in l.split()[1:3]])
        elif l[:2]=='f ': ft.append([int(x.split('/')[1])-1 for x in l.split()[1:5]])
    return np.array(vt),np.array(ft)
def clip(V,A,T,s):
    """keep the part of the triangles where s>0. A: extra per-vertex columns"""
    V=list(V);A=list(A);s=list(s);out=[];C={}
    def cut(i,j):
        k=(min(i,j),max(i,j))
        if k not in C:
            u=s[i]/(s[i]-s[j]); C[k]=len(V); V.append(V[i]+(V[j]-V[i])*u); A.append(A[i]+(A[j]-A[i])*u); s.append(0.)
        return C[k]
    for t in T:
        p=[]
        for a,b in((0,1),(1,2),(2,0)):
            i,j=t[a],t[b]
            if s[i]>0: p.append(i)
            if (s[i]>0)!=(s[j]>0): p.append(cut(i,j))
        for k in range(1,len(p)-1): out.append((p[0],p[k],p[k+1]))
    V,A,out=np.array(V),np.array(A),np.array(out); u,inv=np.unique(out,return_inverse=True); rim=np.array(sorted(C.values())); m=-np.ones(len(V),int); m[u]=np.arange(len(u)); return V[u],A[u],inv.reshape(-1,3),m[rim][m[rim]>=0]
def smooth(V,T,n,w=.5,fix=None):
    from scipy.sparse import coo_matrix
    E=np.vstack([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]);E=np.vstack([E,E[:,::-1]]); M=coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),(len(V),)*2).tocsr(); M.data[:]=1; d=np.asarray(M.sum(1)).ravel()[:,None]; iso=d[:,0]<.5; d=d+1e-9; fix=iso if fix is None else (iso|fix)
    V=V.copy()
    for i in range(n):
        for k in(w,-w*1.04):
            q=V+k*(M@V/d-V)
            if fix is not None: q[fix]=V[fix]
            V=q
    return V
