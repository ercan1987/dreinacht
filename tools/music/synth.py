import numpy as np, subprocess, os, wave, functools
from scipy.signal import lfilter
SR=32000
NN={'c':0,'d':2,'e':4,'f':5,'g':7,'a':9,'b':11}
def m(n):
    k=NN[n[0]]; i=1
    while i<len(n) and n[i] in '#-': k+=1 if n[i]=='#' else -1; i+=1
    return 12*(int(n[i:])+1)+k
fr=lambda k:440*2**((k-69)/12)
def env(n,a,r,s=1.,d=0.):
    e=np.ones(n); A=min(n,int(a*SR)); Rr=min(n,int(r*SR))
    if A: e[:A]=np.linspace(0,1,A)**.8
    if d: e*=s+(1-s)*np.exp(-np.arange(n)/SR/d)
    if Rr: e[-Rr:]*=np.linspace(1,0,Rr)**1.4
    return e
def rnd(s): return np.random.RandomState(s)
@functools.lru_cache(None)
def note(ins,k,d):
    f=fr(k); r=rnd(int(k*7+d*100)); 
    if ins in('box','cel','bones'):
        T={'box':1.6,'cel':2.4,'bones':.35}[ins]; n=int(SR*T); t=np.arange(n)/SR
        P={'box':((1,1,1),(2.0,.25,.5),(3.01,.3,.3),(6.2,.2,.08),(9.4,.12,.03)),'cel':((1,1,1),(4,.22,.35),(10.2,.06,.05)),'bones':((1,1,1),(3.93,.5,.5),(9.3,.3,.2))}[ins]
        return sum(a*np.sin(2*np.pi*f*q*t)*np.exp(-t/(T*.28*dd)) for q,a,dd in P if f*q<SR/2)*.5
    if ins=='bell':
        n=int(SR*7); t=np.arange(n)/SR; P=((.5,.55,2.6),(1,.8,1.7),(1.19,.55,1.5),(1.5,.3,1.1),(2,.6,1.2),(2.52,.25,.7),(2.66,.2,.6),(3.01,.25,.55),(4.17,.18,.35),(5.43,.12,.22),(6.8,.08,.15))
        return sum(a*np.sin(2*np.pi*f*q*t+q)*np.exp(-t/dd) for q,a,dd in P if f*q<SR/2)*.4
    if ins in('harp','lute'):
        n=int(SR*(2.6 if ins=='harp' else 1.5)); N=SR/f; Ni=int(N-.5); x=np.zeros(n); b=r.rand(Ni)*2-1
        w=5 if ins=='harp' else 2; b=np.convolve(np.r_[b,b],np.ones(w)/w,'same')[:Ni]; x[:Ni]=b-b.mean(); g=.996 if ins=='harp' else .988
        a=np.zeros(Ni+2); a[0]=1; fr_=N-.5-Ni; a[Ni]=-g*(1-.5*(1-fr_)-.0)*.5-g*.25; a[Ni+1]=-(g-(-a[Ni])); y=lfilter([1],a,x); y*=env(n,.001,.4); return y/np.abs(y).max()*.6
    n=int(SR*(d+{'str':.35,'cho':.6,'org':.15,'flu':.15,'bas':.12,'vio':.2,'trem':.2,'brs':.2,'pad':1.2}.get(ins,.1))); t=np.arange(n)/SR
    if ins in('str','trem','vio','brs','pad'):
        vs={'str':(-.07,.0,.08),'trem':(-.08,.09),'vio':(0,),'brs':(-.03,.04),'pad':(-.1,.02,.11)}[ins]; o=np.zeros(n); H=min(int({'str':3600,'trem':5200,'vio':5200,'brs':3000,'pad':1500}[ins]/f)+1,26)
        for v in vs:
            vib=(.0035 if ins in('vio','str') else .001)*np.sin(2*np.pi*(5.1+v)*t+v*9)*np.minimum(1,t/.5); ph=2*np.pi*np.cumsum(f*2**(v/12)*(1+vib))/SR+r.rand()*6
            for h in range(1,H+1): 
                am=h**-1.05*np.exp(-h*f/2600)
                if ins=='vio': am*=1+.8*np.exp(-((h*f-1100)/500)**2)
                o+=am*np.sin(h*ph)
        if ins=='trem': o*=.55+.45*np.sin(2*np.pi*13*t)
        if ins=='brs': return o*env(n,.05,.2,.7,.25)*.5
        return o/len(vs)*env(n,{'str':.14,'trem':.05,'vio':.07,'pad':.9}[ins],{'str':.35,'trem':.2,'vio':.2,'pad':1.2}[ins])*.6
    if ins=='cho':
        o=np.zeros(n)
        for v in(-.12,-.03,.05,.13):
            vib=.004*np.sin(2*np.pi*(4.6+v*3)*t+v*30)*np.minimum(1,t/.7); ph=2*np.pi*np.cumsum(f*2**(v/12)*(1+vib))/SR+r.rand()*6
            for h in range(1,min(int(3200/f)+1,20)):
                q=h*f; am=np.exp(-((q-480)/220)**2)+.55*np.exp(-((q-900)/260)**2)+.16*np.exp(-((q-2500)/450)**2)+.12/h; o+=am*np.sin(h*ph)
        return o/4*env(n,.28,.6)*.8
    if ins=='org': return sum(a*np.sin(2*np.pi*f*q*t+q) for q,a in((.5,.4),(1,1),(2,.55),(3,.28),(4,.3),(6,.12),(8,.1)) if f*q<9000)*env(n,.03,.15)*.32*(1+.03*np.sin(2*np.pi*5.5*t))
    if ins=='flu':
        ph=2*np.pi*np.cumsum(f*(1+.005*np.sin(2*np.pi*5*t)*np.minimum(1,t/.4)))/SR; br=lfilter([.12],[1,-.88],r.randn(n)); return (np.sin(ph)+.22*np.sin(2*ph)+.07*np.sin(3*ph)+br*.25)*env(n,.06,.15)*.5
    if ins=='bas': return (np.sin(2*np.pi*f*t)+.35*np.sin(4*np.pi*f*t)*np.exp(-t*3)+.15*np.sin(6*np.pi*f*t)*np.exp(-t*6))*env(n,.008,.12,.45,.5)*.7
    raise KeyError(ins)
