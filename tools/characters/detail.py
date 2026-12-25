"""Bakes body_d.webp (RG normal, B roughness, A cavity) from each body texture: the shading already
drawn in the sheet art becomes relief, and plain cloth gets hanging folds. Colours are not changed.
usage: python3 -I detail.py <assets/characters>"""
import sys,cv2,numpy as np
G=lambda a,s,t=None:cv2.GaussianBlur(a,(0,0),s,sigmaY=t or s)
def noise(r,h,w,sx,sy):
    n=G(r.standard_normal((h,w)).astype('f4'),sx,sy); return n/(n.std()+1e-6)
for i in range(1,11):
    d=f'{sys.argv[1]}/CHAR_{i:02d}/'; im=cv2.imread(d+'body.webp'); H,W=im.shape[:2]; r=np.random.default_rng(i)
    L=cv2.cvtColor(im,cv2.COLOR_BGR2LAB)[...,0].astype('f4')/255; hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); h,s,v=[hsv[...,k].astype('f4') for k in range(3)]
    skin=((h>3)&(h<19)&(s>50)&(s<158)&(v>70)).astype('f4'); skin=G(cv2.morphologyEx(skin,cv2.MORPH_OPEN,np.ones((9,9))),3); dark=G((v<60).astype('f4'),3)
    y,x=np.mgrid[0:H,0:W].astype('f4'); wx=noise(r,H,W,60,90)*26; wy=noise(r,H,W,90,60)*22
    def fold(sx,sy,p): # ridged, warped noise: sharp crests and soft valleys like hanging cloth
        n=cv2.remap(noise(r,H,W,sx,sy),x+wx,y+wy,1,borderMode=cv2.BORDER_REFLECT); return np.power(1-np.clip(np.abs(n),0,1.6)/1.6,p)
    folds=G(fold(20,80,1.7)*1.5+fold(40,24,1.6)*1.1,2.6)
    art=np.clip(G(L,1.2)-G(L,14),-.12,.12)*26
    hgt=folds*2.9*(1-skin)*(1-.35*dark)+art*(1-.4*skin)+noise(r,H,W,.8,.8)*.015*(1-skin)+noise(r,H,W,1.6,1.6)*.03*skin
    gx=cv2.Sobel(hgt,cv2.CV_32F,1,0,ksize=3)/8; gy=cv2.Sobel(hgt,cv2.CV_32F,0,1,ksize=3)/8; k=2.4
    n=np.dstack([-gx*k,-gy*k,np.ones_like(gx)]); n/=np.linalg.norm(n,axis=2,keepdims=True)
    cav=np.clip(1+(hgt-G(hgt,10))*.12,.7,1); rough=np.clip(.86-.34*skin-.16*dark,.3,1)
    o=np.dstack([rough,n[...,1]*.5+.5,n[...,0]*.5+.5,cav]); cv2.imwrite(d+'body_d.webp',(np.clip(o,0,1)*255).astype('u1'),[cv2.IMWRITE_WEBP_QUALITY,92])
    print(i,round(float(skin.mean()),2))
