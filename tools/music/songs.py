import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from synth import *
# Hauptthema „Dreinacht“ (d-Moll, 3/4, 16 Takte)
A='d4:2 e4 | f4:2 a4 | g4:1.5 f4:.5 e4 | f4:3 | d4:2 f4 | a4:2 d5 | c#5:1.5 a4:.5 e4 | a4:3 |'
B='b-4:2 a4 | g4:2 b-4 | a4:1.5 g4:.5 f4 | e4:3 | f4:2 e4 | d4:1.5 e4:.5 f4 | e4:2 c#4 | d4:3 |'
CH=['d3 a3 d4 f4','f3 a3 c4 f4','c3 g3 c4 e4','f3 a3 c4 f4','b-2 f3 b-3 d4','d3 a3 d4 f4','a2 e3 a3 c#4','a2 e3 a3 c#4','g2 d3 b-3 d4','e-3 b-3 e-4 g4','f3 c4 f4 a4','a2 e3 g3 c#4','b-2 f3 b-3 d4','g2 d3 g3 b-3','a2 e3 g3 c#4','d3 a3 d4 f4']
def waltz(s,ins,st,v,pan=.3,reps=1):
    for r in range(reps):
        for i,c in enumerate(CH):
            n=c.split(); b=st+r*48+i*3; s.mel(ins,'%s %s %s'%(n[0],'+'.join(n[1:3]),'+'.join(n[2:4])),b,v,pan)
def pads(s,ins,st,v,pan=-.2,send=.6,sel=(0,2,3)):
    for i,c in enumerate(CH): n=c.split(); s.mel(ins,'+'.join(n[k] for k in sel)+':3',st+i*3,v,pan,send)
def title():
    s=Song(66,96,1); s.noise(80,500,.05,.7,3)
    pads(s,'pad',0,.34); pads(s,'cho',48,.3); waltz(s,'harp',24-24,.34); waltz(s,'harp',48,.4)
    s.mel('box',A+B,48,.42,.15,.7,tr=12); s.mel('vio',A+B,0,.2,-.1,.6); s.mel('vio',B,72,.16,-.2,.6,tr=-12)
    for b in range(0,96,12): s.add(note('bell',m('d3'),1),b,.5,0,.8)
    s.out('titel',3.6)
def town(day):
    s=Song([104,92,116][day],96,day+2)
    if day==0:
        waltz(s,'lute',0,.5,.25,2); s.mel('flu',A+B,0,.34,-.2,.5,tr=12); s.mel('box',A+B,48,.4,.2,.5,tr=12); s.mel('vio',B,72,.22,-.3,.5); pads(s,'str',48,.17)
        for i,c in enumerate(CH*2): s.mel('bas',c.split()[0]+':2.6',i*3,.42)
        s.dr('tick','x..',1,v=.16,pan=.5,rep=32); s.dr('tock','..x',1,v=.12,pan=-.5,rep=32)
    if day==1:
        s.noise(900,7000,.05,.3,4); waltz(s,'harp',0,.42,.25,2); s.mel('vio',A+B,0,.26,-.2,.6); s.mel('cel',A+B,48,.4,.2,.7,tr=12); pads(s,'org',0,.13); pads(s,'cho',48,.2)
        for i,c in enumerate(CH*2): s.mel('bas',c.split()[0]+':2.8',i*3,.44)
        s.dr('tick','x.-',1,v=.24,pan=.5,rep=32); s.dr('tock','.x.',1,v=.18,pan=-.5,rep=32)
    if day==2:
        s.noise(60,300,.09,.6,6); waltz(s,'lute',0,.4,.25,2); s.mel('vio',A+B,0,.3,-.15,.5,tr=12); s.mel('trem',A+B,48,.26,.2,.5,tr=12)
        s.mel('trem',A+B,48,.13,.4,.5,tr=13)
        for i,c in enumerate(CH*2): n=c.split(); s.mel('trem',n[1]+'+'+n[2]+':3',i*3,.17,-.4); s.mel('bas',n[0]+':1 '+n[0]+':1 '+n[0]+':1',i*3,.42)
        s.dr('tick','xxxxxx',.5,v=.26,pan=.4,rep=32); s.dr('heart','x-....',.5,v=.75,rep=32)
        for b in range(0,96,24): s.add(note('bell',m('c#3'),1),b,.5,.2,.8)
    s.out('stadt%d'%(day+1),2.4)
