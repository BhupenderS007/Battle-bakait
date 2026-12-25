"""All sound effects and music are synthesised here from scratch; nothing is sampled."""
import os,subprocess,numpy as np,soundfile as sf
from scipy.signal import butter,sosfilt
R=os.path.abspath(os.path.dirname(__file__)+'/../..'); SR=32000; rng=np.random.default_rng(7)
def save(d,n,a,amp=.85,q=3):
    a=np.asarray(a); a=a/(abs(a).max()+1e-9)*amp; w=f'/tmp/_s{os.getpid()}.wav'; sf.write(w,a,SR); subprocess.run(['ffmpeg','-y','-loglevel','error','-i',w,'-c:a','libvorbis','-q:a',str(q),f'{R}/assets/audio/{d}/{n}.ogg'],check=True)
t=lambda s:np.arange(int(s*SR))/SR
nz=lambda s:rng.standard_normal(int(s*SR))
def filt(a,lo=None,hi=None):
    if lo: a=sosfilt(butter(2,lo,'hp',fs=SR,output='sos'),a)
    if hi: a=sosfilt(butter(2,hi,'lp',fs=SR,output='sos'),a)
    return a
env=lambda n,k:np.exp(-np.arange(n)/SR*k)
def sweep(s,f0,f1,k=1.): x=t(s); f=f0*(f1/f0)**((x/s)**k); return np.sin(2*np.pi*np.cumsum(f)/SR)
def E(a,k): return a*env(len(a),k)
def mix(*p):
    n=max(int(o*SR)+len(a) for o,a in p); r=np.zeros(n)
    for o,a in p: i=int(o*SR); r[i:i+len(a)]+=a
    return r