@functools.lru_cache(None)
def drum(k):
    r=rnd(3); n=int(SR*1.4); t=np.arange(n)/SR; nz=r.randn(n)
    if k=='taiko': return (np.sin(2*np.pi*(52*t+28*(1-np.exp(-t*18))/9))*np.exp(-t*4.5)+lfilter([.2],[1,-.8],nz)*np.exp(-t*50)*.5)*.95
    if k=='timp': return (np.sin(2*np.pi*(73*t+1.2*(1-np.exp(-t*20))))*np.exp(-t*3)+.4*np.sin(2*np.pi*110*t)*np.exp(-t*4))*.8
    if k=='tick': return (np.sin(2*np.pi*2300*t)*np.exp(-t*160)+.5*np.sin(2*np.pi*3900*t)*np.exp(-t*220))*.35
    if k=='tock': return (np.sin(2*np.pi*1650*t)*np.exp(-t*140)+.5*np.sin(2*np.pi*2900*t)*np.exp(-t*220))*.35
    if k=='hat': return np.diff(nz,prepend=0)*np.exp(-t*60)*.12
    if k=='snr': return (np.diff(nz,prepend=0)*.25+np.sin(2*np.pi*180*t)*.4)*np.exp(-t*16)*.5
    if k=='heart': return np.sin(2*np.pi*(44*t+.5*(1-np.exp(-t*30))))*np.exp(-t*13)*1.0
    if k=='clank': return sum(np.sin(2*np.pi*q*t+q)*np.exp(-t*dd) for q,dd in((523,9),(811,12),(1377,16),(2210,24)))*.16
    if k=='drip': return np.sin(2*np.pi*(900*t+500*t*t*8))*np.exp(-t*38)*.3
    if k=='crash': return np.diff(nz,prepend=0)*np.exp(-t*3)*.16