def last():
    s=Song(58,64,6); ch=['d2 a2 f3 d4','c2 g2 e3 c4','b-1 f2 d3 b-3','a1 e2 c#3 a3','g1 d2 b-2 g3','d2 a2 f3 a3','e-2 b-2 g3 b-3','a1 e2 c#3 g3']
    for r in range(2):
        for i,c in enumerate(ch):
            n=c.split(); b=r*32+i*4; s.mel('str','+'.join(n)+':4',b,.2,-.15,.7); s.mel('cho',n[2]+'+'+n[3]+':4',b,.24 if r else .12,.2,.8); s.mel('bas',n[0]+':4',b,.4)
    s.mel('vio','a4:3 g4 | g4:2 e4:2 | f4:3 d4 | e4:4 | d4:2 g4:2 | f4:2 a4:2 | b-4:3 g4 | a4:2 c#5:2 | d5:3 c5 | e5:2 c5:2 | b-4:2 f5:2 | e5:4 | d5:2 b-4:2 | a4:2 f4:2 | g4:2 e-4:2 | c#4:2 e4:2',0,.27,0,.7)
    s.mel('box','. . a5 d6 | . . g5 c6 | . . f5 b-5 | . . e5 a5 | . . d5 g5 | . . f5 a5 | . . g5 b-5 | . . e5 c#6',32,.24,.4,.8)
    for b in range(0,64,8): s.add(note('bell',m('d3'),1),b,.6,0,.9); s.add(note('bell',m('d2'),1),b,.3,0,.9)
    s.dr('heart','x-..',.5,v=.5,rep=32); s.noise(50,220,.07,.7,5); s.out('letztenacht',4.2)
def moor():
    s=Song(76,64,11); s.noise(200,1600,.045,.8,5)
    for r in range(4): s.mel('pad',['a2+e3+b-3:8 g2+d3+b-3:8','a2+e3+c4:8 f2+c3+b3:8'][r%2],r*16,.32,-.1,.6)
    s.mel('flu','e5:1.5 f5:.5 e5 c5 | b-4:3 . | a4 c5 b-4:.5 a4:.5 g#4 | a4:4 | . . . . | c5:1.5 d5:.5 e-5 d5 | b4:2 f4:2 | e4:4',0,.3,.25,.7); s.mel('flu','a4 b-4:.5 c5:.5 e5:2 | f5:1.5 e5:.5 b-4:2 | c5 a4 g#4 b4 | a4:4 | e4:2 f4 g#4 | a4:3 . | b-4:2 g4 f4 | e4:4',32,.28,.2,.7)
    s.mel('harp','a2:.5 e3:.5 b-3:.5 e4:.5 . . | g2:.5 d3:.5 a3:.5 b-3:.5 . . | a2:.5 e3:.5 c4:.5 f4:.5 . . | e2:.5 b2:.5 g#3:.5 d4:.5 . .',0,.5,-.35,.5,rep=4)
    s.dr('drip','x..o....x.....o.',1,v=.35,pan=.6,send=.9,rep=4); s.dr('taiko','x.......-.......',1,v=.42,rep=4); s.mel('cho','a3:8 b-3:8',48,.16,0,.8); s.out('moor',3.4)
def quarry():
    s=Song(112,64,12); s.noise(300,3000,.03,.9,7)
    bl='c2:1.5 c2:.5 g2 e-2 | c2:1.5 c2:.5 a-1 b1'; s.mel('bas',bl,0,.55,rep=8); 
    x1='c5:.5 e-5:.5 g5:.5 e-5:.5 f#5:.5 e-5:.5 c5 | b4:.5 d5:.5 f5:.5 d5:.5 a-4:.5 b4:.5 g4 |'; x2='c5:.5 g4:.5 a-4:.5 f#4:.5 g4 c5 | e-5:.5 d5:.5 c5:.5 b4:.5 c5:2 |'
    for i in range(4): s.mel('bones',(x1+x1 if i%2==0 else x1+x2),i*16,.5,.3,.4)
    s.mel('brs','g3:3 a-3 | f#3:2 g3:2 | e-3:3 f3 | d3:4 | c4:3 b3 | a-3:2 f#3:2 | g3:4 | g3:4',16,.3,-.3,.5); s.mel('vio','c5:3 b4 | a-4:2 g4:2 | f#4:3 a-4 | g4:4 | e-5:3 d5 | c5:2 a-4:2 | b4:2 d5:2 | c5:4',32,.24,-.1,.5)
    for i,c in enumerate(['c3+e-3+g3','a-2+c3+e-3','f2+a-2+c3','g2+b2+d3']*4): s.mel('str',c+':4',i*4,.16,.1)
    s.dr('taiko','x..-x...',.5,v=.55,rep=16); s.dr('clank','....x...........',.5,v=.4,pan=-.5,rep=8); s.dr('hat','-.x.',.5,v=.5,pan=.4,rep=32); s.out('knochen',2.4)
