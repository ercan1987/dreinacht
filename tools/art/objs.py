import sys,os,json,math; sys.path.insert(0,os.path.dirname(__file__))
from px import *
OUT=os.path.join(os.path.dirname(__file__),'../../godot/assets/sprites/')
O={}   # name -> (C, meta)
def add(n,c,solid=None,light=None,out=True,**k):
    if out: c.outline((7,6,13))
    O[n]=(c,dict(solid=solid,light=light,**k))
def rs(s): return np.random.RandomState(s)
# ---------- Natur
def tree(seed,w=64,h=80,ramp='greywood',leaf=None):
    c=C(w,h); r=rs(seed); bx=w/2; 
    def br(x,y,a,L,th,dep):
        x1=x+math.cos(a)*L; y1=y+math.sin(a)*L
        c.cap(x,y,x1,y1,th,th*.68,ramp,.06,.72)
        if dep==0 or th<.7: return
        n=2 if r.rand()<.75 else 3
        for i in range(n): br(x1,y1,a+r.uniform(-.85,.85)+(-.12 if a>-1.57 else .12),L*r.uniform(.6,.85),th*.64,dep-1)
    for q in(-1,-.35,.4,1): c.cap(bx,h-9,bx+q*9,h-3+abs(q)*.2,3,1.2,ramp,.05,.5)
    br(bx,h-6,-1.57+r.uniform(-.12,.12),h*.27,4.6,4)
    c.ell(bx+.5,h-20,1.6,2.6,'black',0,.1)
    if leaf:
        for _ in range(24):
            a=r.uniform(0,6.28); d=r.uniform(0,1)**.5; x=bx+math.cos(a)*d*w*.36; y=h*.34+math.sin(a)*d*h*.24
            c.ell(x,y,r.uniform(5,8),r.uniform(4,6.5),leaf,.05,.5+(.25 if y<h*.3 else 0),dith=.9)
    return c
for i in range(4): add('tree%d'%i,tree([3,8,14,23][i]),(14,8))
for i in range(2): add('pine%d'%i,(lambda s:(lambda c:( [c.poly([(24-w,70-k*13),(24+w,70-k*13),(24+rs(s+k).uniform(-1,1),70-k*13-24)],'moss',.5,.12,(.7,.7),noise=.5,seed=s+k) for k,w in enumerate((18,16,13,9.5,5.5))],c.rect(22,69,4,8,'wood',.4,.2),c)[2])(C(48,80)))(i*9+2),(12,8))
def bush(s,rp='moss'):
    c=C(20,18); r=rs(s)
    for _ in range(9): c.ell(10+r.uniform(-5,5),11+r.uniform(-4,3),r.uniform(3,4.6),r.uniform(2.6,4),rp,.08,.8,dith=.8)
    for _ in range(4): c.p(r.randint(4,16),r.randint(6,14),'blood',.7)
    return c
add('bush',bush(1),(14,10)); add('bush2',bush(5,'grass'),(14,10))
def tuft(s,rp='grass',n=9,h=9):
    c=C(16,14); r=rs(s)
    for _ in range(n):
        x=8+r.uniform(-5,5); L=r.uniform(h*.5,h); q=r.uniform(-3,3)
        for i in range(int(L)): c.p(x+q*(i/L)**2,12-i,rp,.2+.65*i/L)
    return c
add('tuft',tuft(1),out=False); add('tuft2',tuft(4,'moss',12,11),out=False); add('reed',(lambda c:(c,[c.line(4+i*2.3,20,4+i*2.3+(i%3-1),6+(i*5)%6,'moss',.45+.1*(i%3)) for i in range(5)],[c.cap(4+i*2.3+(i%3-1),4+(i*5)%6,4+i*2.3+(i%3-1),8+(i*5)%6,1,1,'wood',.2,.7) for i in(0,2,4)])[0])(C(18,22)))
def shroom(c):
    for x,y,s in((6,11,3.4),(11,13,2.4),(3,14,1.8)): c.rect(x-.8,y,1.8,4,'bone',.7,.4); c.ell(x,y-.5,s,s*.7,'green',.3,1)
    return c
add('shroom',shroom(C(16,18)),light=(30,'green',.5))
def rock(w,h,s,rp='stone'):
    c=C(w,h); r=rs(s); c.ell(w/2,h*.6,w*.42,h*.36,rp,.12,.85)
    for _ in range(4): c.ell(w/2+r.uniform(-.25,.25)*w,h*.6+r.uniform(-.15,.15)*h,w*.2,h*.18,rp,.2,.95)
    c.line(w*.4,h*.4,w*.5,h*.7,rp,.1); c.ell(w*.4,h*.32,w*.16,h*.07,'moss',.4,.8); return c
add('rock_s',rock(14,12,1)); add('rock_m',rock(24,20,2),(18,10)); add('boulder',rock(34,32,3,'ash'),(28,18))
# ---------- Friedhof
def grave(k):
    c=C(20,24); 
    if k==0: c.poly([(4,22),(4,8),(7,4),(13,4),(16,8),(16,22)],'stone',.75,.3); c.rect(7,9,6,1,'stone',.15); c.rect(7,12,6,1,'stone',.15); c.rect(8,15,4,1,'stone',.15)
    if k==1: c.rect(8,3,4,19,'stone',.75,.35); c.rect(3,7,14,4,'stone',.8,.45); c.line(10,12,9,20,'stone',.15)
    if k==2: c.poly([(3,22),(6,7),(12,5),(17,9),(15,22)],'ash',.7,.25); c.line(6,12,14,10,'ash',.1); c.line(10,10,9,17,'ash',.1)
    if k==3: c.rect(8.5,4,3,18,'wood',.6,.3); c.rect(4,8,12,3,'wood',.65,.35)
    c.ell(10,22,8,2,'dirt',.1,.45); 
    if k!=3: c.ps([(5,20),(6,21),(14,21),(15,19)],'moss',.6)
    return c
for k in range(4): add('grave%d'%k,grave(k),(12,8))
def gallows(c,body):
    c.cap(12,92,12,8,3,2.6,'wood',.08,.6); c.cap(10,10,56,10,2.6,2.2,'wood',.1,.65); c.cap(14,28,30,12,1.8,1.6,'wood',.1,.5); c.ell(12,92,10,3,'dirt',.1,.4)
    c.line(48,12,48,30,'bone',.45)
    if body: c.ell(48,33,4,4.6,'greywood',.15,.7); c.poly([(43.5,37),(52.5,37),(53,58),(50,63),(46,63),(43,58)],'greywood',.6,.15); 
    if body: [c.line(43,y,53,y+1,'bone',.4) for y in(41,47,53,59)]
    else: c.ell(48,34,3.4,4.4,'bone',.3,.6); m=c.ell(48,34,2,3,'black',0,0); c.a[m,3]=0
    c.poly([(26,8),(31,3),(35,5),(36,8)],'black',.6,.2); c.p(29,4,'blood',.8)
    return c
add('gallows',gallows(C(64,96),True),(8,8),ax=12); add('gallows2',gallows(C(64,96),False),(8,8),ax=12)
def gibbet(c):
    c.cap(20,70,20,6,2,1.8,'wood',.08,.55); c.cap(19,7,34,7,1.6,1.5,'wood',.1,.6); c.line(33,8,33,18,'metal',.4)
    c.ell(33,34,5,9,'bone',.05,.45); c.ell(33,24,3,3.2,'bone',.2,.8); c.p(32,24,'black',0); c.p(34,24,'black',0)
    for x in(27,30,33,36,39): c.line(33+(x-33)*.6,18,x,24,'metal',.5); c.line(x,24,x,42,'metal',.45)
    c.line(27,30,39,30,'metal',.6); c.line(27,42,39,42,'metal',.6); return c
add('gibbet',gibbet(C(44,74)),(6,6),ax=20)
def fence(c,v=False):
    if v: 
        for y in(6,18): c.rect(3,y-4,3,11,'greywood',.65,.3)
        c.line(4,6,4,20,'greywood',.4)
    else:
        for x in(1,6,11): c.poly([(x,16),(x,5+x%3),(x+1.6,3+x%3),(x+3.2,5+x%3),(x+3.2,16)],'greywood',.7,.3)
        c.rect(0,8,16,1.6,'greywood',.5); c.rect(0,12,16,1.6,'greywood',.4)
    return c
add('fence',fence(C(16,18)),(16,6)); add('fence_v',fence(C(9,24),True),(5,16))
def iron(c):
    for x in(1,5,9,13): c.line(x,4,x,19,'metal',.4); c.p(x,3,'metal',.8); c.p(x,2,'metal',.6)
    c.rect(0,7,16,1,'metal',.5); c.rect(0,16,16,1,'metal',.35); return c
