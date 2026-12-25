"""How clearly do the fighters stand out? python3 tools/contrast.py prefix...   (film with mask=1 first)
dL: brightness step between fighter and the ring of picture around them. dE: full colour step (CIE76).
burnt: share of fighter pixels with no detail left. busy: colour strength of the background against the fighters'."""
import sys,glob,cv2,numpy as np
def one(pre):
    R=[]
    for b in sorted(glob.glob(pre+'_*_b.png')):
        A=cv2.imread(b.replace('_b.png','.jpg')); B=cv2.imread(b); h=A.shape[0]; d=np.abs(A.astype(int)-B).max(2)>26; d[:int(h*.2)]=0; d[int(h*.86):]=0
        d=cv2.morphologyEx(d.astype('u1'),cv2.MORPH_OPEN,np.ones((3,3))); d=cv2.morphologyEx(d,cv2.MORPH_CLOSE,np.ones((7,7)))
        n,l,st,_=cv2.connectedComponentsWithStats(d); 
        L=cv2.cvtColor(B.astype('f4')/255,cv2.COLOR_BGR2LAB); F=cv2.cvtColor(A.astype('f4')/255,cv2.COLOR_BGR2LAB)
        for i in range(1,n):
            if st[i,4]<h*h*.012: continue
            m=(l==i); ring=(cv2.dilate(m.astype('u1'),np.ones((41,41)))>0)&(d==0); f,r=F[m],L[ring]; c=lambda q:np.hypot(q[:,1],q[:,2]).mean()
            R.append([abs(np.median(f[:,0])-np.median(r[:,0])),np.linalg.norm(np.median(f,0)-np.median(r,0)),100*(A[m].min(1)>246).mean(),c(r)/max(c(f),1),np.median(f[:,0]),np.median(r[:,0])])
    return np.mean(R,0) if R else np.full(6,np.nan)
for p in sys.argv[1:]: print('%-14s dL %5.1f  dE %5.1f  burnt %4.1f%%  busy %4.2f  fighter L %4.0f  behind L %4.0f'%((p.split('/')[-1],)+tuple(one(p))))