def coast():
    s=Song(84,72,13); s.noise(250,2500,.075,.9,9)
    ch=['g2 d3 g3 b-3','g2 d3 g3 b-3','e-2 b-2 g3 b-3','f2 c3 f3 a3','c3 g3 c4 e-4','g2 d3 g3 b-3','d2 a2 f#3 c4','g2 d3 g3 b-3']
    for r in range(3):
        for i,c in enumerate(ch):
            n=c.split(); b=r*24+i*3; s.mel('harp','%s:.5 %s:.5 %s:.5 %s:.5 %s:.5 %s:.5'%(n[0],n[1],n[2],n[3],n[2],n[1]),b,.4,-.25); s.mel('org' if r!=1 else 'str','+'.join(n[1:])+':3',b,.12,.2,.6); s.mel('bas',n[0]+':3',b,.4)
    M='d4:1.5 g4:.5 a4 | b-4:2 a4:.5 g4:.5 | g4:1.5 f4:.5 e-4 | f4:3 | e-4:1.5 g4:.5 c5 | b-4:2 g4 | a4:1.5 f#4:.5 d4 | g4:3 |'
    s.mel('vio',M,0,.3,0,.6); s.mel('flu',M,24,.3,.2,.7,tr=12); s.mel('vio',M,48,.26,-.1,.6); s.mel('cho',M,48,.24,.1,.8); s.dr('heart','x.....-.....',.5,v=.5,rep=12); s.add(note('bell',m('g3'),1),0,.3,.5,.9); s.add(note('bell',m('d3'),1),36,.3,-.5,.9); s.out('kueste',3)
def crypt():
    s=Song(70,64,14); s.noise(40,200,.1,.6,4); s.mel('pad','d2+a2+e-3:8 d2+a2+f3:8 c2+g2+e-3:8 c#2+g#2+e3:8',0,.42,rep=2); s.mel('cho','d3+a-3:6 .:2 | d3+a3:6 .:2 | e-3+b-3:6 .:2 | c#3+g3:6 .:2',0,.22,.2,.9,rep=2)
    s.mel('cel','a4 e-5 d5 . | . a-4 a4:2 | f5 e5 . b-4 | a4:4 |'*2,0,.3,.35,.9); s.mel('cel','d5 . e-5 a4 | . . g#4 . | c#5 g5 f#5:2 | . . . .',32,.3,-.35,.9,rep=2)
    s.dr('drip','..x.....o..x....',1,v=.4,pan=-.6,send=1,rep=4); s.dr('taiko','x...............-..............',1,v=.6,send=.8,rep=2); s.dr('clank','...........x....',1,v=.22,pan=.6,send=1,rep=4); s.out('gruft',4.4)
def sunken():
    s=Song(64,64,15); s.noise(90,700,.09,.8,6); s.mel('pad','g2+d3+a3:8 e-2+b-2+g3:8 c2+g2+d3+e-3:8 f#2+c3+a3:8',0,.42,.1,.8,rep=2)
    s.mel('harp','g3:.5 a3:.5 d4:.5 g4:.5 a4:2 | . . . . | e-3:.5 b-3:.5 d4:.5 g4:.5 f4:2 | . . . . | c3:.5 g3:.5 d4:.5 e-4:.5 g4:2 | . . . . | f#3:.5 c4:.5 d4:.5 a4:.5 c5:2 | . . . .',0,.45,-.3,.9,rep=2); s.mel('cho','d4:6 c4:2 | b-3:6 a3:2 | g3:4 e-4:4 | d4:8',32,.32,.1,1); s.mel('cel','. . . . . . d6 a5 | . . . . . g5 b-5 . ',0,.25,.4,1,rep=4); s.dr('drip','x....o...x..o...',1,v=.45,pan=.5,send=1,rep=4); s.out('versunken',4.6)