S=lambda n,a,**k:save('sfx',n,a,**k)
S('hit_light',mix((0,E(sweep(.16,260,70),22)),(0,.7*E(filt(nz(.12),800,6000),45))))
S('hit_heavy',mix((0,1.2*E(sweep(.34,190,38),10)),(0,.8*E(filt(nz(.2),300,4500),24)),(.012,.4*E(filt(nz(.08),2500),60))))
S('block',mix((0,E(filt(nz(.14),900,3500),32)),(0,.6*E(sweep(.14,420,210),26))))
S('whoosh',filt(nz(.22),600,3500)*np.sin(np.pi*np.linspace(0,1,int(.22*SR)))**2)
S('dodge',filt(nz(.28),1200,7000)*np.sin(np.pi*np.linspace(0,1,int(.28*SR)))**3)
S('jump',E(sweep(.2,180,420),12)); S('land',mix((0,E(sweep(.18,120,45),18)),(0,.4*E(filt(nz(.1),None,900),30))))
S('fall',mix((0,E(sweep(.4,110,32),9)),(0,.6*E(filt(nz(.3),None,1200),14))))
S('throw',mix((0,.8*filt(nz(.3),500,3000)*np.linspace(0,1,int(.3*SR))),(.3,1.2*E(sweep(.35,170,36),10))))
S('ko',mix((0,1.3*E(sweep(.9,150,28),4)),(0,.9*E(filt(nz(.5),200,5000),9)),(.05,.5*E(np.sin(2*np.pi*520*t(1.3))+.6*np.sin(2*np.pi*787*t(1.3)),3))))
S('ui_move',E(np.sin(2*np.pi*880*t(.06)),40),amp=.4); S('ui_ok',mix((0,E(np.sin(2*np.pi*660*t(.1)),20)),(.06,E(np.sin(2*np.pi*990*t(.16)),16))),amp=.5); S('ui_back',mix((0,E(np.sin(2*np.pi*520*t(.1)),20)),(.06,E(np.sin(2*np.pi*350*t(.16)),16))),amp=.45); S('deny',E(np.sign(np.sin(2*np.pi*140*t(.2))),12),amp=.3)
S('dizzy',mix(*[(i*.11,.5*E(np.sin(2*np.pi*(1200+300*(i%3))*t(.25)),14)) for i in range(7)]),amp=.45)
S('p_charge',mix((0,sweep(.45,140,900)*np.linspace(0,1,int(.45*SR))),(0,.4*filt(nz(.45),1500)*np.linspace(0,1,int(.45*SR))**2)),amp=.6)
S('p_whirl',mix(*[(i*.13,filt(nz(.2),500,4000)*np.sin(np.pi*np.linspace(0,1,int(.2*SR)))) for i in range(5)])); S('p_swing',filt(nz(.4),250,2500)*np.sin(np.pi*np.linspace(0,1,int(.4*SR)))**2)
S('p_whip',mix((0,.4*filt(nz(.22),900,5000)*np.linspace(0,1,int(.22*SR))),(.22,1.3*E(filt(nz(.12),2000),50)))); S('p_lob',mix(*[(i*.09,E(sweep(.12,300,700),18)) for i in range(3)]),amp=.6)
S('p_scooter',mix((0,np.sign(np.sin(2*np.pi*np.cumsum(np.linspace(90,340,int(.8*SR)))/SR))*.35*np.sin(np.pi*np.linspace(0,1,int(.8*SR)))**.5),(.05,.7*(np.sin(2*np.pi*430*t(.22))+np.sin(2*np.pi*540*t(.22)))),(.32,.7*(np.sin(2*np.pi*430*t(.3))+np.sin(2*np.pi*540*t(.3))))),amp=.6)
S('p_idea',mix(*[(i*.07,E(np.sin(2*np.pi*f*t(.5)),7)) for i,f in enumerate((784,988,1175,1568))]),amp=.6); S('p_rush',mix(*[(i*.14,E(filt(nz(.12),700,3500),28)) for i in range(5)]))
S('p_quake',mix((0,1.4*E(sweep(1.0,90,24),3.5)),(0,E(filt(nz(.9),None,500),4)))); S('p_fire',filt(nz(.6),200,2600)*env(int(.6*SR),4)*(1+.4*np.sin(2*np.pi*23*t(.6))))
S('p_om',(np.sin(2*np.pi*136*t(1.1))+.5*np.sin(2*np.pi*272*t(1.1))+.3*np.sin(2*np.pi*408*t(1.1)))*np.sin(np.pi*np.linspace(0,1,int(1.1*SR)))**.6,amp=.6)
S('p_water',filt(nz(.8),300,1800)*(1+.7*np.sin(2*np.pi*9*t(.8)))*np.sin(np.pi*np.linspace(0,1,int(.8*SR)))**.6); S('p_beam',mix((0,sweep(.7,500,1400)*env(int(.7*SR),3)),(0,.5*E(filt(nz(.6),1500),5))),amp=.6)
S('p_coin',mix(*[(i*.08,E(np.sin(2*np.pi*(1800+200*i)*t(.3))+.5*np.sin(2*np.pi*2710*t(.3)),13)) for i in range(4)]),amp=.5); S('p_words',mix(*[(i*.1,E(np.sin(2*np.pi*f*t(.2)),14)) for i,f in enumerate((523,659,587,784,698))]),amp=.5); S('p_slam',mix((0,.5*filt(nz(.2),500,3000)*np.linspace(0,1,int(.2*SR))),(.2,1.4*E(sweep(.4,140,40),9)),(.2,E(filt(nz(.2),600,5000),25))))
S('pop',E(sweep(.12,700,240),24),amp=.5); S('petals',filt(nz(3.),3000)*np.sin(np.pi*np.linspace(0,1,3*SR))*(.6+.4*np.sin(2*np.pi*3*t(3.))),amp=.2)
def crowd(s,lv=1.):
    x=np.zeros(int(s*SR))
    for lo,hi,g in((250,900,1),(900,2200,.7),(2200,5000,.25)):
        m=np.interp(t(s),np.linspace(0,s,int(s*7)),rng.uniform(.6,1,int(s*7))); x+=filt(nz(s),lo,hi)*m*g
    for _ in range(int(26*s*lv)):
        d=rng.uniform(.2,.6); f=rng.uniform(280,720); o=rng.uniform(0,max(.01,s-d)); v=sweep(d,f,f*rng.uniform(.9,1.35))+.5*sweep(d,2*f,2*f*rng.uniform(.95,1.2)); i=int(o*SR); x[i:i+len(v)]+=v*np.sin(np.pi*np.linspace(0,1,len(v)))*rng.uniform(.1,.35)
    return x