add('iron',iron(C(16,20)),(16,6))
# ---------- Hafen/Stadt
def barrel(c): c.poly([(3,4),(13,4),(14.4,10),(13,17),(3,17),(1.6,10)],'wood',.7,.25,(1,0)); c.ell(8,4.4,5,2,'wood',.2,.5); c.rect(2,7,12,1,'metal',.6); c.rect(2,13,12,1,'metal',.45); return c
add('barrel',barrel(C(16,20)),(12,8))
def crate(c): c.rect(1,3,16,15,'wood',.55,.3); c.rect(1,3,16,3,'wood',.75); c.line(2,7,16,17,'wood',.75); c.line(2,8,16,18,'wood',.15); c.rect(1,6,1.5,12,'wood',.7); c.rect(15.5,6,1.5,12,'wood',.4); c.rect(1,16.5,16,1.5,'wood',.35); return c
add('crate',crate(C(18,20)),(16,10))
def lamp(c,lit=True):
    c.rect(7,14,2.4,30,'metal',.45,.25); c.ell(8,44,4,2,'metal',.1,.5); c.poly([(3.6,5),(12.6,5),(11.4,14),(4.8,14)],'ember' if lit else 'metal',.95 if lit else .2,.55 if lit else .1); c.poly([(2.4,5.2),(14,5.2),(8.2,.8)],'metal',.6,.3); c.rect(4,13,8.6,1.6,'metal',.5); c.line(8,5,8,13,'metal',.3); return c
add('lamp',lamp(C(17,47)),(6,5),(78,'ember',1.0,-36)); add('lamp_off',lamp(C(17,47),False),(6,5))
def candles(c,n=5,s=2):
    r=rs(s)
    for i in range(n):
        x=2+i*12/n+r.uniform(0,1.5); h=r.randint(3,8); c.rect(x,14-h,2,h,'bone',.85,.5); c.p(x+.5,13-h,'ember',.95); c.p(x+.5,12-h,'ember',.6)
    c.ell(8,14,7.4,1.6,'bone',.2,.6); return c
add('candles',candles(C(16,17)),None,(46,'ember',.8,-6))
def sign(c): c.rect(8,10,2.4,12,'wood',.5,.25); c.rect(1,3,16,9,'wood',.7,.42); [c.line(3,y,14-(y%3),y,'wood',.12) for y in(5,7,9)]; return c
add('sign',sign(C(18,23)),(10,6))
def well(c): c.ell(16,30,14,8,'stone',.2,.8); c.ell(16,26,13.5,7,'stone',.5,.95); c.ell(16,26,10.4,4.8,'water',0,.3); c.rect(3,6,2.6,22,'wood',.6,.3); c.rect(26.4,6,2.6,22,'wood',.5,.2); c.poly([(-1,9),(33,9),(27,1),(5,1)],'wood',.75,.35); c.line(16,9,16,22,'bone',.5); return c
add('well',well(C(32,40)),(28,14))
def cart(c): c.poly([(3,8),(37,8),(35,18),(5,18)],'wood',.65,.3); [c.line(x,9,x,17,'wood',.15) for x in range(8,36,6)]; c.ell(12,20,6,6,'wood',.1,.6); c.ell(12,20,3.6,3.6,'black',0,.2); c.ell(12,20,1.2,1.2,'metal'); c.ell(20,7,13,4.5,'greywood',.2,.7); c.rect(36,12,10,1.6,'wood',.5); return c
add('cart',cart(C(47,28)),(36,10))
def stall(c,rp):
    for x in(3,43): c.rect(x,18,2.4,28,'wood',.5,.25)
    c.rect(2,32,45,12,'wood',.55,.28); c.rect(1,30,47,3.4,'wood',.75)
    for i in range(6): c.poly([(1+i*8,18-(0)),(9+i*8,18),(9+i*8*.94+1.4,5),(2+i*8*.94+2,5)],rp if i%2 else 'bone',.75,.35); c.ell(5+i*8,18.4,3.9,3,rp if i%2 else 'bone',.25,.65)
    r=rs(3)
    for i in range(9): c.ell(6+i*4.6,29.6,2.2,1.8,['blood','gold','green','bone'][r.randint(4)],.3,.85)
    return c
add('stall',stall(C(50,47),'blood'),(46,14)); add('stall2',stall(C(50,47),'violet'),(46,14))
def boat(c): c.poly([(2,10),(50,10),(43,22),(10,22)],'wood',.6,.22); c.ell(26,10,24.5,5,'wood',.4,.85); c.ell(26,10.4,21.5,3.6,'wood',.05,.3); c.rect(15,8,3,5,'wood',.6); c.rect(32,8,3,5,'wood',.6); c.line(8,4,30,13,'greywood',.7); return c
add('boat',boat(C(52,25)),(44,12))
def wreck(c):
    c.poly([(4,48),(14,20),(96,30),(110,48)],'wood',.5,.12); c.poly([(14,20),(96,30),(94,36),(12,27)],'wood',.65,.4)
    for i in range(8): c.cap(20+i*10,46,18+i*10.4,24-(i%3)*5,1.8,1.1,'greywood',.08,.6)
    c.cap(52,44,64,2,2.4,1.4,'wood',.08,.6); c.line(61,8,84,24,'bone',.35); c.poly([(63,6),(82,20),(70,30),(60,26)],'greywood',.55,.2,noise=.5); return c
add('wreck',wreck(C(112,52)),(98,18))
def anchor(c): c.rect(8,3,2.4,16,'metal',.6,.3); c.rect(4,6,10,2,'metal',.6); c.cap(3,14,9,20,1.6,1.8,'metal'); c.cap(15,14,9,20,1.6,1.8,'metal'); return c
add('anchor',anchor(C(18,23)),(10,6))
add('post',(lambda c:(c,c.rect(2,3,5,15,'greywood',.65,.25),c.ell(4.5,3.4,2.6,1.4,'greywood',.5,.9),c.rect(2,8,5,2,'bone',.45))[0])(C(9,19)),(6,6))
def net(c): 
    c.ell(14,9,12.5,6.5,'greywood',.15,.55)
    for i in range(0,28,4): c.line(i,3,i+6,15,'bone',.35); c.line(i+6,3,i,15,'bone',.35)
    m=((c.X-14)/12.6)**2+((c.Y-9)/6.6)**2>1; c.a[m,3]=0; return c
add('net',net(C(28,18)))
def fishcrate(c): crate(c); [c.ell(5+i*3.6,4,2.6,1.4,'pale',.2,.8) for i in range(3)]; return c
add('fishcrate',fishcrate(C(18,20)),(16,10))
def bones(c,s): 
    r=rs(s); 
    for _ in range(4): x,y,a=r.uniform(4,14),r.uniform(5,9),r.uniform(0,3); c.cap(x-math.cos(a)*3.4,y-math.sin(a)*2,x+math.cos(a)*3.4,y+math.sin(a)*2,.9,.9,'bone',.3,.85)
    skull(c,12,6); return c
def skull(c,x,y,k=1.): c.ell(x,y,3.4*k,3.1*k,'bone',.3,.95); c.rect(x-1.6*k,y+2*k,3.2*k,2*k,'bone',.6); c.p(x-1.7*k,y,'black',0); c.p(x+.8*k,y,'black',0); c.p(x-.5,y+1.6*k,'black',.1)
add('bones',bones(C(18,14),3))
def pile(c): 
    r=rs(8); 
    for j in range(5):
        for i in range(6-j): skull(c,5+i*6+j*3+r.uniform(-.6,.6),24-j*5)
    return c
add('skulls',pile(C(40,30)),(34,10))
def pillar(c,rp,br=False):
    h0=26 if br else 4; c.rect(5,h0,14,46-h0,rp,.75,.2,(1,0)); 
    for x in(8,12,16): c.line(x,h0+2,x,44,rp,.18)
    c.rect(2,43,20,5,rp,.6,.35)
    if not br: c.rect(2,2,20,5,rp,.85,.45)
    else: c.poly([(4,27),(8,22),(12,26),(16,20),(20,27)],rp,.75,.4)
    return c
for n,rp in(('stone','stone'),('bone','ash'),('wet','sea')): add('pillar_'+n,pillar(C(24,50),rp),(18,10))
add('pillar_broken',pillar(C(24,50),'stone',True),(18,10))
def shrine(c,lit):
    c.rect(4,30,20,8,'stone',.6,.3); c.poly([(8,30),(20,30),(18,10),(10,10)],'stone',.75,.35,(1,0)); c.ell(14,8,5,5.6,'stone',.3,.95); c.ps([(12,8),(15,8)],'ember' if lit else 'black',.85 if lit else 0); c.poly([(8,14),(20,14),(23,26),(5,26)],'stone',.65,.25,(1,0)); 
    for x in(5,9,17,21): c.rect(x,26,2,4,'bone',.8,.5); 
    if lit: [ (c.p(x+.5,25,'ember',.95),c.p(x+.5,24,'ember',.6)) for x in(5,9,17,21)]
    return c
add('shrine',shrine(C(28,40),True),(20,10),(66,'ember',.9,-14))
def brazier(c,lit):
    c.line(5,14,3,24,'metal',.4); c.line(13,14,15,24,'metal',.3); c.line(9,14,9,22,'metal',.3); c.poly([(1.6,11),(16.4,11),(13,16),(5,16)],'metal',.7,.3); c.ell(9,11,7.2,1.8,'black',.1,.3)
    if lit: c.ell(9,8,4.4,4.6,'ember',.35,.7); c.ell(9,8.6,2.6,3.2,'ember',.7,1); c.cap(9,6,10,1.4,1.8,.5,'ember',.4,.8)
    return c
