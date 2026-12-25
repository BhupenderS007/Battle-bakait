"""Finds torso/arm/leg runs per row of the front turnaround view and draws them for review."""
import glob,sys,json,numpy as np,cv2
from scipy import ndimage as nd
D=sys.argv[1]; R=sys.argv[2]
fs=sorted(glob.glob(R+'/source_refs/character_sheets/*.jpg'))
# centre x of front view, bounds, clean arm side (+1 = image right), all in 896-px scale
CFG=json.load(open(R+'/tools/characters/config.json'))
out=[]
for c in range(10):
    k=CFG[c]; im=cv2.imread(fs[c*5+1]); m=cv2.imread(f'{D}/mask/body{c}.png',0)>110
    x0,x1=[int(v*2) for v in k['front']]; cx=int(k['cx']*2); s=k['clean']
    v=im[:,x0:x1].copy(); mm=nd.binary_fill_holes(m[:,x0:x1]); cxl=cx-x0
    ys=np.where(mm[:,cxl-20:cxl+20].any(1))[0]; top,bot=np.where(mm.any(1))[0][[0,-1]]
    H=bot-top; pts=[]
    for y in range(top+int(.15*H),bot):
        r=mm[y]; line=r[cxl:] if s>0 else r[:cxl+1][::-1]
        off=np.where(~line)[0]
        if len(off)==0: continue
        a=off[0]; on=np.where(line[a:])[0]
        if len(on) and y<top+.62*H and a>5: pts.append((y,a,a+on[0]))
        cv2.circle(v,(cxl+s*a,y),0,(0,0,255),-1)
    for y,a,b in pts: v[y,cxl+s*a if s>0 else cxl-b:(cxl+b if s>0 else cxl-a)]=(0,255,0)
    print(c,'top',top,'bot',bot,'H',H,'armpit',(pts[0] if pts else None),'last',(pts[-1] if pts else None),len(pts))
    v[~mm]=v[~mm]//3; cv2.line(v,(cxl,0),(cxl,1007),(255,0,0),1)
    for g in range(0,1008,100): cv2.putText(v,str(g),(0,g+10),0,.4,(0,255,255),1)
    out.append(cv2.resize(v,(360,1008))[60:960])
cv2.imwrite(D+'/sc/p1.jpg',np.hstack(out[:5])); cv2.imwrite(D+'/sc/p2.jpg',np.hstack(out[5:]))
