import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from synth import *
from scipy.signal import butter,sosfilt
def T(d): return np.arange(int(SR*d))/SR
def nz(d,s=1): return rnd(s).randn(int(SR*d))
def bp(x,lo,hi): return sosfilt(butter(2,[lo,min(hi,SR/2-100)],'band',fs=SR,output='sos'),x)
def sw(f0,f1,d,c=1.): t=T(d); f=f0+(f1-f0)*(t/d)**c; return np.sin(2*np.pi*np.cumsum(f)/SR)
def E(d,a=.003,k=8): t=T(d); return np.minimum(1,t/a)*np.exp(-t*k/d*.6)
def save(n,x,rev=.5,wet=.25,g=.8,loop=False):
    s=Song(60,len(x)/SR,3); s.add(x,0,1,0,1); s.out(n,rev,wet,g,loop=loop,sfx=True)
def mix(*a):
    n=max(len(x) for x in a); o=np.zeros(n)
    for x in a: o[:len(x)]+=x
    return o
def dl(x,d): return np.r_[np.zeros(int(d*SR)),x]
save('hieb',bp(nz(.2),900,6000)*np.sin(np.pi*T(.2)/.2)**2*sw(1,1,.2)*0+bp(nz(.2),900,6500)*np.sin(np.pi*T(.2)/.2)**2)
save('hieb2',bp(nz(.24,2),600,4500)*np.sin(np.pi*T(.24)/.24)**1.5)
save('treffer',mix(bp(nz(.18),300,3500)*E(.18,k=12),sw(240,70,.18)*E(.18)*1.2))
save('gegnertod',mix(bp(nz(.6),200,2400)*E(.6),sw(300,40,.6,.5)*E(.6),dl(bp(nz(.3,4),1500,7000)*E(.3)*.4,.08)),1,.4)
save('autsch',mix(sw(420,150,.25)*E(.25),np.sign(sw(210,80,.25))*E(.25)*.3,bp(nz(.15),500,3000)*E(.15)*.6))
save('rolle',bp(nz(.28,3),250,1800)*np.sin(np.pi*T(.28)/.28)**2)
save('muenze',mix(np.sin(2*np.pi*1568*T(.3))*E(.3,k=9),dl(np.sin(2*np.pi*2349*T(.4))*E(.4,k=9),.06))*.6)
save('herz',mix(np.sin(2*np.pi*784*T(.2))*E(.2),dl(np.sin(2*np.pi*1175*T(.3))*E(.3),.09)))
save('topf',mix(bp(nz(.35,5),1200,7000)*E(.35,k=12),*[dl(np.sin(2*np.pi*f*T(.1))*E(.1)*.4,d) for f,d in((2100,.02),(2900,.05),(1700,.09),(3300,.12))]))
save('busch',bp(nz(.28,6),1800,9000)*E(.28,k=7)*(1+np.sin(2*np.pi*38*T(.28))))
save('tuer',mix(bp(nz(.5,7),120,900)*E(.5,.05,5),sw(160,210,.45)*np.sign(np.sin(2*np.pi*17*T(.45)))*E(.45,.05,3)*.25,dl(sw(90,45,.2)*E(.2),.4)),1.2,.5)
save('schloss',mix(*[dl(bp(nz(.06,i),900,5000)*E(.06,k=9),d) for i,d in enumerate((0,.09,.2))],dl(sw(120,60,.2)*E(.2),.22)),.8,.4)
save('truhe',mix(sw(180,260,.5)*np.sign(np.sin(2*np.pi*21*T(.5)))*E(.5,.1,3)*.3,dl(bp(nz(.2,8),200,1200)*E(.2),.45)),.8,.4)
save('explosion',mix(bp(nz(1.4,9),30,1200)*E(1.4,k=8)*1.4,sw(90,24,1.2,.4)*E(1.2)*1.4,bp(nz(.2),1000,8000)*E(.2)*.7),2,.5)
save('lunte',bp(nz(.5,10),3000,9000)*.4*np.minimum(1,T(.5)*10)); save('pfeil',mix(bp(nz(.18),1500,8000)*E(.18)*.6,sw(500,180,.12)*E(.12))); save('pfeiltreffer',mix(bp(nz(.08),600,4000)*E(.08),sw(240,150,.12)*E(.12)*.8))
save('text',np.sign(np.sin(2*np.pi*330*T(.035)))*E(.035,k=6)*.3+np.sin(2*np.pi*330*T(.035))*E(.035)*.5,.2,.1,.45)
save('wahl',np.sin(2*np.pi*660*T(.06))*E(.06),.2,.1,.5); save('ok',mix(np.sin(2*np.pi*660*T(.08))*E(.08),dl(np.sin(2*np.pi*990*T(.14))*E(.14),.06)),.3,.2,.55); save('zurueck',mix(np.sin(2*np.pi*520*T(.08))*E(.08),dl(np.sin(2*np.pi*350*T(.12))*E(.12),.06)),.3,.2,.5); save('nein',np.sign(np.sin(2*np.pi*130*T(.18)))*E(.18,k=5)*.5,.2,.1,.5)
for n,k in(('glocke_u','d6'),('glocke_r','a5'),('glocke_l','f5'),('glocke_d','d5')): save(n,note('bell',m(k)-12,1)[:SR*2]*np.linspace(1,0,SR*2)**.6,1.6,.35)
save('turmglocke',mix(note('bell',m('d3'),1),note('bell',m('d2'),1)*.8,bp(nz(.1),500,3000).repeat(1)*E(.1)*.3),4,.7,.95)
save('maske',mix(sw(110,520,1.2,2)*np.sin(np.pi*T(1.2)/1.2),bp(nz(1.4,12),200,3000)*np.sin(np.pi*T(1.4)/1.4)**2*.7,*[dl(note('cho',m(k),.8)*.6,.2) for k in('d4','a-4','c#5')]),2,.6)
save('gleiten',bp(nz(.7,13),300,2200)*np.sin(np.pi*T(.7)/.7)*(1+.6*np.sin(2*np.pi*9*T(.7)))); save('stampf',mix(sw(110,28,.6,.5)*E(.6)*1.4,bp(nz(.5,14),60,900)*E(.5)*1.2,dl(bp(nz(.4,15),900,4000)*E(.4)*.4,.05)),1.2,.4)
save('platsch',mix(bp(nz(.5,16),400,3500)*E(.5,.02,7),*[dl(sw(500+i*130,1100+i*200,.07)*E(.07)*.4,.08+i*.06) for i in range(4)]),.8,.3)
save('kraehe',mix(*[dl(np.sign(sw(760,560,.2))*bp(nz(.2,i),500,2500)*E(.2,.02,4),i*.26) for i in range(2)]),1.6,.5,.7); save('schrei',mix(np.sign(sw(900,380,1.1,.6))*bp(nz(1.1,3),400,4000)*np.sin(np.pi*T(1.1)/1.1),sw(1400,500,1.1)*np.sin(np.pi*T(1.1)/1.1)*.4),2.2,.6)
save('grollen',mix(bp(nz(3,17),25,200)*np.sin(np.pi*T(3)/3)*1.6,sw(38,30,3)*np.sin(np.pi*T(3)/3)),2,.4,.9); save('bruell',mix(np.sign(sw(95,48,1.2))*bp(nz(1.2,18),100,1400)*np.sin(np.pi*T(1.2)/1.2)**.6*1.4,sw(70,35,1.2)*np.sin(np.pi*T(1.2)/1.2)),1.8,.5)
save('schalter',mix(bp(nz(.08,19),300,2500)*E(.08),dl(sw(180,90,.15)*E(.15),.05)),.9,.4); save('schieben',bp(nz(.45,20),90,700)*np.sin(np.pi*T(.45)/.45)*(1+.5*np.sin(2*np.pi*28*T(.45)))); save('spucken',mix(sw(500,140,.16)*E(.16),bp(nz(.12),600,3000)*E(.12)*.6)); save('geist',mix(note('cho',m('e-4'),1.2),dl(note('cho',m('a3'),1.0),.3)),2.6,.8,.6)
save('blitz',mix(bp(nz(2.6,21),30,700)*E(2.6,.01,6)*1.5,bp(nz(.15,22),800,9000)*E(.15)),3,.5,.8); save('flut',mix(bp(nz(3,23),80,1400)*np.sin(np.pi*T(3)/3)**1.5),2,.4,.8); save('eis',np.sin(2*np.pi*2000*T(.1))*E(.1)); save('tick',drum('tick')[:3000],.3,.1,.5)
def loop(n,lo,hi,mod,cyc,g,extra=None,sec=6):
    s=Song(60,sec,31); s.noise(lo,hi,1,mod,cyc); 
    if extra: extra(s)
    s.out(n,.6,.2,g,sfx=True)
loop('l_regen',900,9000,.12,3,.5); loop('l_wind',150,900,.85,2,.5,None,9); loop('l_meer',120,2000,.9,1,.55,None,8); loop('l_tropfen',60,300,.4,2,.3,lambda s:[s.add(drum('drip')*4,b,1,p,1) for b,p in((.5,.5),(2.2,-.6),(3.9,.2),(5.1,-.2))])