add('brazier',brazier(C(18,26),True),(12,8),(84,'ember',1.0,-16)); add('brazier_off',brazier(C(18,26),False),(12,8))
def altar(c): c.rect(2,10,44,16,'stone',.6,.25); c.rect(0,7,48,5,'stone',.85,.5); c.poly([(14,7),(34,7),(34,22),(24,26),(14,22)],'blood',.65,.3); c.rect(22,-2,3,10,'gold',.8,.4); c.rect(19,1,9,2.4,'gold',.85); [ (c.rect(x,2,2,5,'bone',.85,.5),c.p(x+.5,1,'ember',.95),c.p(x+.5,0,'ember',.6)) for x in(5,9,38,42)]; return c
add('altar',altar(C(48,28)),(46,14),(70,'ember',.9,-20))
def coffin(c,op): 
    c.poly([(5,2),(15,2),(19,10),(15,34),(5,34),(1,10)],'wood',.65,.3)
    if op: c.poly([(6.4,4),(13.6,4),(16.6,10),(13.4,32),(6.6,32),(3.4,10)],'black',.05,.15)
    else: c.rect(9,7,2,18,'bone',.55); c.rect(6,11,8,2,'bone',.55)
    return c
add('coffin',coffin(C(20,36),False),(18,28)); add('coffin_open',coffin(C(20,36),True),(18,28))
def gate(c):
    for x in(2,40): c.rect(x,8,8,50,'stone',.7,.3,(1,0)); c.rect(x-1,4,10,5,'stone',.85,.5)
    return c
# ---------- Innenräume
def shelf(c,s): 
    c.rect(1,1,30,33,'wood',.4,.2); r=rs(s)
    for y in(4,14,24):
        c.rect(3,y,26,8,'black',.1); x=3
        while x<27: w=r.randint(2,4); h=r.randint(4,8); c.rect(x,y+8-h,w,h,['blood','blue','green','gold','greywood','violet'][r.randint(6)],.65,.35,(1,0)); x+=w+(r.rand()<.2)*2
        c.rect(1,y+8,30,1.6,'wood',.7)
    return c
add('shelf',shelf(C(32,36),1),(30,10)); add('shelf2',shelf(C(32,36),7),(30,10))
def bed(c): c.rect(1,3,20,31,'wood',.5,.25); c.rect(3,6,16,8,'bone',.85,.6); c.rect(2,13,18,18,'blood',.55,.3); c.rect(2,13,18,3,'bone',.7); c.rect(1,1,20,4,'wood',.7,.4); return c
add('bed',bed(C(22,36)),(20,28))
def table(c): c.rect(4,14,3,9,'wood',.4,.2); c.rect(29,14,3,9,'wood',.35,.15); c.rect(1,4,34,11,'wood',.65,.5); c.rect(1,14,34,2,'wood',.3); c.rect(12,2,2,5,'bone',.85); c.p(12.5,1,'ember',.95); c.p(12.5,0,'ember',.6); c.ell(23,8,4,2,'metal',.4,.9); c.ell(23,8,2.4,1.1,'gold',.3,.7); return c
add('table',table(C(36,25)),(34,14),(52,'ember',.8,-18))
add('stool',(lambda c:(c,c.rect(2,6,1.6,6,'wood',.35),c.rect(8,6,1.6,6,'wood',.3),c.ell(6,5,5,2.6,'wood',.35,.8))[0])(C(12,13)))
def stove(c): c.rect(2,10,28,24,'stone',.55,.25); c.rect(0,7,32,5,'stone',.8,.5); c.ell(16,26,8,8,'black',0,.1,clip=c.Y<32); c.ell(16,29,6,3.6,'ember',.3,.95,clip=c.Y<32); c.rect(11,-1,10,9,'stone',.5,.3); return c
add('stove',stove(C(32,36)),(30,14),(70,'ember',.9,-8))
def cauldron(c): c.ell(10,12,8.6,7.4,'black',.2,.8); c.ell(10,7,7.4,2.6,'metal',.3,.7); c.ell(10,7.2,6,1.7,'green',.5,1); return c
add('cauldron',cauldron(C(20,21)),(16,8),(40,'green',.7,-10))
def bell(c,rp='gold',cr=False):
    c.poly([(16,5),(24,5),(28,20),(35,33),(5,33),(12,20)],rp,.9,.15,(1,0)); c.rect(4,31,32,4,rp,.75,.35,(1,0)); c.ell(20,5,4.4,3.4,rp,.2,.9); c.rect(11,18,18,1.4,rp,.25); c.rect(9,25,22,1.2,rp,.25); c.ell(20,37,3,3,'metal',.2,.8)
    if cr: c.line(22,8,20,16,'black',0); c.line(20,16,24,23,'black',0); c.line(24,23,21,32,'black',0)
    return c
add('bell',bell(C(40,42)),(30,12)); add('bell_dead',bell(C(40,42),'moss',True),(30,12))
add('banner',(lambda c:(c,c.rect(1,1,14,2,'wood',.6),c.poly([(2,3),(14,3),(14,26),(8,21),(2,26)],'blood',.6,.25),c.ell(8,11,3,3.4,'bone',.4,.8),c.p(6.5,11,'black',0),c.p(9,11,'black',0))[0])(C(16,28)))
add('torch',(lambda c:(c,c.rect(4,8,2,7,'wood',.5,.25),c.rect(3,7,4,2,'metal',.5),c.ell(5,4.6,2.8,3.4,'ember',.4,1))[0])(C(10,16)),None,(64,'ember',.9,-8))
add('web',(lambda c:(c,[c.line(0,0,x,y,'pale',.45) for x,y in((15,2),(12,8),(7,12),(1,15))],[c.line(a,b,d,e,'pale',.35) for a,b,d,e in((8,1,6,4),(6,4,4,6),(4,6,1,8),(13,2,10,7),(10,7,6,10),(6,10,1,13))])[0])(C(16,16)),out=False)
add('blood',(lambda c:(c,c.ell(9,6,6,3.4,'blood',.15,.4),c.ell(15,9,2.4,1.4,'blood',.15,.4),c.ell(3,10,1.8,1.1,'blood',.15,.4))[0])(C(20,13)),out=False)
# ---------- Interaktiv
def chest(c,op,big=False):
    w=c.w; rp='wood'; m='gold' if big else 'metal'
    if op: c.rect(2,1,w-4,8,rp,.35,.2); c.rect(3,8,w-6,4,'black',.05); c.rect(2,11,w-4,c.h-13,rp,.6,.3)
    else: c.ell(w/2,8,w/2-1.4,6.5,rp,.3,.85,clip=c.Y<9); c.rect(2,8,w-4,c.h-10,rp,.6,.3); c.rect(2,8.4,w-4,1.5,m,.7); c.rect(w/2-1.6,7,3.4,4.6,m,.9,.6); c.p(w/2,9,'black',0)
    for x in(2,w-4): c.rect(x,(11 if op else 5),1.8,c.h-13+(0 if op else 6),m,.75,.45)
    return c
add('chest',chest(C(18,17),False),(16,8)); add('chest_open',chest(C(18,17),True),(16,8))
add('bchest',chest(C(28,24),False,True),(26,10)); add('bchest_open',chest(C(28,24),True,True),(26,10))
add('pot',(lambda c:(c,c.ell(7,9,5.6,5.2,'dirt',.2,.95),c.rect(4,2,6,3,'dirt',.7,.4),c.rect(3,1.4,8,1.6,'dirt',.9),c.rect(2.6,8,9,1.2,'blood',.5))[0])(C(14,16)),(12,8))
add('block',(lambda c:(c,c.rect(1,1,16,12,'stone',.85,.6),c.rect(1,12,16,8,'stone',.45,.25),c.rect(4,4,10,6,'stone',.45,.6),c.ell(9,7,2.4,2,'stone',.15,.35))[0])(C(18,21)),(16,14))
add('plate',(lambda c:(c,c.rect(1,3,14,10,'stone',.75,.55),c.rect(1,12,14,2,'stone',.25),c.rect(4,5,8,5,'gold',.5,.35))[0])(C(16,16)),flat=True)
add('plate_on',(lambda c:(c,c.rect(1,4,14,10,'stone',.45,.4),c.rect(4,6,8,5,'gold',.85,.65))[0])(C(16,16)),flat=True)
def eye(c,o): 
    c.ell(9,9,7.6,7.6,'stone',.3,.9); c.ell(9,9,5.4,3.4 if o else 1.0,'bone' if o else 'black',.5 if o else 0,1 if o else .1)
    if o: c.ell(9,9,2.2,2.6,'blood',.4,.9); c.p(9,9,'black',0)
    c.rect(6,15,6,4,'stone',.4,.2); return c
