"""Announcer and crowd placeholders from open text-to-speech voices (generic voices, no imitation of any person).
usage: make_voice.py <folder with vits-piper-hi_IN-pratham-medium and -priyamvada-medium>"""
import sys,os,json,subprocess,numpy as np,sherpa_onnx,soundfile as sf
R=os.path.abspath(os.path.dirname(__file__)+'/../..'); T=sys.argv[1]; OUT=R+'/assets/audio/voice/'
def mk(n):
    d=f'{T}/vits-piper-hi_IN-{n}-medium'
    return sherpa_onnx.OfflineTts(sherpa_onnx.OfflineTtsConfig(model=sherpa_onnx.OfflineTtsModelConfig(vits=sherpa_onnx.OfflineTtsVitsModelConfig(model=f'{d}/hi_IN-{n}-medium.onnx',tokens=d+'/tokens.txt',data_dir=d+'/espeak-ng-data'),num_threads=2)))
M,F=mk('pratham'),mk('priyamvada'); SR=22050
def say(v,t,sp=1.0):
    a=np.array(v.generate(t,speed=sp).samples,'f4'); q=np.where(abs(a)>.01)[0]; return a[max(0,q[0]-200):q[-1]+1500]
def rs(a,k): n=int(len(a)/k); return np.interp(np.arange(n)*k,np.arange(len(a)),a)
def hall(a,w=.22):
    o=np.concatenate([a,np.zeros(SR//2)]); 
    for d,g in((.043,.5),(.071,.38),(.113,.28),(.181,.18),(.27,.1)): k=int(d*SR); o[k:k+len(a)]+=a*g*w*2
    return o
def save(n,a,amp=.9): 
    a=np.tanh(a/(abs(a).max()+1e-6)*1.8); a*=amp/abs(a).max(); sf.write(f'/tmp/_{os.getpid()}.wav',a,SR); subprocess.run(['ffmpeg','-y','-loglevel','error','-i',f'/tmp/_{os.getpid()}.wav','-c:a','libvorbis','-q:a','3',OUT+n+'.ogg'],check=True)
dl=json.load(open(R+'/data/dialogue.json')); pw=json.load(open(R+'/data/powers.json'))
for k,t in dl['system'].items(): save('sys_'+k,hall(rs(say(M,t,1.12),.94)))
for k,t in dl['intro'].items(): save('intro_'+k,hall(rs(say(M,t,1.15),.95)))
for k,t in dl['win'].items(): save('win_'+k,hall(rs(say(M,t,1.08),.95),.3))
for c,ps in pw.items():
    if c[0]=='_': continue
    for i,p in enumerate(ps): save(f'power_{c}_{i+1}',hall(rs(say(M,p['name']+'!',1.2),.97)))
rng=np.random.default_rng(5)
for k,t in dl['chant'].items():            # a crowd: many detuned, slightly late copies of both voices
    a,b=say(M,t,1.05),say(F,t,1.05); L=int(max(len(a),len(b))*1.15)+SR//4; beat=np.zeros(L)
    for i in range(26):
        s=rs(a if i%2 else b,rng.uniform(.86,1.16)); o=int(rng.uniform(0,.07)*SR); n=min(len(s),L-o); beat[o:o+n]+=s[:n]*rng.uniform(.4,1)
    save('chant_'+k,hall(np.concatenate([beat]*4),.4))
print(len(os.listdir(OUT)),'voice files')