def boss():
    s=Song(152,96,16); o='d2:.5 d2:.5 d3:.5 d2:.5 e-3:.5 d2:.5 d3:.5 c3:.5 |'; o2='b-1:.5 b-1:.5 b-2:.5 b-1:.5 c3:.5 b-1:.5 b-2:.5 a2:.5 |'; o3='a1:.5 a1:.5 a2:.5 a1:.5 b-2:.5 a1:.5 c#3:.5 a2:.5 |'
    P=o*4+o2*2+o3*2; s.mel('str',P,0,.4,-.25,.2,rep=3,leg=.7); s.mel('bas',P,0,.45,rep=3,leg=.7)
    M='d4:3 e-4 | f4:2 e-4 d4 | a4:3 g#4 | a4:4 | b-4:3 a4 | f4:2 d4:2 | e4:2 g4:2 | c#4:4 |'; s.mel('brs',M,0,.42,.2,.4); s.mel('cho',M,32,.42,0,.6); s.mel('brs',M,64,.36,.2,.4); s.mel('trem',M,64,.32,-.2,.4,tr=12); s.mel('vio','d5:.5 e-5:.5 d5:.5 c#5:.5 d5:2 | f5:.5 e5:.5 d5:.5 a4:.5 g#4:2 |'*4,32,.25,.35,.4)
    s.dr('taiko','x..x..x.x..x.x.x',.5,v=.75,rep=12); s.dr('snr','....x.......x..-',.5,v=.5,rep=12,pan=.1); s.dr('hat','x-x-',.5,v=.7,pan=.4,rep=48); s.dr('crash','x'+'.'*31,1,v=.8,rep=3); s.out('boss',1.8)
def final():
    s=Song(138,120,17); o='d2:.5 a2:.5 d3:.5 f3:.5 e3:.5 d3:.5 a2:.5 g#2:.5 a2:.5 e-3:.5 |'; o2='b-1:.5 f2:.5 b-2:.5 d3:.5 c#3:.5 b-2:.5 f2:.5 e2:.5 f2:.5 c#3:.5 |'; o3='g1:.5 d2:.5 g2:.5 b-2:.5 a2:.5 g2:.5 a1:.5 e2:.5 a2:.5 c#3:.5 |'
    P=o*4+o2*2+o3*2; s.mel('str',P,0,.4,-.25,.25,rep=3,leg=.75); s.mel('bas',P,0,.42,rep=3,leg=.75)
    M='d4:3 e4:2 | f4:3 a4:2 | g4:3 f4:2 | e4:3 f4:2 | d4:3 f4:2 | b-4:3 a4:2 | g4:3 b-4:2 | a4:3 c#5:2 |'; s.mel('cho',M,0,.4,.1,.6); s.mel('org',M,40,.3,.2,.5); s.mel('brs',M,40,.34,-.2,.4); s.mel('cho',M,80,.42,.1,.6,tr=12); s.mel('trem',M,80,.3,.3,.4,tr=12); s.mel('brs',M,80,.34,-.2,.4)
    s.dr('taiko','x..x.xx.x.',.5,v=.75,rep=24); s.dr('snr','......x..-',.5,v=.55,rep=24); s.dr('hat','x-x-x',.5,v=.6,pan=.4,rep=48); s.dr('crash','x'+'.'*19,1,v=.8,rep=6)
    for b in range(0,120,10): s.add(note('bell',m('d3' if b%20==0 else 'a2'),1),b,.4,.2,.6)
    s.out('finale',2.2)
def inside():
    s=Song(80,48,18); waltz(s,'lute',0,.5,.2); s.mel('cel',A+B,0,.32,-.2,.5,tr=12); 
    for i,c in enumerate(CH): s.mel('bas',c.split()[0]+':3',i*3,.3)
    s.noise(700,3500,.012,.9,9); s.dr('tick','x.',1,v=.1,pan=.6,rep=24); s.out('stube',1.4)
def dom():
    s=Song(60,48,19); C2=['d3 a3 d4 f4','c3 g3 c4 e4','b-2 f3 b-3 d4','a2 e3 a3 c#4','g2 d3 b-3 d4','f2 c3 a3 c4','g2 d3 b-3 e4','a2 e3 a3 c#4','b-2 f3 b-3 d4','c3 g3 c4 e4','d3 a3 d4 f4','a2 e3 a3 c#4']
    for i,c in enumerate(C2): s.mel('org','+'.join(c.split())+':4',i*4,.26,0,.8); s.mel('bas',c.split()[0]+':4',i*4,.25)
    s.mel('org','a4:2 f4 e4 | g4:2 e4:2 | f4:2 d4 f4 | e4:4 | d4 g4 b-4 a4 | a4:2 c5:2 | b-4:2 g4:2 | a4:4 | d5:2 b-4 a4 | g4 a4 b-4 c5 | a4:2 f4:2 | e4:2 c#4:2',0,.3,.1,.8); s.mel('cho','d4:8 d4:8 b-3:8 a3:8 d4:8 f4:4 e4:4',0,.18,-.2,1); s.noise(60,240,.03,.6,3); s.out('dom',5)