add('eye',eye(C(18,20),True),(12,8)); add('eye_shut',eye(C(18,20),False),(12,8))
def door(c,k):
    c.rect(0,0,24,32,'stone',.7,.35); c.rect(3,4,18,28,'black',.05)
    c.ell(12,8,9,6,'black',0,.05)
    if k in('wood','lock','boss'):
        rp='wood' if k!='boss' else 'blood'; m=c.ell(12,11,8.6,8.4,rp,.4,.5); c.rect(3.4,11,17.2,21,rp,.55,.3)
        for x in(7,12,16): c.line(x,5,x,31,rp,.12)
        c.rect(3.4,13,17.2,1.8,'metal',.6); c.rect(3.4,25,17.2,1.8,'metal',.5)
        if k=='lock': c.rect(9,16,6,6,'gold',.8,.45); c.p(11.5,18,'black',0); c.p(11.5,19,'black',0)
        elif k=='boss': skull(c,12,18,1.5)
        else: c.p(18,20,'gold',.8)
    if k=='bars':
        for x in(5,9,13,17): c.rect(x,4,1.8,28,'metal',.65,.35)
        c.rect(3.4,10,17.2,1.6,'metal',.6); c.rect(3.4,22,17.2,1.6,'metal',.5)
    return c
for k in('open','wood','lock','bars','boss'): add('door_'+k,(lambda q:(lambda c:(c.rect(0,0,32,32,'stone',.7,.35),c.rect(0,0,32,2,'stone',.85),c.rect(1,10,3,1,'stone',.15),c.rect(28,18,3,1,'stone',.15),c.blit(q,4,0),c)[-1])(C(32,32)))(door(C(24,32),k)),out=False)
add('stairs',(lambda c:(c,c.rect(0,0,24,20,'black',.02),[c.rect(2+i,2+i*4,20-2*i,3.4,'stone',.8-i*.17,.6-i*.14) for i in range(5)])[0])(C(24,20)),flat=True)
add('hatch',(lambda c:(c,c.ell(16,12,15,11,'stone',.3,.8),c.ell(16,12.6,12,8.6,'black',0,.03))[0])(C(32,24)),flat=True)
add('valve',(lambda c:(c,c.rect(8,10,4,11,'metal',.5,.25),c.ell(10,8,7.4,7.4,'gold',.2,.85),c.ell(10,8,5,5,'black',.0,.1),c.rect(9,1.5,2,13,'gold',.7),c.rect(3.4,7,13,2,'gold',.7),c.ell(10,8,2,2,'metal'))[0])(C(20,22)),(12,8))
add('dirtpile',(lambda c:(c,c.ell(12,11,10.6,5.6,'dirt',.15,.7),c.ell(9,8,4,2.6,'dirt',.3,.85))[0])(C(24,18)))
def sidegate(c,k):
    for y in(6,14,22,30): c.rect(3,y-6,3,10,'metal' if k!='boss' else 'blood',.7,.3)
    c.rect(1,0,7,3,'metal',.7,.4); c.rect(1,38,7,3,'metal',.5,.2)
    if k=='lock': c.rect(1,16,8,7,'gold',.85,.45); c.p(4,19,'black',0); c.p(4,20,'black',0)
    return c
