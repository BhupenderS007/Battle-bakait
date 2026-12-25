import sys; sys.path.insert(0,'/home/user/Battle-bakait/tools/characters/hd')
from mh import *; import cv2,glob,mediapipe as mp
from mediapipe.tasks import python as P; from mediapipe.tasks.python import vision as V
import onnxruntime as ort
L='/tmp/claude-0/s/195377494562/scratchpad/lm/'
LMK=V.FaceLandmarker.create_from_options(V.FaceLandmarkerOptions(base_options=P.BaseOptions(model_asset_path=L+'face.task'),num_faces=1,min_face_detection_confidence=.2,min_face_presence_confidence=.2,output_facial_transformation_matrixes=True))
def lms(im):
    r=LMK.detect(mp.Image(image_format=mp.ImageFormat.SRGB,data=np.ascontiguousarray(im[...,::-1])))
    if not r.face_landmarks: return None,None
    h,w=im.shape[:2]; return np.array([[p.x*w,p.y*h,p.z*w] for p in r.face_landmarks[0]]),r.facial_transformation_matrixes[0]
s=ort.InferenceSession(L+'isnet.onnx',providers=['CPUExecutionProvider'])
def seg(im):
    h,w=im.shape[:2]; x=cv2.resize(cv2.cvtColor(im,cv2.COLOR_BGR2RGB),(1024,1024)).astype('f4'); x=x/x.max()-.5
    y=s.run(None,{s.get_inputs()[0].name:x.transpose(2,0,1)[None]})[0][0,0]; y=(y-y.min())/(y.max()-y.min()); return (cv2.resize(y,(w,h))*255).astype('u1')
fs=sorted(glob.glob('/home/user/Battle-bakait/source_refs/character_sheets/grok_*.jpg'))
a=cv2.imread(fs[19]); print(a.shape); fr=a[4:640,4:490]; b=cv2.imread(fs[15]); pr=b[:480,1270:]
if 1:
    l,M=lms(cv2.resize(fr,None,fx=2,fy=2,interpolation=3)); print('front yaw',np.degrees(np.arctan2(M[0,2],M[2,2])),'pitch',np.degrees(np.arcsin(-M[1,2])))
    l2,M2=lms(pr); print('prof',None if M2 is None else np.degrees(np.arctan2(M2[0,2],M2[2,2])))
fm=seg(fr);pm=seg(pr); np.savez('/tmp/hd4.npz',fr=fr,pr=pr,fm=fm,pm=pm,l=l/2)
v,f,g=load(); M_='macrodetails/'
v=morph(v,[(M_+'caucasian-male-young',.35),(M_+'caucasian-male-old',.15),(M_+'asian-male-young',.35),(M_+'asian-male-old',.15),(M_+'universal-male-young-maxmuscle-averageweight',.8),(M_+'universal-male-old-averagemuscle-averageweight',.2)])
np.save('/tmp/base_m.npy',v); t=tris(f[np.isin(g,['body','helper-l-eye','helper-r-eye'])])
# eye paint so the detector sees a face
col=np.tile(np.array([140,165,205.]),(len(v),1))
for e in 'lr':
    q=np.unique(f[g==f'helper-{e}-eye']); c=v[q].mean(0); col[q]=235; d=np.hypot(*(v[q]-c)[:,:2].T); col[q[(d<.055*np.ptp(v[q],0)[0]*5)&(v[q][:,2]>c[2])]]=30
im,T,B=view(v,t,0,900,1100,430,0,7.25,col); lm,M3=lms(im); print('mh',None if lm is None else np.degrees(np.arctan2(M3[0,2],M3[2,2])))
for p in lm: cv2.circle(im,(int(p[0]),int(p[1])),2,(0,255,0),-1)
f2=cv2.resize(fr,None,fx=1.5,fy=1.5); 
for p in l: cv2.circle(f2,(int(p[0]*.75),int(p[1]*.75)),1,(0,255,0),-1)
o=np.zeros((1100,2700,3),'u1'); o[:1100,:900]=im; o[:954,900:1629]=f2; o[:480,1640:2162]=pr; o[500:980,1640:2162]=pm[...,None]; o[:636,2180:2666]=fm[...,None]; cv2.imwrite('/tmp/s2.jpg',o)