class Song:
    def __init__(s,bpm,beats,seed=1): s.b=60/bpm; s.n=int(round(beats*s.b*SR)); s.beats=beats; s.dry=np.zeros((2,s.n)); s.wet=np.zeros((2,s.n)); s.r=rnd(seed)
    def add(s,x,beat,v=1.,pan=0.,send=.35):
        i=int(beat*s.b*SR)%s.n; l,r_=np.cos((pan+1)*np.pi/4),np.sin((pan+1)*np.pi/4); idx=(i+np.arange(len(x)))%s.n
        if len(x)>s.n: x=x[:s.n]; idx=idx[:s.n]
        for c,g in((0,l),(1,r_)): s.dry[c][idx]+=x*v*g; s.wet[c][idx]+=x*v*g*send
    def mel(s,ins,txt,start=0,v=.5,pan=0,send=.35,tr=0,rep=1,hum=.012,leg=1.0):
        p=start
        for _ in range(rep):
            for tok in txt.replace('|',' ').split():
                nn,_,d=tok.partition(':'); d=float(d or 1)
                if nn!='.':
                    for q in nn.split('+'): s.add(note(ins,m(q)+tr,round(d*s.b*leg,4)),p+s.r.uniform(0,hum)/s.b,v*s.r.uniform(.88,1.05),pan,send)
                p+=d
        return p
    def chords(s,ins,ch,d,start=0,v=.3,pan=0,send=.4,rep=1): return s.mel(ins,' '.join('%s:%g'%(c,d) for c in ch.replace('|',' ').split()),start,v,pan,send,rep=rep)
    def dr(s,k,pat,step,start=0,v=.6,pan=0,send=.3,rep=1):
        pat=pat.replace(' ','').replace('|','')
        for q in range(rep):
            for i,c in enumerate(pat):
                if c!='.': s.add(drum(k),start+(q*len(pat)+i)*step,v*{'x':1,'o':.6,'-':.35}[c],pan,send)
    def noise(s,lo,hi,v,mod=.5,cyc=5):
        t=np.arange(s.n)/s.n
        for c in(0,1):
            F=np.fft.rfft(s.r.randn(s.n)); q=np.fft.rfftfreq(s.n,1/SR); F*=np.exp(-((np.log(np.maximum(q,1)/np.sqrt(lo*hi)))/np.log(hi/lo)*1.6)**2); x=np.fft.irfft(F,s.n); x/=x.std()
            s.dry[c]+=x*v*(1-mod+mod*(.5+.5*np.sin(2*np.pi*(cyc*t+c*.17)+np.sin(2*np.pi*2*t))))
    def out(s,name,rev=2.6,wet=1.,gain=.86,loop=True,sfx=False):
        L=int(SR*rev*1.6); r=rnd(9); t=np.arange(L)/SR; o=s.dry.copy()
        for c in(0,1):
            ir=r.randn(L)*np.exp(-t*6.9/rev); ir=lfilter([.35],[1,-.65],ir); ir[:int(.012*SR)]*=.2; ir/=np.sqrt((ir**2).sum())
            n=s.n if loop else s.n+L
            w=np.zeros(n); w[:s.n]=s.wet[c]
            irp=np.zeros(n)
            for k in range(0,L,n): irp[:min(n,L-k)]+=ir[k:k+n]
            x=np.fft.irfft(np.fft.rfft(w)*np.fft.rfft(irp),n)*wet
            if loop: o[c]+=x
            else: 
                if c==0: O=np.zeros((2,n)); O[:,:s.n]=o
                O[c]+=x
        if not loop: o=O
        if not loop:
            a=np.abs(o).max(0); k=np.nonzero(a>a.max()*.004)[0]; o=o[:,:k[-1]+1]
        o-=o.mean(1,keepdims=True); o/=np.percentile(np.abs(o),99.7 if not sfx else 100)+1e-9; o=np.tanh(o*.95)*gain
        d=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/assets/','sfx' if sfx else 'music'); p='/tmp/%s.wav'%name
        with wave.open(p,'wb') as f: f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR); f.writeframes((o.T*32767).astype('<i2').tobytes())
        subprocess.run(['ffmpeg','-y','-loglevel','error','-i',p,'-c:a','libvorbis','-q:a','2.5']+(['-ac','1'] if sfx else [])+[d+'/%s.ogg'%name],check=True)
        return o