for k in('lock','bars'): add('side_'+k,sidegate(C(10,42),k))
add('crackw',(lambda c:(c,[c.line(a,b,d,e,'black',0) for a,b,d,e in((16,2,12,10),(12,10,18,16),(18,16,14,26),(12,10,5,13),(18,16,26,19),(14,26,20,31),(26,19,29,26))],[c.line(a+1,b,d+1,e,'stone',.75) for a,b,d,e in((16,2,12,10),(18,16,14,26))])[0])(C(32,32)),out=False)
add('rubble',(lambda c:(c,[c.ell(4+i*5,8+(i*7)%5,3.4,2.6,'stone',.2,.85) for i in range(5)])[0])(C(28,16)),flat=True)
# ---------- Häuser
def house(w,h,seed,roof,wall='greywood',shop=None,chim=True):
    c=C(w,h); r=rs(seed); fy=h-38
    c.rect(4,fy,w-8,36,wall,.6,.3,noise=.12,seed=seed); 
    for x in np.linspace(4,w-7,max(3,w//22)): c.rect(x,fy,3,36,'wood',.5,.25)
    c.rect(4,fy+17,w-8,2.4,'wood',.5); c.rect(3,h-5,w-6,4,'stone',.6,.3)
    n=max(3,w//22); xs=np.linspace(4,w-7,n)
    for i in range(n-1):
        if (seed+i)%2: c.line(xs[i]+3,fy+17,xs[i+1],fy+1,'wood',.45); c.line(xs[i]+3,fy+16,xs[i+1],fy,'wood',.45)
    # Tür
    dx=w//2-7; c.rect(dx-2,h-27,18,25,'wood',.7,.4); c.ell(dx+7,h-22,7,6,'black',.05,.1); c.rect(dx,h-23,14,21,'wood',.38,.22); [c.line(dx+q,h-24,dx+q,h-3,'wood',.1) for q in(4,9)]; c.p(dx+11,h-13,'gold',.8)
    # Fenster
    for wx in ([12] if w<60 else [10,w-22]) if w>=48 else []:
        lit=(seed+wx)%3!=0; c.rect(wx-1,h-25,13,13,'wood',.65,.4); c.rect(wx,h-24,11,11,'ember' if lit else 'black',.75 if lit else .1,.5 if lit else .2); c.line(wx+5,h-24,wx+5,h-14,'wood',.25); c.line(wx,h-19,wx+10,h-19,'wood',.25)
    # Dach
    if chim: c.rect(w-20,0,9,24,'stone',.65,.3); c.rect(w-21,0,11,3,'stone',.8)
    rh=fy+8; top=6
    m=c.poly([(10,top),(w-10,top),(w-1,rh),(1,rh)],roof,.6,.35)
    for y in range(top,rh,5):
        k=(y-top)/(rh-top); xa=10-9*k; xb=w-10+9*k
        c.line(xa+1,y+4,xb-1,y+4,roof,.1); o=(y//5%2)*3
        for x in range(int(xa)+2+o,int(xb)-1,6):
            c.line(x,y,x,y+3,roof,.14)
            if r.rand()<.22: c.rect(x+1,y,5,4,roof,.25 if r.rand()<.5 else .72)
    c.rect(8,top-2,w-16,3,roof,.85,.5); c.rect(0,rh-1,w,2.4,'wood',.6,.3)
    for _ in range(5): x=r.randint(6,w-6); y=r.randint(top+6,rh-4); c.ell(x,y,r.uniform(2,5),1.6,'moss',.3,.7,clip=m)
    if shop: c.line(w//2+14,h-34,w//2+22,h-34,'metal',.5); c.rect(w//2+15,h-33,10,9,'wood',.7,.5); c.ell(w//2+20,h-28.5,3,3,shop,.4,.95)
    return c
add('house0',house(64,84,1,'blood'),(62,34)); add('house1',house(80,92,2,'cold'),(78,38)); add('house2',house(64,80,4,'dirt'),(62,34)); add('house3',house(96,96,5,'violet'),(94,40)); add('shop',house(80,88,7,'moss','greywood','ember'),(78,36)); add('house4',house(56,78,8,'cold'),(54,32))
def tower(c):
    w,h=c.w,c.h; c.rect(10,40,60,h-42,'cold',.6,.28,(1,0)); 
    for y in range(44,h-4,8):
        c.line(10,y,69,y,'cold',.12)
        for x in range(10+(y//8%2)*6,70,12): c.line(x,y,x,y+7,'cold',.14)
    c.rect(6,h-8,68,7,'cold',.5,.25); c.rect(6,36,68,6,'cold',.8,.45)
    c.poly([(8,37),(72,37),(40,-2)],'black',.75,.25,(1,.2)); 
    c.ell(40,60,13,14,'black',0,.08); c.rect(27,60,26,16,'black',.04)
    b=bell(C(40,42)); c.a[56:78,30:50]=np.where(b.a[2:42:2,0:40:2].repeat(1,0)[:22,:20][...,3:]>0,b.a[2:42:2,0:40:2][:22,:20],c.a[56:76,30:50]) if False else c.a[56:78,30:50]
    c.ell(40,66,7,8,'gold',.1,.8,clip=c.Y<70); c.rect(32,68,16,2.4,'gold',.7,.4,(1,0)); c.rect(33,h-32,14,30,'wood',.4,.2); c.ell(40,h-32,7,6,'wood',.35,.5); c.line(40,h-37,40,h-3,'wood',.08); return c
def cathedral(c):
    w,h=c.w,c.h; rp='cold'
    def wall(x,y,ww,hh,t0,t1):
        c.rect(x,y,ww,hh,rp,t0,t1,(1,0))
        for yy in range(int(y)+7,int(y+hh)-1,8):
            c.line(x,yy,x+ww-1,yy,rp,.14)
            for xx in range(int(x)+(yy//8%2)*7+4,int(x+ww)-1,14): c.line(xx,yy,xx,min(y+hh-1,yy+7),rp,.17)
    wall(40,70,96,h-72,.55,.35)
    for x,s in((2,0),(130,0)):
        wall(x,56,44,h-58,.65,.25); c.rect(x-2,52,48,6,rp,.85,.45); c.poly([(x-1,53),(x+45,53),(x+22,-1)],'black',.8,.2,(1,.25))
        for yy in range(10,52,6): k=(yy+1)/54; c.line(x+22-23*k+1,yy,x+22+23*k-1,yy,'black',.08)
        c.ell(x+22,76,9,10,'black',0,.06); c.rect(x+13,76,18,14,'black',.03); c.ell(x+22,82,5,6,'gold',.1,.7,clip=c.Y<85); c.rect(x+16,84,12,2,'gold',.65)
        c.rect(x+17,104,10,26,'black',.05); c.ell(x+22,104,5,6,'black',0,.05); c.rect(x+19,106,6,22,'violet',.55,.3)
        c.rect(x,h-10,44,9,rp,.55,.3)
    c.poly([(44,72),(132,72),(88,30)],rp,.7,.35,(1,.3)); c.poly([(56,69),(120,69),(88,39)],rp,.4,.25); c.rect(86.6,16,3,16,'gold',.8,.4); c.rect(82,20,12,3,'gold',.8,.5)
    c.ell(88,92,17,17,rp,.5,.95); c.ell(88,92,14,14,'black',0,.06)
    for i in range(8): 
        a=i*math.pi/4; c.ell(88+math.cos(a)*8.6,92+math.sin(a)*8.6,3.5,3.5,['blood','ember','violet','blue'][i%4],.45,.8)
    c.ell(88,92,3.6,3.6,'ember',.5,1)
    c.rect(66,h-52,44,50,rp,.75,.4); c.ell(88,h-50,22,13,rp,.4,.85,clip=c.Y<h-48); c.ell(88,h-40,14,13,'black',0,.05); c.rect(74,h-40,28,38,'black',.03); c.rect(75,h-38,12.4,36,'wood',.42,.22); c.rect(88.6,h-38,12.4,36,'wood',.38,.18); [c.line(x,h-37,x,h-3,'wood',.08) for x in(79,83,92,97)]; c.rect(75,h-28,26,2,'metal',.6); c.rect(75,h-13,26,2,'metal',.5); c.p(85,h-20,'gold',.9); c.p(90,h-20,'gold',.9)
    c.rect(62,h-5,52,5,'stone',.7,.4)
    for x in(50,122): c.rect(x-2,100,9,30,'black',.04); c.ell(x+2.5,100,4.5,6,'black',0,.04); c.rect(x,102,5,26,'blood',.5,.25)
    return c
add('cathedral',cathedral(C(176,190)),(174,70)); add('turm',tower(C(80,150)),(68,44))
def hut(c): c.rect(6,34,44,28,'greywood',.4,.2,noise=.2); [c.line(x,34,x,61,'greywood',.1) for x in range(8,50,5)]; c.rect(21,40,14,22,'black',.05); c.poly([(28,2),(56,38),(0,38)],'moss',.55,.2,noise=.4); [c.line(28-(y-2)*.75,y,28+(y-2)*.75,y,'moss',.1) for y in range(10,38,6)]; c.ell(28,30,4,4,'ember',.5,.95); return c
add('hut',hut(C(56,64)),(48,24))
def mausol(c): c.rect(6,26,60,44,'ash',.6,.3,(1,0)); [c.line(6,y,65,y,'ash',.14) for y in range(34,70,8)]; c.poly([(0,28),(72,28),(36,4)],'ash',.8,.35); c.poly([(12,26),(60,26),(36,10)],'ash',.4,.3); skull(c,36,19,1.5); c.rect(2,26,68,4,'ash',.85,.5); [c.rect(x,30,6,40,'ash',.85,.35,(1,0)) for x in(9,57)]; c.ell(36,46,11,9,'black',0,.04); c.rect(25,46,22,24,'black',.02); c.rect(2,69,68,5,'ash',.65,.35); return c
add('mausoleum',mausol(C(72,75)),(68,34)); 
def nest(c):
    r=rs(4); c.ell(44,58,40,20,'greywood',.05,.5)
    for _ in range(90): a=r.uniform(0,6.28); x,y=44+math.cos(a)*36,54+math.sin(a)*16; b=a+1.57+r.uniform(-.5,.5); c.cap(x-math.cos(b)*8,y-math.sin(b)*4,x+math.cos(b)*8,y+math.sin(b)*4,1.1,.6,'greywood',.1,.75)
    c.ell(44,58,17,13,'black',0,.05); [c.cap(q,40,q+(q-44)*.5,10+abs(q-44)*.5,2.4,.8,'greywood',.08,.6) for q in(20,32,56,68)]; skull(c,24,64); skull(c,66,62); return c
add('nest',nest(C(88,80)),(76,30))
def chapel(c): c.rect(8,34,64,46,'sea',.55,.25,(1,0)); [c.line(8,y,71,y,'sea',.12) for y in range(42,80,8)]; c.poly([(2,36),(78,36),(40,4)],'sea',.7,.2); [c.line(40-(y-4)*1.15,y,40+(y-4)*1.15,y,'sea',.1) for y in range(12,36,6)]; c.rect(38.6,-1,3,10,'bone',.6); c.rect(35,2,10,2.4,'bone',.6); c.ell(40,56,10,10,'black',0,.04); c.rect(30,56,20,24,'black',.02); [ (c.rect(x,48,6,14,'green',.6,.3)) for x in(16,58)]; return c
add('chapel',chapel(C(80,82)),(76,34),(60,'green',.5,-30))
# ---------- Aufsammeln, Symbole 16x16
def ic(f): c=C(16,16); f(c); return c
def heart(c,rp='blood',k=1): c.ell(5.2,6,3.6,3.4,rp,.4,.95); c.ell(10.8,6,3.6,3.4,rp,.4,.85); c.poly([(1.8,7.2),(14.2,7.2),(8,14.4)],rp,.68,.4)
add('i_heart',ic(heart)); add('i_heartc',ic(lambda c:(heart(c),c.ell(5,5,1.4,1.2,'bone',.8,1),c.rect(7,0,2,3,'gold',.8))))
add('i_coin',ic(lambda c:(c.ell(8,8,4.6,5.4,'gold',.3,.95),c.rect(7.2,5,1.8,6,'gold',.25)))); add('i_coin5',ic(lambda c:(c.ell(8,8,5.4,6,'pale',.3,.95),c.rect(7.2,5,1.8,6,'pale',.25)))); add('i_coin20',ic(lambda c:(c.ell(8,8,6.4,6.6,'blood',.3,.95),skull(c,8,7.4))))
add('i_bomb',ic(lambda c:(c.ell(7.5,9.5,5.4,5.2,'black',.2,.95),c.rect(6,3,3.4,2.4,'metal',.6),c.line(8,3,12,1,'bone',.6),c.p(12,1,'ember',.9),c.p(13,0,'ember',.6))))
add('i_bow',ic(lambda c:([c.p(4+int(6.4*math.sin(t)),1+int(13*t/math.pi),'bone',.8) for t in np.linspace(0,math.pi,40)],[c.p(5+int(6.4*math.sin(t)),1+int(13*t/math.pi),'bone',.45) for t in np.linspace(0,math.pi,40)],c.line(4,1,4,14,'pale',.6),c.line(1,8,13,8,'wood',.7),c.ps([(14,8),(13,7),(13,9)],'metal',.9))))
add('i_arrow',ic(lambda c:(c.line(3,13,12,4,'wood',.7),c.ps([(13,3),(12,3),(13,4),(11,3),(13,5)],'metal',.9),c.ps([(2,12),(3,11),(4,14),(5,13),(2,14)],'bone',.8))))
add('i_key',ic(lambda c:(c.ell(5,5,3.6,3.6,'gold',.3,.95),c.ell(5,5,1.4,1.4,'black',0,0),c.cap(7,7,13,13,1,1,'gold',.4,.8),c.ps([(12,14),(11,13),(13,11)],'gold',.7))))
add('i_bkey',ic(lambda c:(skull(c,6,5,1.2),c.cap(8,8,14,14,1.2,1.2,'blood',.4,.9),c.ps([(12,15),(11,14),(15,12)],'blood',.7))))
add('i_sword',ic(lambda c:(c.cap(6,10,13,3,1.3,.8,'pale',.4,1),c.line(3,8,8,13,'gold',.7),c.cap(4,12,2.4,13.6,1,1,'wood',.3,.7))))
add('i_sword2',ic(lambda c:(c.cap(6,10,13,3,1.8,1,'sea',.4,1),c.line(3,8,8,13,'pale',.8),c.cap(4,12,2.4,13.6,1,1,'violet',.3,.7),c.p(9,7,'green',1))))
add('i_bell',ic(lambda c:(c.poly([(5.6,5),(10.4,5),(13.4,12),(2.6,12)],'gold',.95,.3,(1,0)),c.ell(8,5,2.6,2.4,'gold',.3,.9),c.rect(2,11,12,1.8,'gold',.7,.4,(1,0)),c.rect(7,0.4,2,3,'wood',.6),c.ell(8,13.8,1.4,1.2,'metal'))))
add('i_root',ic(lambda c:(c.cap(8,3,7,9,1.8,2.4,'green',.2,.8),c.cap(7,9,3,14,1.6,.7,'green',.2,.8),c.cap(7,9,11,14,1.6,.7,'green',.2,.8),c.cap(8,3,12,1,1,.5,'moss',.4,.9))))
add('i_letter',ic(lambda c:(c.rect(2,4,12,9,'bone',.85,.65),c.line(2,4,8,9,'bone',.4),c.line(13,4,8,9,'bone',.4),c.ell(8,9,1.8,1.8,'blood',.4,.9))))
add('i_potion',ic(lambda c:(c.ell(8,10,4.8,4.6,'pale',.3,.8),c.ell(8,10.8,3.8,3.4,'blood',.35,.95),c.rect(6.4,2,3.2,5,'pale',.7),c.rect(6.2,1,3.6,2,'wood',.6))))
add('i_shard',ic(lambda c:(heart(c),[c.a.__setitem__((slice(0,16),slice(8,16),3),0)])))
def mk(f): 
    c=C(20,20); f(c); return c
def eyes(c,rp='black',t=0,y=9,dx=3.4,w=2.4,h=1.8): c.ell(10-dx,y,w,h,rp,t,t+.05); c.ell(10+dx,y,w,h,rp,t,t+.05)
add('m_rabe',mk(lambda c:([c.cap(10+q*1.6,5,10+q*3,1+abs(q)*.8,1.4,.5,'black',.3,.9) for q in(-2,-1,0,1,2)],c.ell(10,9,7.4,6.4,'black',.25,.95),c.ps([(6,8),(7,8),(12,8),(13,8)],'blood',.85),c.poly([(7.4,9),(12.6,9),(10.4,18.6),(9.6,18.6)],'gold',.9,.4))))
add('m_stein',mk(lambda c:(c.poly([(3,4),(8,1.4),(15,2.4),(18,8),(16.4,16),(10,19),(4,16),(1.6,9)],'stone',.85,.35),c.rect(3,6,14,2,'stone',.95,.7),eyes(c,'ember',.75,9.6,3.6,1.8,1.2),c.rect(5,14,10,1.4,'black',.05),c.line(13,2,11,6,'stone',.1),c.ell(5,4,2.4,1.2,'moss',.4,.8))))
add('m_tiefe',mk(lambda c:(c.poly([(10,0),(12,4),(8,4)],'sea',.9,.6),c.ell(10,10,7.4,8.2,'sea',.25,.95),c.ell(6.4,8.6,2.6,2.6,'pale',.7,1),c.ell(13.6,8.6,2.6,2.6,'pale',.7,1),c.ps([(6,8),(13,8),(6,9),(13,9)],'black',0),[c.p(x,14+(x%2),'pale',.9) for x in range(5,15)],c.line(1,10,3,12,'sea',.7),c.line(18,10,16,12,'sea',.7))))
add('m_kerze',mk(lambda c:(c.ell(10,11,7,7.4,'bone',.45,1),c.rect(9,0,2.2,5,'bone',.9,.6),c.p(9.5,0,'ember',.9),c.ell(10,2,1.4,1.8,'ember',.6,1),eyes(c,'ember',.55,10,3.2,1.8,2.2),[c.line(x,5,x,8+(x%4),'bone',1) for x in(4,7,13,16)],c.ell(10,15,1.8,1.3,'black',0,.05))))
add('m_hetz',mk(lambda c:(c.poly([(3,1),(7,5),(4,9)],'greywood',.8,.4),c.poly([(17,1),(13,5),(16,9)],'greywood',.7,.3),c.ell(10,9,6.6,6,'greywood',.3,.9),c.ell(10,14,3.6,4.6,'greywood',.4,.95),c.ell(10,17,1.8,1.3,'black',0,.2),c.ps([(6,8),(7,8),(12,8),(13,8)],'gold',.9),c.line(10,4,10,10,'greywood',.2))))
add('m_toten',mk(lambda c:(c.ell(10,8.4,7.6,7,'bone',.45,1),c.rect(6,13,8,5,'bone',.75,.5),eyes(c,'black',0,8.6,3.2,2.2,2.4),c.poly([(9,12),(11,12),(10,10.4)],'black',.05,0),[c.line(x,15,x,17,'black',.1) for x in(7,9,11,13)],c.line(12,1,10,5,'bone',.15))))
add('m_zwoelf',mk(lambda c:(c.ell(10,10,7.4,8.4,'pale',.5,1),c.ps([(6,8),(7,8),(12,8),(13,8),(6,9),(13,9)],'black',0),c.line(6,10,6,15,'gold',.8),c.line(13,10,13,15,'gold',.8),c.rect(8.6,14,3,1,'black',.1),[c.line(10,3,10+math.cos(a)*9,3-abs(math.sin(a))*3,'gold',.85) for a in(0,.7,1.57,2.4,3.14)],c.ell(2.4,12,1.6,2,'gold'),c.ell(17.6,12,1.6,2,'gold'))))
# ---------- Geschosse, Effekte
add('p_arrow',(lambda c:(c,c.line(1,2,11,2,'wood',.7),c.ps([(12,2),(11,1),(11,3)],'metal',.9),c.ps([(0,1),(0,3),(1,1),(1,3)],'bone',.8))[0])(C(14,5)),out=False)
add('p_feather',(lambda c:(c,c.cap(2,3,12,3,1.8,.6,'violet',.2,.95),c.line(1,3,12,3,'pale',.8))[0])(C(14,6)))
add('p_bone',(lambda c:(c,c.cap(3,3,9,9,1.2,1.2,'bone',.5,1),c.ell(2.4,3.6,1.5,1.5,'bone',.6,1),c.ell(3.6,2.4,1.5,1.5,'bone',.6,1),c.ell(9.4,8.4,1.5,1.5,'bone',.6,1),c.ell(8.4,9.6,1.5,1.5,'bone',.6,1))[0])(C(12,12)))
add('p_spit',(lambda c:(c,c.ell(5,5,4,4,'green',.4,1))[0])(C(10,10))); add('p_orb',(lambda c:(c,c.ell(6,6,5,5,'violet',.4,1),c.ell(5,5,2,2,'pale',.8,1))[0])(C(12,12))); add('p_drop',(lambda c:(c,c.ell(6,6,4.6,4.6,'sea',.3,1))[0])(C(12,12)))
def slash(f):
    c=C(48,48); a0,a1=[(-.35,.55),(-.1,1.25),(.5,1.3)][f]; th=np.arctan2(c.Y-24,c.X-24); r=np.hypot(c.X-24,c.Y-24)
    t=(th+math.pi/2+.0)/(math.pi)  # 0..1 rechts
    lo,hi=[(-.8,.15),(-.75,.8),(-.1,.95)][f]; u=(th-lo*1.35)/((hi-lo)*1.35)
    w=np.clip(u,0,1); m=(u>=0)&(u<=1)&(r<21.5)&(r>21.5-12.5*np.sin(np.clip(u,0,1)*math.pi*.5)**.8*(1 if f<2 else .45))
    k=np.clip((r-11)/10,0,1)*.6+w*.4; c._put(m,'pale',.35+.65*k,.3); return c
for f in range(3): add('fx_slash%d'%f,slash(f),out=False)
def boom(f):
    c=C(48,48); r=rs(f); R0=[9,17,20,20][f]
    for _ in range(16):
        a=r.uniform(0,6.28); d=r.uniform(0,R0*.65); q=r.uniform(3,7)*(1 if f<3 else .6); c.ell(24+math.cos(a)*d,24+math.sin(a)*d*.9,q,q,['ember','ember','blood','ash'][f],[.6,.45,.2,.15][f],[1,.95,.8,.6][f])
    return c
for f in range(4): add('fx_boom%d'%f,boom(f),out=False)
for f in range(4): add('fx_puff%d'%f,(lambda c:(c,[c.ell(12+math.cos(a)*(2+f*2.4),12+math.sin(a)*(2+f*2.2),[3.6,3.6,2.6,1.4][f],[3.6,3.4,2.4,1.2][f],'pale',.2,.75) for a in np.linspace(0,6.28,7)[:-1]])[0])(C(24,24)),out=False)
for f in range(3): add('fx_splash%d'%f,(lambda c:(c,[c.p(12+math.cos(a)*(3+f*3),14+math.sin(a)*(1.4+f*1.4)-(3-abs(1-f)*2),'sea',.9-f*.15) for a in np.linspace(0,6.28,18)],[c.p(12+q*3,12-f*3+abs(q)*2,'pale',.8) for q in(-1,0,1)])[0])(C(24,24)),out=False)
# ---------- Monster
def crow(f):
    c=C(28,22); 
    if f==2: c.ell(13,12,6,4.6,'black',.2,.95); c.cap(8,13,2,16,2.4,1,'black',.2,.7); c.ell(18,7.6,3.6,3.4,'black',.25,1); c.poly([(20.6,6.6),(26,9),(20.6,9.6)],'gold',.8,.4); c.p(18.6,7,'blood',.9); c.line(12,16,12,20,'gold',.5); c.line(15,16,15,20,'gold',.5)
    else:
        y=[-7,5][f]
        c.cap(12,10,5,10+y,3,1.2,'black',.15,.7); c.cap(12,11,4,13,2,1,'black',.2,.6); c.ell(14,11,6,3.8,'black',.2,.95); c.cap(14,10,12,10+y*1.2,3.6,1.4,'black',.3,1); c.ell(20,9,3.3,3,'black',.25,1); c.poly([(22,8),(27,10),(22,11)],'gold',.8,.4); c.p(20.6,8.4,'blood',.9)
    return c
for f in range(3): add('e_kraehe%d'%f,crow(f))
def mhand(f):
    c=C(28,34); h=[9,20,25][f]; b=30
    c.ell(14,b,11,3.4,'moss',.05,.4); c.cap(14,b,14,b-h+7,4,3.2,'moss',.1,.75,clip=None) if False else c.cap(14,b,14,b-h+7,4,3.2,'moss',.1,.75)
    c.ell(14,b-h+5,4.8,4.2,'moss',.2,.9)
    for i,q in enumerate((-4.4,-1.6,1.4,4.2)): k=[2,5,3.4][f]; c.cap(14+q,b-h+4,14+q*(1.6 if f==1 else .9),b-h+3-k-(i in(1,2))*1.4,1.5,1,'moss',.2,.95); c.p(14+q*(1.6 if f==1 else .9),b-h+2-k-(i in(1,2))*1.4,'bone',.8)
    c.ell(14,b-h+5.4,1.6,1.2,'blood',.5,.9) if f else None; c.ell(14,b+1,9,1.8,'water',.1,.5); return c
for f in range(3): add('e_hand%d'%f,mhand(f))
def spitter(f):
    c=C(28,28); c.ell(14,24,9,3,'moss',.1,.5)
    for q in(-1,1): c.cap(14,22,14+q*10,18+f*2,2,.8,'moss',.15,.8)
    k=1+f*.12; c.ell(14,14,8*k,8/k,'green',.12,.8); 
    for q in range(5): c.cap(14+(q-2)*3,8,14+(q-2)*4.4,3+abs(q-2),1.3,.5,'blood',.25,.85)
    c.ell(14,15,5,[1.2,3.8][f],'black',0,.05); [c.p(x,13+(f==0)*1-(f==1)*2,'bone',.95) for x in(10,12,15,17)]; [c.p(x,17+(f==1),'bone',.8) for x in(11,14,16)]; c.ps([(9,10),(18,10)],'ember',.8); return c
for f in range(2): add('e_speier%d'%f,spitter(f))
def moth(f):
    c=C(28,20); w=[10,5][f]; 
    for q in(-1,1): c.poly([(14,8),(14+q*w,2+f*3),(14+q*(w+2),10),(14,13)],'greywood',.85,.35); c.ell(14+q*w*.6,8,1.8,1.8,'blood',.3,.8); c.cap(14,12,14+q*w*.7,16,2.4,1.4,'greywood',.2,.7)
    c.ell(14,11,2.6,5,'ash',.2,.9); c.ps([(12,7),(15,7)],'ember',.9); c.line(13,5,10,1,'ash',.6); c.line(15,5,18,1,'ash',.6); return c
for f in range(2): add('e_motte%d'%f,moth(f))
def shade_(f):
    c=C(36,40); r=rs(f)
    c.poly([(18,3),(27,12),(29,34),(24,30+f*3),(20,36-f*3),(15,31+f*2),(10,36-f),(7,34),(9,12)],'violet',.3,.05,noise=.2); c.ell(18,12,8,9,'violet',.02,.4); c.ell(14.5,11,1.8,2.4+f,'pale',.9,1); c.ell(21.5,11,1.8,2.4+f,'pale',.9,1); c.ell(18,18,2.6,3+f*1.4,'black',0,0)
    for q in(-1,1): c.cap(18+q*8,18,18+q*14,24+q*(f*2-1)*2,2,1,'violet',.05,.45); [c.line(18+q*14,24+q*(f*2-1)*2,18+q*(15+i),29,'pale',.5) for i in(-1,1)]
    return c
for f in range(2): add('e_mahr%d'%f,shade_(f))
def jelly(f):
    c=C(24,30); h=[7,5.6][f]; [c.line(6+i*3,13,6+i*3+math.sin(i+f*2)*2,25-(i%2)*4,'sea',.75-.1*(i%3)) for i in range(5)]; c.ell(12,10,[8,9.4][f],h,'sea',.3,1); c.ell(12,9,3.4,2.6,'green',.6,1); return c
for f in range(2): add('e_qualle%d'%f,jelly(f),light=(40,'green',.7,-14))
def rat(f):
    c=C(22,14); c.ell(10,8,6,3.8,'greywood',.15,.8); c.ell(16,8.6,3.2,2.6,'greywood',.25,.9); c.p(17,8,'blood',.9); c.ell(14.6,5.6,1.4,1.4,'flesh',.5,.8); [c.p(4-i,8+(i+f*2)%3,'flesh',.6) for i in range(5)]; c.ps([(7+f,12),(12-f,12)],'flesh',.6); return c
for f in range(2): add('e_ratte%d'%f,rat(f))
def cat(f):
    c=C(20,18); c.ell(8,11,5,4,'black',.2,.95); c.ell(14,8,3.4,3,'black',.25,1); c.ps([(12,4),(16,4),(12,5),(16,5)],'black',.7); c.ps([(13,8),(15,8)],'gold',.9); c.cap(4,11,1.6,5+f*2,1.1,.8,'black',.3,.8); c.rect(5,14,1.6,2,'black',.5); c.rect(11,14,1.6,2,'black',.5); return c
for f in range(2): add('e_katze%d'%f,cat(f))
# ---------- Bosse
def queen(f):
    c=C(136,100); cx,cy=68,46
    wy=[-26,18,-8,24][f]; wx=[46,50,34,54][f]
    for q in(-1,1):
        for i in range(8):
            t=i/7; bx=cx+q*(8+t*wx*.8); by=cy-4+wy*t*.8; c.cap(bx,by,bx+q*(4+t*9),by+22-8*abs(t-.4)+(6 if f==2 else 0),4,1.2,'black',.08,.62)
        c.cap(cx+q*6,cy-4,cx+q*(6+wx*.5),cy-6+wy*.55,6,4.6,'black',.15,.9); c.cap(cx+q*(6+wx*.5),cy-6+wy*.55,cx+q*(8+wx),cy-4+wy*.8,4.6,1.6,'black',.15,.95)
        for i in range(4): c.p(cx+q*(12+i*9),cy-7+wy*(.2+i*.17),'violet',.7)
    c.ell(cx,cy+8,14,20,'black',.15,.9); 
    for y in range(5):
        for x in range(-2,3): c.cap(cx+x*5+(y%2)*2,cy-2+y*5,cx+x*5.4+(y%2)*2,cy+3+y*5,2,.7,'black',.2,.95)
    c.line(cx-10,cy-6,cx+10,cy-3,'bone',.6); c.line(cx-10,cy-5,cx+10,cy-2,'bone',.4); c.line(cx+4,cy-4,cx+5,cy+12,'bone',.55)
    for q in(-1,1): c.cap(cx+q*6,cy+26,cx+q*8,cy+36,2,1.4,'gold',.2,.7); [c.line(cx+q*8,cy+36,cx+q*8+k*4,cy+41,'gold',.7) for k in(-1,0,1)]
    hy=cy-18+(4 if f==2 else 0); c.ell(cx,hy,10,9.6,'bone',.25,.95); c.ell(cx-4.4,hy-.6,3.2,3.4,'black',0,.05); c.ell(cx+4.4,hy-.6,3.2,3.4,'black',0,.05)
    for q in(-4.4,4.4): c.ell(cx+q,hy-.4,1.3,1.4,'blood' if f!=3 else 'ash',.6,1)
    c.poly([(cx-4.6,hy+3),(cx+4.6,hy+3),(cx+1,hy+20),(cx-1,hy+20)],'bone',.95,.3); c.line(cx,hy+5,cx,hy+18,'bone',.25)
    for q in(-8,-4,0,4,8): c.cap(cx+q,hy-7,cx+q*1.4,hy-16+abs(q)*.5,1.5,.5,'gold',.3,.95)
    return c
for f in range(4): add('b_koenigin%d'%f,queen(f))
def warden(f):
    c=C(112,104); cx,cy=56,44+(6 if f==2 else 0)
    for q in(-1,1): c.cap(cx+q*9,cy+26,cx+q*14,cy+44,5,4,'bone',.12,.75); c.ell(cx+q*15,cy+52-(6 if f==2 else 0),8,4.6,'bone',.2,.85)
    c.cap(cx,cy+4,cx,cy+28,4,4,'bone',.1,.6); c.ell(cx,cy+28,13,6,'bone',.12,.75)
    c.ell(cx,cy+6,24,16,'ash',.02,.25)
    if f!=2:
        for y in range(4): 
            for q in(-1,1): c.cap(cx+q*1.5,cy-5+y*6.4,cx+q*(23-y*2.4),cy-3+y*6.6,2.5,2.1,'bone',.15,.95); c.cap(cx+q*(23-y*2.4),cy-3+y*6.6,cx+q*(20-y*2),cy+2+y*6.6,2.1,1.4,'bone',.1,.7)
        c.ell(cx,cy+6,5,5,'ember',.1,.55)
    else:
        for q in(-1,1): 
            for y in range(3): c.cap(cx+q*8,cy+4+y*6,cx+q*(26-y*2),cy+0+y*7,2,1.2,'bone',.1,.7)
        c.ell(cx,cy+8,8,8,'ember',.3,1); c.ell(cx,cy+8,4,4,'blood',.5,1)
    for i,q in enumerate((-1,1)):
        up=(f==1 and q==1); ax,ay=cx+q*26,cy-8; ex,ey=(cx+q*40,cy-24) if up else (cx+q*38,cy+12); hx,hy=(cx+q*36,cy-40) if up else (cx+q*36,cy+32)
        c.ell(ax,ay,8,7,'bone',.2,.95); c.cap(ax,ay,ex,ey,4,3.4,'bone',.12,.85); c.cap(ex,ey,hx,hy,3.6,3,'bone',.12,.85); c.ell(hx,hy+(-3 if up else 3),7,6.6,'bone',.2,.95); [c.cap(hx+k*3.4,hy+(-7 if up else 7),hx+k*4.4,hy+(-12 if up else 12),1.6,.9,'bone',.2,.8) for k in(-1,0,1)]
    hy=cy-22+(8 if f==2 else 0); c.ell(cx,hy,13,12,'bone',.25,1); c.rect(cx-8,hy+8,16,8,'bone',.75,.45); c.ell(cx-5.4,hy+1,4,4.2,'black',0,.03); c.ell(cx+5.4,hy+1,4,4.2,'black',0,.03); [c.ell(cx+q*5.4,hy+1.4,1.6,1.6,'ember' if f!=2 else 'ash',.7,1) for q in(-1,1)]; c.poly([(cx-2,hy+8),(cx+2,hy+8),(cx,hy+4)],'black',.05,0); [c.line(cx+x,hy+11,cx+x,hy+15,'black',.1) for x in(-6,-3,0,3,6)]
    c.line(cx+6,hy-11,cx+2,hy-4,'bone',.15); [c.cap(cx+q*10,hy-8,cx+q*19,hy-17,3,1,'bone',.15,.8) for q in(-1,1)]
    return c
for f in range(3): add('b_waerter%d'%f,warden(f))
def lamp_(f):
    c=C(120,76); cx,cy=56,46
    c.poly([(16,cy),(2,cy-16),(8,cy),(2,cy+16)],'sea',.7,.2); c.ell(cx,cy,42,25,'sea',.06,.8); [c.cap(cx-20+i*9,cy-20-4*math.sin(i*.6),cx-26+i*9,cy-32-3*math.sin(i*.6),2,.6,'sea',.2,.8) for i in range(6)]
    r=rs(2); [c.ell(cx+r.uniform(-30,16),cy+r.uniform(-14,14),r.uniform(1,3),r.uniform(1,2),'sea',.05,.4) for _ in range(18)]
    c.poly([(cx-6,cy+6),(cx+8,cy+4),(cx+0,cy+24),(cx-12,cy+20)],'sea',.65,.25)
    if f==1: c.ell(cx+28,cy+6,17,17,'black',0,.06); k=16
    else: c.ell(cx+30,cy+9,14,5,'black',0,.06); k=5
    for i in range(7): 
        a=-1.2+i*.4; x=cx+18+i*4; c.poly([(x-1.6,cy+6-k*.95+abs(i-3)*k*.12),(x+1.6,cy+6-k*.95+abs(i-3)*k*.12),(x,cy+6-k*.95+7+abs(i-3)*k*.12)],'bone',1,.6); c.poly([(x-1.6,cy+8+k*.8-abs(i-3)*k*.1),(x+1.6,cy+8+k*.8-abs(i-3)*k*.1),(x,cy+2+k*.8-abs(i-3)*k*.1)],'bone',.9,.5)
    c.ell(cx+20,cy-12,5.4,5.4,'pale',.4,1); c.ell(cx+21.6,cy-12,2.4,3 if f<2 else 1,'black',0,0)
    pts=[(cx+10,cy-23),(cx+22,cy-40),(cx+42,cy-40),(cx+52,cy-28)]; [c.line(*pts[i],*pts[i+1],'sea',.7) for i in range(3)]; c.ell(cx+53,cy-24,5,5,'ember' if f<2 else 'metal',.5,1); return c
for f in range(3): add('b_lampreta%d'%f,lamp_(f))
def mother(f):
    c=C(200,150); cx,cy=100,78; r=rs(6)
    for q in(-1,1):
        for i in range(9): a=i/8; c.cap(cx+q*(20+a*30),cy-30+a*20,cx+q*(50+a*42+r.uniform(-6,6)),cy+44+r.uniform(-8,24),7-a*3,2,'water',.15,.95)
    c.ell(cx,cy,50,58,'pale',.02,.72); c.ell(cx,cy+34,30,24,'pale',.05,.6)
    for q in(-1,1):
        c.ell(cx+q*20,cy-6,13,11,'black',0,.1); c.ell(cx+q*20,cy-4,7,7 if f!=2 else 2,'sea',.4,1); c.ell(cx+q*20,cy-4,2.6,4 if f!=2 else 1,'black',0,0)
        for i in range(4): c.line(cx+q*(14+i*4),cy+6,cx+q*(13+i*4.4),cy+22+(i*7)%13,'water',.55)
        c.cap(cx+q*32,cy-20,cx+q*10,cy-15,2.6,2,'pale',.1,.45)
    c.poly([(cx-4,cy+2),(cx+4,cy+2),(cx+6,cy+16),(cx-6,cy+16)],'pale',.5,.15); 
    mh=[4,22,12][f]; c.ell(cx,cy+34,17,mh,'black',0,.04)
    if f: [c.poly([(cx+x-1.8,cy+34-mh+3+abs(x)*.25),(cx+x+1.8,cy+34-mh+3+abs(x)*.25),(cx+x,cy+34-mh+11+abs(x)*.25)],'bone',1,.6) for x in(-10,-5,0,5,10)]
    if f==1: c.ell(cx,cy+40,8,8,'gold',.2,1); c.rect(cx-9,cy+44,18,3,'gold',.8,.4)
    c.poly([(cx-46,cy-34),(cx+46,cy-34),(cx+40,cy-50),(cx-40,cy-50)],'gold',.7,.2,(1,0))
    for i in range(7): x=cx-42+i*14; c.poly([(x-5,cy-46),(x+5,cy-46),(x,cy-70+abs(i-3)*4)],'gold',.85,.3,(1,0)); c.ell(x,cy-42,2.4,2.4,'blood' if i%2 else 'sea',.4,1)
    for i in range(10): x=cx-48+i*10.6; c.cap(x,cy-36,x+r.uniform(-8,8),cy-6+r.uniform(-14,10)-20*(3<i<6),2.4,1,'moss',.05,.55) if not 2<i<7 else None
    return c
for f in range(3): add('b_mutter%d'%f,mother(f))
def bhand(f):
    c=C(56,60); c.cap(28,58,28,34,9,8,'pale',.05,.6); c.ell(28,28,14,12,'pale',.1,.75)
    for i,q in enumerate((-11,-4,4,11)): k=[18,8][f]; c.cap(28+q,22,28+q*1.3,22-k+abs(q)*.4,3.6,2.4,'pale',.12,.8); c.cap(28+q*1.3,22-k+abs(q)*.4,28+q*1.4,16-k+abs(q)*.4,1.8,.6,'black',.2,.8)
    c.cap(16,30,6,22,3.4,2.2,'pale',.1,.7); return c
for f in range(2): add('b_hand%d'%f,bhand(f))
add('b_kreuz',(lambda c:(c,c.ell(8,8,6,6,'ember',.4,1))[0])(C(16,16)))
# ---------- Packen
def pack():
    items=sorted(O.items(),key=lambda kv:-kv[1][0].h); W=1024; x=y=rowh=0; pos={}
    for n,(c,m) in items:
        if x+c.w+2>W: x=0; y+=rowh+2; rowh=0
        pos[n]=(x,y); x+=c.w+2; rowh=max(rowh,c.h)
    H=y+rowh; A=C(W,H); meta={}
    for n,(c,m) in items:
        X,Y=pos[n]; A.a[Y:Y+c.h,X:X+c.w]=c.a; d={'r':[X,Y,c.w,c.h]}
        for k,v in m.items():
            if v is not None: d[k]=v
        meta[n]=d
    im=A.img(); im.save(OUT+'objs.png'); json.dump(meta,open(OUT+'../../data/objs.json','w'),separators=(',',':'))
    bg=Image.new('RGB',im.size,(52,56,60)); bg.paste(im,(0,0),im); print(im.size,len(O)); return bg
if __name__=='__main__':
    bg=pack(); w,h=bg.size; bg.crop((0,0,w,h//2)).resize((w*2,h//2*2),0).save('/tmp/o1.png'); bg.crop((0,h//2,w,h)).resize((w*2,(h-h//2)*2),0).save('/tmp/o2.png')