def ende():
    s=Song(72,96,20); D=['d3 a3 d4 f#4','b2 f#3 b3 d4','g2 d3 b3 d4','a2 e3 a3 c#4']*8; M='f#4:2 g4 | a4:2 d5 | b4:1.5 a4:.5 g4 | a4:3 | f#4:2 e4 | d4:2 f#4 | e4:1.5 d4:.5 b3 | d4:3 |'
    for i,c in enumerate(D): n=c.split(); s.mel('harp','%s:.5 %s:.5 %s:.5 %s:.5 %s:.5 %s:.5'%(n[0],n[1],n[2],n[3],n[2],n[1]),i*3,.42,-.2); s.mel('str','+'.join(n[1:])+':3',i*3,.1+.08*(i>7),.2,.7); s.mel('bas',n[0]+':3',i*3,.35)
    s.mel('box',M,0,.4,.2,.7,tr=12); s.mel('vio',M,24,.28,0,.6); s.mel('cho',M,48,.32,0,.8); s.mel('flu',M,48,.24,.3,.7,tr=12); s.mel('cho',M,72,.32,0,.8); s.mel('box',M,72,.3,.3,.7,tr=24)
    for b in range(0,96,12): s.add(note('bell',m('d3'),1),b,.4,0,.9)
    s.out('ende',3.6)
def geleit():
    s=Song(63,30,21); 
    for i,c in enumerate(['d3 a3 d4 f4','b-2 f3 b-3 d4','f3 c4 f4 a4','c3 g3 c4 e4','g2 d3 b-3 d4','a2 e3 a3 c#4','d3 a3 d4 f#4']): n=c.split(); s.mel('harp',' '.join(q+':.5' for q in (n+n[::-1])[:8]),i*4,.45,-.2,.7); s.mel('cho','+'.join(n[1:])+':4',i*4,.17,.1,.9)
    s.mel('box','a4 f5 e5 d5 | f5:2 d5:2 | c5 a5 g5 f5 | e5:2 g5:2 | d5 b-5 a5 g5 | a5:2 e5:2 | f#5:4',0,.42,.2,.8,tr=0); s.mel('vio','d4:4 d4:4 c4:4 e4:4 d4:4 c#4:4 d4:4',0,.16,-.2,.8); s.out('geleit',4,loop=False)
def jing():
    s=Song(120,8,22); s.mel('box','d5:.5 f5:.5 a5:.5 d6:.5',0,.5,0,.6); s.mel('str','d4+f4+a4:.9',0,.3); s.mel('str','d4+f#4+a4+d5:3',2,.36); s.mel('box','f#6 .',2,.4); s.mel('cho','d4+a4:3',2,.3); s.add(note('bell',m('d4'),1),2,.4); s.out('j_item',2.4,loop=False)
    s=Song(80,14,23); s.mel('cho','d3+a3+d4:4 b-2+f3+d4:4 c3+g3+e4:2 d3+a3+f#4:4',0,.5,0,.8); s.mel('brs','a3:2 d4:2 f4:2 d4:2 g4:2 f#4:4',0,.4,.1,.6)
    for b,k in((0,'d3'),(4,'f3'),(8,'g3'),(10,'d3'),(10,'a3'),(10,'d4')): s.add(note('bell',m(k),1),b,.6,0,.8)
    s.dr('timp','x...x...x.x',1,v=.6); s.out('j_glocke',3.6,loop=False)
    s=Song(60,8,24); s.mel('str','d3+a-3+d4:2 c#3+g3+c#4:2 d2+a2+d3:3',0,.5,0,.7); s.mel('box','a5:.5 f5:.5 d5 | g#4 . | d4',0,.4,.2,.8); s.add(note('bell',m('d2'),1),4,.8,0,.9); s.out('j_tod',3.6,loop=False)
    s=Song(120,3,25); s.mel('cel','a4:.33 d5:.33 e5:.33 a5:1',0,.5,0,.6); s.out('j_raetsel',1.8,loop=False)
def _run(n):
    if n.startswith('town'): town(int(n[4]))
    else: globals()[n]()
if __name__=='__main__':
    from concurrent.futures import ProcessPoolExecutor
    import time; t=time.time()
    names=['title','town0','town1','town2','last','moor','quarry','coast','crypt','sunken','boss','final','inside','dom','ende','geleit','jing']
    with ProcessPoolExecutor(2) as ex: list(ex.map(_run,names))
    print(time.time()-t)
