"""Turns scene dumps of the user's browser build into merged, welded chunks for build.gd.
usage: python3 -I convert.py dump_dir out_dir texture_dir"""
import json,sys,base64,hashlib,os,numpy as np
src,out,tex=sys.argv[1:4]
F=lambda s,n:np.frombuffer(base64.b64decode(s),'<f4').reshape(-1,n)
srgb=lambda c:np.where(c<=.0031308,c*12.92,1.055*np.power(np.clip(c,1e-9,None),1/2.4)-.055)
def near(a,b): return abs(a[0]-b[0])+abs(a[1]-b[1])+abs(a[2]-b[2])<.1
for f in sorted(os.listdir(src)):
    id=f[:-5]; j=json.load(open(os.path.join(src,f))); names=[]
    for im in j['im']:
        raw=base64.b64decode(im['d'].split(',')[1]); n=hashlib.sha1(raw).hexdigest()[:10]+'.webp'; open(os.path.join(tex,n),'wb').write(raw); names.append(n)
    ch={}; crowd=[]; flames=[]; shafts=[]; cab=set()
    for m in j['m']:
        A={k:F(v[1],v[0]) for k,v in m['at'].items()}; M=np.array(m['mw']).reshape(4,4).T; P=A['position']; o=M[:3,3]; ix=np.frombuffer(base64.b64decode(m['ix']),'<u4').reshape(-1,3) if 'ix' in m else np.arange(len(P)).reshape(-1,3)
        if m['inst']:
            if 'pB' in A:
                T=np.frombuffer(base64.b64decode(m['im']),'<f4').reshape(-1,16); keep=(T[:,14]<3.5)&(m['mt']!='x'); crowd.append({'P':P,'B':A['pB'],'N':A['normal'],'c':A['cid'],'ix':ix,'T':T[keep],'cT':A['cT'][keep],'cS':A['cS'][keep]}); continue
            T=np.frombuffer(base64.b64decode(m['im']),'<f4').reshape(-1,16); IC=np.frombuffer(base64.b64decode(m['ic']),'<f4').reshape(-1,3) if 'ic' in m else np.ones((m['inst'],3)); n=len(P); PP=[];NN=[];CC=[];II=[]
            for i in range(m['inst']):
                t=T[i].reshape(4,4).T; PP.append(P@t[:3,:3].T+t[:3,3]); q=A['normal']@np.linalg.inv(t[:3,:3]); NN.append(q/np.linalg.norm(q,axis=1,keepdims=True)); CC.append(np.repeat(IC[i:i+1],n,0)); II.append(ix+i*n)
            P=np.concatenate(PP); A={'position':P,'normal':np.concatenate(NN),'color':np.concatenate(CC),'uv':np.zeros((len(P),2))}; ix=np.concatenate(II)
        if m['mt']=='ShaderMaterial':
            if len(P)==4: flames.append(o.tolist())
            elif 'normal' in A: shafts.append((P@M[:3,:3].T+o,A['uv'],ix))
            continue
        node='static'; loc=False
        if id=='mela' and near(o,[-9,9.6,-31]): node='wheel' if len(P) in (12384,31104,144) else 'cab'; loc=True
        elif id=='mela' and near(o,[13,0,-28]): node='carousel'; loc=True
        elif id=='akhara' and m['name']=='metal' and abs(o[2]+18.2)<.01: node='gear%d'%([-4.6,-1,-8.4].index(round(float(o[0]),1))); loc=True
        elif id=='rally' and o[1]>12: node='float%d'%(o[0]>0); loc=True
        elif id=='sansad' and len(P)==9: continue
        if id=='rooftop' and m['inst']: node='city'
        if node=='cab':
            if (m['name'],len(P)) in cab: continue
            cab.add((m['name'],len(P)))
        R=M[:3,:3]; P=P@R.T+(0 if loc else o); N=A['normal']@np.linalg.inv(R) if 'normal' in A else np.tile([0,0,1.],(len(P),1)); N=N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-6)
        C=np.array(m.get('col') or [1,1,1])*(A['color'][:,:3] if 'color' in A else 1)*np.ones((len(P),1)); C=np.clip(srgb(np.clip(C,0,1)),0,1); U=A.get('uv',np.zeros((len(P),2))).copy()
        if m.get('rep'): U*=m['rep']
        if m.get('flip',True): U[:,1]=1-U[:,1]
        if not loc: # the camera side is open: drop what would stand between lens and fighters
            c=P[ix].mean(1); ix=ix[~((c[:,2]>4.6)&(P[ix][:,:,1].max(1)>.32))]
        if not len(ix): continue
        key=(node,m['map'],m['nrm'],round(m.get('rough') or 1,2),round(m.get('metal') or 0,2),'Basic' in m['mt'],bool(m['cut']),bool(m['tr']),m['side']==2)
        e=ch.setdefault(key,{'V':[],'I':[],'n':0,'o':o.tolist() if loc else [0,0,0]}); e['V'].append(np.hstack([P,N,U,C])); e['I'].append(ix+e['n']); e['n']+=len(P)
    blob=bytearray(); L=[]; tri=0
    def put(a,t):
        s=len(blob); blob.extend(np.ascontiguousarray(a).astype(t).tobytes()); return [s,len(blob)-s]
    for k,e in ch.items():
        V=np.vstack(e['V']); I=np.vstack(e['I']); q=np.round(V*[500]*3+0 if False else V*np.array([1000]*3+[40]*3+[2000]*2+[255]*3)).astype(np.int64); _,first,inv=np.unique(q,axis=0,return_index=True,return_inverse=True); I=inv.reshape(-1)[I]; I=I[(I[:,0]!=I[:,1])&(I[:,1]!=I[:,2])&(I[:,0]!=I[:,2])]; V=V[first]; used,ii=np.unique(I,return_inverse=True); V=V[used]; I=ii.reshape(I.shape); tri+=len(I)
        L.append({'node':k[0],'map':names[k[1]] if k[1] is not None else '','nrm':names[k[2]] if k[2] is not None else '','rough':k[3],'metal':k[4],'basic':k[5],'cut':k[6],'tr':k[7],'two':k[8],'o':e['o'],'p':put(V[:,:3],'<f4'),'n':put(V[:,3:6],'<f4'),'u':put(V[:,6:8],'<f4'),'c':put(V[:,8:],'<f4'),'i':put(I[:,::-1],'<i4')})
    cr=[{'p':put(c['P'],'<f4'),'b':put(c['B'],'<f4'),'n':put(c['N'],'<f4'),'k':put(c['c'],'<f4'),'i':put(c['ix'][:,::-1],'<i4'),'t':put(c['T'],'<f4'),'ct':put(c['cT'],'<f4'),'cs':put(c['cS'],'<f4'),'count':len(c['T'])} for c in crowd]
    sh=[]
    if shafts:
        V=[];I=[];n=0
        for p,u,ix in shafts:
            V.append(np.hstack([p,u])); I.append(ix+n); n+=len(p)
        V=np.vstack(V); sh=[put(V[:,:3],'<f4'),put(V[:,3:],'<f4'),put(np.vstack(I),'<i4')]
    fl=[]
    for x in flames:
        if x[2]<4 and not any(near(x,y) for y in fl): fl.append(x)
    open(os.path.join(out,id+'.bin'),'wb').write(blob); json.dump({'chunks':L,'crowd':cr,'flames':fl,'shafts':sh},open(os.path.join(out,id+'.json'),'w')); print(id,'chunks',len(L),'tris',tri,'crowd',[c['count'] for c in cr],'flames',len(fl),'KB',len(blob)//1024)