c=crowd(8.,.5); f=int(SR*.8); c[:f]=c[:f]*np.linspace(0,1,f)+c[-f:]*np.linspace(1,0,f); S('crowd_loop',c[:-f],amp=.5)
S('crowd_cheer',crowd(3.6,2)*np.interp(t(3.6),[0,.25,2,3.6],[0,1,.8,0]),amp=.8); S('crowd_ooh',crowd(1.2,1)*np.interp(t(1.2),[0,.15,1.2],[0,1,0]),amp=.6)
# -------- music: dhol + bass + reed lead + strum over Indian scales
def dhol(k): return {'d':E(sweep(.32,150,52),9)*1.1,'t':.55*E(filt(nz(.09),1500,7000),45)+np.pad(.5*E(sweep(.09,520,330),40),(0,0)),'n':.4*E(filt(nz(.06),3000),60)}[k]
def reed(f,d,v=.3):
    x=t(d); vb=1+.006*np.sin(2*np.pi*5.5*x)*np.minimum(1,x*4); ph=2*np.pi*np.cumsum(f*vb)/SR; a=sum(np.sin(ph*k)/k**.9*(1 if k%2 else .55) for k in range(1,9)); return v*a*np.minimum(1,x/.02)*np.minimum(1,(d-x)/.05)
def pluck(f,d,v=.3): x=t(d); return v*sum(np.sin(2*np.pi*f*k*x)*np.exp(-x*(5+2*k))/k for k in range(1,7))
def bass(f,d,v=.5): x=t(d); return v*(np.sin(2*np.pi*f*x)+.4*np.sin(4*np.pi*f*x))*np.exp(-x*4)
def song(name,bpm,root,scale,pat,lead,bars,lv,sect):
    b=60/bpm; L=int(bars*4*b*SR); o=np.zeros(L+SR*2); put=lambda at,a:o.__setitem__(slice(int(at*SR),int(at*SR)+len(a)),o[int(at*SR):int(at*SR)+len(a)]+a)
    hz=lambda d:root*2**((scale[d%len(scale)]+12*(d//len(scale)))/12)
    for bar in range(bars):
        for i,ch in enumerate(pat[bar%len(pat)]):
            if ch!='.': put((bar*4+i/4)*b,dhol(ch)*(1 if i%4==0 else .75))
        for k in range(8): put((bar*4+k/2)*b,bass(hz([0,0,3,0][bar%4])/2,b/2,.45 if k%2==0 else .28))
        for k in range(16):
            if (k*5+bar)%3==0: put((bar*4+k/4)*b,pluck(hz([0,2,4,7][(k+bar)%4])*2,.3,.13))
        if sect(bar):
            at=0.
            for d,ln in lead[bar%len(lead)]:
                if d is not None: put((bar*4+at)*b,reed(hz(d)*2,ln*b*.96,lv))
                at+=ln
    o[:SR*2]+=o[L:L+SR*2]; save('music',name,np.tanh(o[:L]*.9),amp=.8,q=3)
kal=[0,2,4,6,7,9,11]; bhai=[0,1,4,5,7,8,11]; kha=[0,2,4,5,7,9,10]
P1=['d..td.t.d..tdntn','d..td.t.d.tntntn']; P2=['d.tnd.tnd.tnddtn','d.tnd.tnddtntntt','d.tnd.tnd.tnddtn','ddtnddtntntntntt']; P3=['d.nt.nd.d.nt.nt.']
song('menu',112,146.8,kha,P1,[[(4,1),(5,.5),(4,.5),(2,1),(3,1)],[(4,.5),(6,.5),(5,1),(4,2)],[(7,1),(6,.5),(5,.5),(4,1),(2,1)],[(3,.5),(2,.5),(1,1),(0,2)]],16,.20,lambda b:b%8>=2)
song('select',124,164.8,kha,P2,[[(0,.5),(2,.5),(4,.5),(2,.5),(None,2)],[(4,.5),(5,.5),(4,.5),(2,.5),(None,2)]],12,.15,lambda b:b%4>=2)
song('fight1',138,146.8,bhai,P2,[[(0,.5),(1,.5),(2,1),(4,.5),(3,.5),(2,1)],[(4,.5),(5,.5),(4,.5),(2,.5),(1,2)],[(7,.5),(6,.5),(5,1),(4,.5),(5,.5),(4,1)],[(2,.5),(3,.5),(2,.5),(1,.5),(0,2)]],16,.17,lambda b:b%8>=4)
song('fight2',146,130.8,kal,P2,[[(4,.5),(4,.5),(5,.5),(4,.5),(2,1),(1,1)],[(0,.5),(2,.5),(4,1),(6,.5),(5,.5),(4,1)]],16,.16,lambda b:b%8 in(2,3,6,7))
song('victory',120,174.6,kha,P1,[[(7,.5),(7,.5),(8,.5),(9,.5),(7,2)],[(4,.5),(5,.5),(6,.5),(7,.5),(4,2)]],8,.24,lambda b:True)
