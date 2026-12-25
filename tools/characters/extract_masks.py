"""Step 1. Cuts foreground masks from the sheets. usage: extract_masks.py <isnet.onnx> <workdir>
CHAR_01's clean turnaround is a crop of CHAR_01_SHEET_A_Turnaround.png."""
import glob,sys,os,json,numpy as np,cv2,onnxruntime as ort
R=os.path.abspath(os.path.dirname(__file__)+'/../..'); S=R+'/source_refs/character_sheets/'
W=sys.argv[2]; os.makedirs(W,exist_ok=True)
s=ort.InferenceSession(sys.argv[1],providers=['CPUExecutionProvider'])
def seg(im):
    h,w=im.shape[:2]; x=cv2.resize(cv2.cvtColor(im,cv2.COLOR_BGR2RGB),(1024,1024)).astype('f4'); x=x/x.max()-0.5
    y=s.run(None,{s.get_inputs()[0].name:x.transpose(2,0,1)[None]})[0][0,0]; y=(y-y.min())/(y.max()-y.min())
    return (cv2.resize(y,(w,h))*255).astype('u1')
fs=sorted(glob.glob(S+'grok_*.jpg')); C=json.load(open(R+'/tools/characters/config.json'))
for c,k in enumerate(C):
    im=cv2.imread(S+k['turn'] if 'turn' in k else fs[c*5+1]); m=seg(im)
    for v in ('front','back','side'):           # second pass on each view for finer edges
        a,b=k[v]; m[:,a:b]=np.maximum(m[:,a:b]//2+m[:,a:b]//4, seg(im[:,a:b]))
    cv2.imwrite(f'{W}/turn{c}.png',im); cv2.imwrite(f'{W}/turn{c}_m.png',m)
    a=cv2.imread(fs[c*5]); cv2.imwrite(f'{W}/front{c}.png',a[:,560:1240]); cv2.imwrite(f'{W}/front{c}_m.png',seg(a[:,560:1240]))
    p=a[:480,1270:]; cv2.imwrite(f'{W}/prof{c}.png',p); cv2.imwrite(f'{W}/prof{c}_m.png',seg(p))
