import json,os,math,random,sys
import numpy as np
from scipy import ndimage
VOID,GRASS,DIRT,COBBLE,PLANK,FLAG,MUD,ASH,SAND,CARPET,CRYPT,WET,DGRASS,WATER=range(14); BRICK,ROCK,BONE,WWET,TREE,HOUSE,TOWN=range(16,23)
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/'); META=json.load(open(OUT+'data/objs.json')); MAPS={}
def tm(d,h): return d*1440+(h-6)*60
class M:
    def __init__(s,id,w,h,fill,title,seed=1,**k):
        s.id,s.w,s.h=id,w,h; s.g=np.full((h,w),fill,int); s.f=np.zeros((h,w),int); s.t=[]; s.r=random.Random(seed); s.nr=np.random.RandomState(seed); s.keep=np.zeros((h,w),bool); s.occ=[]; s.pts=[]
        s.p=dict(title=title,music='',ambient='',place='outdoor',light=[.5,.5,.5],fog=0,fogc=[.2,.25,.3],rooms=[],dungeon='',meta={}); s.p.update(k); MAPS[id]=s
    def rect(s,x,y,w,h,v): s.g[max(0,y):y+h,max(0,x):x+w]=v
    def noise(s,cells=6,seed=0):
        r=np.random.RandomState(seed); a=r.rand(s.h//cells+3,s.w//cells+3); return ndimage.zoom(a,cells,order=3)[:s.h,:s.w]
    def ell(s,cx,cy,rx,ry): yy,xx=np.mgrid[0:s.h,0:s.w]; return ((xx-cx)/rx)**2+((yy-cy)/ry)**2
    def blob(s,cx,cy,rx,ry,v,n=.5,seed=1,only=None):
        m=s.ell(cx,cy,rx,ry)+(s.noise(4,seed)-.5)*n*2<1
        if only is not None: m&=np.isin(s.g,only)
        s.g[m]=v; return m
    def path(s,pts,w,v,only=None,keep=True):
        yy,xx=np.mgrid[0:s.h,0:s.w]; m=np.zeros((s.h,s.w),bool); wob=(s.noise(5,77)-.5)*1.2
        for (x0,y0),(x1,y1) in zip(pts,pts[1:]):
            L=max(1e-6,(x1-x0)**2+(y1-y0)**2); t=np.clip(((xx-x0)*(x1-x0)+(yy-y0)*(y1-y0))/L,0,1); m|=np.hypot(xx-x0-t*(x1-x0),yy-y0-t*(y1-y0))<w/2+wob*.6
        if keep: s.keep|=m
        if only is not None: m&=np.isin(s.g,only)
        s.g[m]=v
    def tide(s,m,l): m=m&(s.f==0)&(s.g<16); s.f[m]=l
    def th(s,kind,obj,x,y,**d):
        s.t.append([kind,obj,round(x,1),round(y,1),d]); m=META.get(obj,{}); 
        if kind in('chest','shrine','npc','pickup') and x>0: s.keep[int(y//16):int(y//16)+3,max(0,int(x//16)-1):int(x//16)+2]=True
        if m.get('solid') and kind not in('warp','npc','enemy') and 'if' not in d: s.occ.append((x-m['solid'][0]/2,y-m['solid'][1],*m['solid']))
        return s
    def o(s,obj,tx,ty,**d): return s.th('deco',obj,tx*16+8,ty*16+14,**d)
    def k(s,kind,obj,tx,ty,**d): return s.th(kind,obj,tx*16+8,ty*16+14,**d)
    def house(s,obj,tx,ty,to=None,**d):
        px,py=tx*16,ty*16; s.th('deco',obj,px,py); 
        if to: s.th('warp','',px,py+12,to=to[0],tx=to[1],ty=to[2],dx=0,dy=-1,w=d.pop('w',18),h=8,**d)
        s.keep[int(ty):int(ty)+2,int(tx)-1:int(tx)+1]=True
    def edge(s,x,y,w,h,to,tx,ty,dx,dy,**d): s.th('warp','',x*16+w*8,y*16+h*16,w=w*16,h=h*16,to=to,tx=tx,ty=ty,dx=dx,dy=dy,snd='',**d)
    def free(s,px,py,w,h,g=2):
        for (x,y,a,b) in s.occ:
            if px-w/2-g<x+a and px+w/2+g>x and py-h-g<y+b and py+g>y: return False
        return True
    def scatter(s,objs,n,on,area=None,g=5,kind='deco',near=None,**d):
        x0,y0,x1,y1=area or (0,0,s.w,s.h); c=0
        for _ in range(n*14):
            if c>=n: break
            ob=s.r.choice(objs); px=s.r.uniform(x0*16+8,x1*16-8); py=s.r.uniform(y0*16+12,y1*16-2); tx,ty=int(px//16),int((py-3)//16); m=META[ob]; sw,sh=m.get('solid',(8,6))
            ok=True
            for ax in(px-sw/2,px,px+sw/2):
                for ay in(py-sh,py):
                    X,Y=int(ax//16),int(ay//16)
                    if not(0<=X<s.w and 0<=Y<s.h) or s.g[Y,X] not in on or (s.keep[Y,X] and m.get('solid')) : ok=False
            if near is not None and ok:
                a=s.g[max(0,ty-near):ty+near+1,max(0,tx-near):tx+near+1]; ok=(a>=16).any()
            if not ok or not s.free(px,py,sw,sh,g): continue
            s.th(kind,ob,px,py,**d); 
            if not m.get('solid'): s.occ.append((px-3,py-3,6,3))
            c+=1
    def need(s,*pts): s.pts+=pts
    def comp(s,swim=False,glide=False):
        p=s.pts; s.pts=[p[0]]; d=s.check(swim,glide); s.pts=p; return d
    def place(s,kind,obj,area,far=5,**d):
        # freie, erreichbare Stelle im Gebiet suchen
        lab,z=s.comp(); s.occ_ref=getattr(s,'occ_ref',[])
        for _ in range(4000):
            tx=s.r.randrange(area[0],area[2]); ty=s.r.randrange(area[1],area[3]); px,py=tx*16+8,ty*16+14
            if s.keep[ty,tx] or s.g[ty,tx]>=16 or s.g[ty,tx] in(VOID,WATER) or not s.free(px,py,18,10,3): continue
            q=lab[int(py+12)//2,int(px)//2]
            if q and q in z: s.th(kind,obj,px,py,**d); s.need((px,py+14)); return
        print('!! kein Platz',s.id,obj)
    def check(s,swim=False,glide=False):
        R=2; W,H=s.w*16//R,s.h*16//R; sol=np.zeros((H,W),bool); 
        bad=(s.g>=16)|((s.g==WATER)&(not swim))|((s.g==VOID)&(not glide)); sol|=np.kron(bad,np.ones((16//R,16//R),bool)).astype(bool)
        for x,y,a,b in s.occ:
            if a==6 and b==3: continue
            sol[max(0,int(y//R)):int((y+b)//R)+1,max(0,int(x//R)):int((x+a)//R)+1]=True
        d=ndimage.binary_dilation(sol,np.ones((4,6),bool),origin=(0,0)); lab,_=ndimage.label(~d); 
        q=[]
        for x,y in s.pts:
            a=lab[max(0,int(y//R)-6):int(y//R)+4,max(0,int(x//R)-5):int(x//R)+6]; u=np.unique(a[a>0]); q.append(set(u.tolist()))
        for i,z in enumerate(q):
            if not (z&q[0]): print('!! %s: Punkt %s nicht erreichbar von %s'%(s.id,s.pts[i],s.pts[0]))
        return lab,q[0]
def border(m,v,t,noise=1.6,seed=5,gaps=()):
    yy,xx=np.mgrid[0:m.h,0:m.w]; d=np.minimum(np.minimum(xx,m.w-1-xx),np.minimum(yy,m.h-1-yy)); k=d<t+(m.noise(5,seed)-.5)*noise*2
    for x,y,w,h in gaps: k[y:y+h,x:x+w]=False
    m.g[k]=v
def fixwalls(m,ids):
    # Mauern mindestens drei hoch, damit Fassade + Krone passen
    for _ in range(3):
        w=np.isin(m.g,ids)
        for y in range(m.h):
            for x in range(m.w):
                if w[y,x]:
                    a=y
                    while a>0 and w[a-1,x]: a-=1
                    b=y
                    while b<m.h-1 and w[b+1,x]: b+=1
                    if a>0 and b<m.h-1 and b-a+1<3: m.g[y,x]=m.g[max(0,a-1),x]
# =================================================================== STADT
def stadt():
    m=M('stadt',64,52,GRASS,'Grauwacht',3,music='stadt',ambient='auto',fog=.12,fogc=[.2,.23,.3]); m.p['meta']=dict(entry=[330,276])
    m.blob(10,9,11,8,DGRASS,.6,4); m.blob(55,10,9,7,DGRASS,.6,5)
    m.rect(0,0,64,3,TOWN); m.rect(0,0,2,52,TOWN); m.rect(62,0,2,52,TOWN)
    m.rect(20,14,25,12,COBBLE); m.keep[15:25,24:41]=True
    m.path([(0,26),(63,26)],5,COBBLE); m.path([(32,26),(32,47)],5.4,COBBLE); m.path([(7,23),(7,26)],2.4,DIRT,[GRASS,DGRASS]); m.path([(54,13),(52,18),(48,25)],2.6,DIRT,[GRASS,DGRASS]); m.path([(24,14),(24,6),(38,6),(40,13)],2.6,DIRT,[GRASS,DGRASS]); m.path([(10,13),(14,17),(20,20)],2.4,DIRT,[GRASS,DGRASS])
    m.path([(4,38),(60,38)],2.6,COBBLE,[GRASS,DGRASS]); m.path([(8,34),(8,44)],2.2,DIRT,[GRASS,DGRASS]); m.path([(22,34),(22,45)],2.2,DIRT,[GRASS,DGRASS]); m.path([(43,34),(43,45)],2.2,DIRT,[GRASS,DGRASS])
    m.rect(2,45,51,2,COBBLE); m.rect(2,47,60,5,WATER); m.rect(59,40,3,12,WATER)
    m.rect(53,28,6,24,DIRT); m.keep[26:52,54:58]=True; m.rect(12,47,2,4,PLANK); m.rect(30,47,5,3,PLANK); m.rect(40,47,2,4,PLANK)
    m.rect(0,24,2,4,COBBLE); m.rect(62,24,2,4,COBBLE)
    yy,xx=np.mgrid[0:52,0:64]; n=(m.noise(5,9)-.5)*3; deich=(xx>=53)&(xx<=58)
    m.tide((yy+n>=41.5)&~deich,1); m.tide((yy+n>=35.5)&~deich,2); m.tide((yy+n>=30.5)&~deich,3)
    m.house('cathedral',32,14,('dom',10*16,24*16),w=28); m.house('turm',21,14,('turm',8*16,10.2*16)); m.house('house3',44,14,('schuld',7*16,9.2*16))
    m.house('house0',7,23,('kerzen',7*16,9.2*16),open=None); m.house('house4',14,23,('henker',7*16,9.2*16)); m.house('shop',49,23,('laden',7*16,9.2*16),open=[6,22],deny='Geschlossen. Drinnen zählt jemand sehr leise Münzen.'); m.house('house1',56,23)
    m.house('house2',54,13,('pest',7*16,9.2*16)); m.house('house2',10,13); 
    for ob,x,y in(('house1',9,34),('house3',16,34.4),('house0',24.6,34),('house2',40,34),('house3',47.5,34.4),('house2',5.5,43.5),('house4',13,43.4),('house0',19,43.4),('house4',26,43),('house1',39.6,43.4),('house3',47,43.6)): m.house(ob,x,y)
    m.edge(0,24,1,4,'moor',61.5*16,24.8*16,-1,0); m.edge(63,24,1,4,'bruch',2.4*16,24.8*16,1,0); m.edge(53,51,6,1,'kueste',55.5*16,2.6*16,0,1)
    m.o('well',32,20); m.k('shrine','shrine',37,19); m.th('deco','stall',26*16,22.4*16); m.th('deco','stall2',38.5*16,23*16)
    for x,y in((22.5,17),(42.5,17),(22.5,23),(41.6,23.4),(29,29),(35.2,29),(29,36),(35.2,36),(29,44),(35.2,44),(12,28.3),(50,28.6),(4,28.3),(60,28.6),(52.4,34),(59.1,46),(52.4,46)): m.o('lamp',x-.5,y)
    m.o('banner',28.2,13.4,z=1); m.o('banner',34.8,13.4,z=1); m.o('gibbet',17,19); m.o('cart',45,22,flip=True); m.o('cart',19,30); m.o('sign',4,23.4,text='Westtor. Dahinter das *Galgenmoor*. Hunde anleinen, Kinder zählen.',); m.o('sign',59.4,23.6,text='Osttor. *Gottesacker und Steinbruch*. Nach Einbruch der Dunkelheit auf eigene Rechnung.'); m.o('sign',52,30,text='Deichweg zur *Küste*. Der Deich hält. Der Rest nicht.')
    m.o('boat',10,49); m.o('boat',37,49.4); m.o('boat',43.6,48.6,flip=True); m.o('net',15,45.4); m.o('anchor',28.4,45.2); m.o('fishcrate',11,45); m.o('fishcrate',10,45.3); m.o('post',14.4,48); m.o('post',11.4,48); m.o('post',35.6,47); 
    for x in range(3,16,1):
        if x not in(9,10): m.o('iron',x,4.6)
    for i,(x,y) in enumerate(((4,7),(6,7.3),(8,6.8),(12,7),(14,7.2),(5,10),(14,10.4),(16,7),(3.4,12.2))): m.o('grave%d'%(i%4),x,y)
    m.k('chest','chest',32,7,item='shard',hidden=True); 
    m.scatter(['tree0','tree1','tree2','tree3'],14,[GRASS,DGRASS],g=10); m.scatter(['barrel','crate','barrel','crate'],26,[GRASS,DGRASS,COBBLE],(2,29,53,46),g=0); m.scatter(['pot'],12,[GRASS,DGRASS],kind='pot'); m.scatter(['bush','bush2'],26,[GRASS,DGRASS],kind='bush'); m.scatter(['tuft','tuft2'],110,[GRASS,DGRASS],g=1); m.scatter(['candles'],4,[COBBLE,GRASS],(20,14,45,25)); m.scatter(['bones','blood'],8,[GRASS,DGRASS,DIRT])
    # Menschen
    for d in range(3):
        m.th('npc','marthe',0,0,route=[[tm(d,7),380,372],[tm(d,20),380,372]]); 
        m.th('npc','frau',0,0,route=[[tm(d,6),200,384],[tm(d,8),200,412],[tm(d,9.2),480,350],[tm(d,13),480,350],[tm(d,14.5),200,412],[tm(d,20),200,384]])
        if d<2: m.th('npc','ruprecht',0,0,lamp=True,route=[[tm(d,18),400,300],[tm(d,20),620,300],[tm(d,20.5),620,390],[tm(d,22),400,390],[tm(d,22.3),400,300],[tm(d,24.5),620,300],[tm(d,25.2),620,390],[tm(d,27),400,390],[tm(d,30),400,300]])
    m.th('npc','ruprecht',0,0,lamp=True,route=[[tm(2,18),600,270],[tm(2,30),600,270]])
    m.th('npc','mann',0,0,route=[[tm(0,6),700,440],[tm(0,9),700,440],[tm(0,10),560,420],[tm(0,17),560,420],[tm(0,19),700,440],[tm(1,19),700,430],[tm(2,8),700,430],[tm(2,9),590,300],[tm(2,30),590,300]])
    m.th('npc','kind',0,0,route=[[tm(0,8),450,340]]+[[tm(0,8+i*.7+.7),450+(i%2)*90,340+(i%3)*12] for i in range(14)]); m.th('npc','kind',0,0,route=[[tm(1,8),440,300],[tm(1,19),440,300]]); m.th('npc','kind',0,0,route=[[tm(2,8),470,262],[tm(2,24),470,262]])
    m.th('npc','bettler',592,250); m.th('npc','konrad',60.4*16,24*16-4)
    m.th('npc','till',0,0,cond='!till_ok',route=[[0,130,400],[tm(0,8),130,400],[tm(0,9),420,330],[tm(0,17),420,330],[tm(0,18),130,400],[tm(0,20.3),130,400],[tm(0,21.4),505,430],[tm(0,21.8),505,722],[tm(0,24),505,722]]); m.th('npc','till',142,404,cond='till_ok')
    m.th('npc','enno',0,0,route=[[0,212,748],[tm(0,18),212,748],[tm(0,20),206,796],[tm(0,20.5),206,798]])
    m.th('timer','',540,722,t0=tm(0,21.7),t1=tm(0,24),enemy='sackmann',die='till',run='sack_ruf',cond='!till_ok')
    for x,y in((470,560),(300,590),(660,600)): m.th('enemy','ertrunken',x,y,**{'if':'day3'})
    for x,y in((150,620),(420,640),(700,660)): m.th('enemy','ertrunken',x,y,night=True,**{'if':'day2'})
    for x,y in((90,150),(200,130),(860,500),(840,150)): m.th('enemy','ratte',x,y)
    m.pts=[(330,276)]; m.place('chest','chest',(48,4,61,11),item='coin20'); m.place('chest','chest',(2,30,8,42),item='coin20')
    m.need((330,276),(20,415),(1004,415),(888,800),(512,236),(336,236),(704,236),(112,380),(224,380),(784,380),(864,220),(512,140),(520,740),(200,740),(592,250))
    m.check()
# =================================================================== INNENRÄUME
def raum(id,title,wall,floor,back,w=14,h=11,music='stube',light=(.36,.33,.34),**k):
    m=M(id,w,h,floor,title,7,music=music,place='indoor',light=list(light),rooms=[[0,0,w,h]],**k); m.rect(0,0,w,3,wall); m.rect(0,0,1,h,wall); m.rect(w-1,0,1,h,wall); m.rect(0,h-1,w,1,wall); c=w//2; m.rect(c-1,h-1,2,1,floor)
    m.th('warp','',c*16,h*16+2,w=32,h=9,to=back[0],tx=back[1],ty=back[2],dx=0,dy=1); m.p['meta']=dict(entry=[c*16,h*16-30]); return m
def innen():
    m=raum('turm','Die Glockenstube',BRICK,PLANK,('stadt',336,247),16,12); m.o('bell',8,3.6,ghost=True); m.o('shelf',2.2,2.9); m.o('shelf2',12.8,2.9); m.k('bett','bed',2,6.4); m.o('table',12,6.2); m.o('candles',10.4,3); m.o('candles',5.2,3); m.o('web',14.4,3.6,z=2,flip=True); m.o('barrel',13.7,9.6); m.o('pot',1.2,9.8); m.rect(6,5,5,4,CARPET)
    m.th('npc','ursel',10.6*16,5.6*16); m.k('chest','chest',4.6,4.2,item='sword'); m.th('look','',1,1); [t[4].update(need='item:sword',deny='Nimm erst deine *Klinge*. Sie liegt in der Truhe links neben der Glocke.',by=-12) for t in m.t if t[0]=='warp']; m.need((128,150),(170,100),(80,86)); m.check()
    m=raum('kerzen','Agnes, Kerzenzieherin',HOUSE,PLANK,('stadt',112,391)); m.o('stove',2.2,3.8); m.o('shelf',10.8,2.9); m.o('cauldron',4.6,4.2); m.o('table',9.6,6.4); m.o('bed',1.6,8.2); 
    for x,y in((6,3),(7.2,3),(8.4,3),(11.8,8.8),(10.8,9),(3.4,9)): m.o('candles',x,y)
    m.th('npc','agnes',6*16,5.4*16); m.need((112,130),(96,95)); m.check()
    m=raum('henker','Meister Veit',HOUSE,FLAG,('stadt',224,391)); m.o('shelf2',2,2.9); m.o('coffin',11.4,5.2); m.o('coffin_open',10,5.2); m.o('table',3,6.4); m.o('blood',7,7); m.o('banner',7,2.4,z=1); m.o('candles',5.2,3); m.o('skulls',11,9.3); m.th('npc','veit',6.6*16,5.2*16); m.need((112,130),(106,92)); m.check()
    m=raum('laden','Josts Kramladen',HOUSE,PLANK,('stadt',784,391)); m.o('shelf',2,2.9); m.o('shelf2',4.2,2.9); m.o('shelf',9.6,2.9); m.o('shelf2',11.6,2.9); m.o('table',7,5.8); m.o('barrel',1.2,6); m.o('barrel',1.4,7); m.o('crate',11.8,7); m.o('crate',11.7,8.2); m.o('pot',1.4,8.6); m.th('npc','jost',7.4*16,4.4*16); m.need((112,130),(118,104)); m.check()
    m=raum('pest','Das Pesthaus',HOUSE,FLAG,('stadt',864,231),light=(.28,.36,.32)); m.o('bed',1.6,5.4); m.o('bed',3.4,5.4); m.o('bed',1.6,8.4); m.o('cauldron',11,4.4); m.o('shelf2',9,2.9); m.o('shroom',12,8.6); m.o('blood',3.6,7.6); m.o('table',10,7); m.th('npc','doktor',7*16,5.2*16); m.need((112,130),(112,92)); m.check()
    m=raum('schuld','Die Schuldkapelle',BRICK,FLAG,('stadt',704,247),music='dom'); m.o('altar',6.6,4.6); m.o('candles',2,3.2); m.o('candles',11,3.2); m.o('shelf',2,2.9,ghost=True); m.o('pillar_stone',2.4,6.6); m.o('pillar_stone',11,6.6); m.o('chest',4,4); m.th('npc','adele',9.4*16,5.6*16); m.need((112,130),(150,100)); m.check()
    # Dom
    m=raum('dom','Der Dom zu Grauwacht',BRICK,FLAG,('stadt',512,247),20,26,music='dom',light=(.26,.24,.34)); m.rect(8,4,4,21,CARPET); m.rect(6,3,8,4,CARPET); m.o('altar',9.5,4.8)
    for y in(8,12,16,20): 
        for x in(3.5,15.5): m.o('pillar_stone',x,y)
        m.o('candles',2,y+1); m.o('candles',17,y+1)
    for y in(10,14,18): m.o('brazier',6,y); m.o('brazier',13,y)
    for x in(2,5,14,17): m.o('banner',x,2.3,z=1)
    m.o('coffin',2,5.2); m.o('coffin',17,5.2); m.o('skulls',3.4,23.6); m.o('bones',16,23)
    m.th('npc','kuester',12.8*16,6.4*16)
    for i,(k,x,y) in enumerate((('mann',5.4,12.6),('frau',14.4,12.6),('kind',5.2,16.6),('adele',14.6,16.4),('agnes',5,20.4),('jost',14.6,20.4))): m.th('npc',k,x*16,y*16,cond='day3&night')
    m.need((160,380),(160,100),(200,110)); m.check()
# =================================================================== MOOR
def moor():
    m=M('moor',66,48,DGRASS,'Das Galgenmoor',11,music='moor',ambient='l_wind',light=[.5,.55,.53],fog=.36,fogc=[.2,.27,.25]); m.p['meta']=dict(entry=[61*16,24.8*16])
    n=m.noise(6,3); m.g[n>.62]=MUD; m.g[(m.noise(5,8)>.7)]=GRASS
    m.blob(30,9,9,6,WATER,.35,4); m.blob(30,9,2.6,2,GRASS,.2,5); m.blob(50,38,8,6,WATER,.4,6); m.blob(50,38,2.4,1.8,GRASS,.2,7); m.blob(27,36,6,4,WATER,.5,8); m.blob(20,14,4,3,WATER,.6,9); m.blob(41,30,4,2.6,WATER,.6,10)
    border(m,TREE,3.4,1.6,5,[(58,22,8,6)])
    for x,y,a,b,s in((52,16,5,3,1),(36,26,4,2.4,2),(20,28,5,2.6,3),(38,40,4,3,4),(57,31,3,4,5),(16,38,3,4,6),(45,8,3,2.6,8),(24,21,3,2,9)): m.blob(x,y,a,b,TREE,.4,s+20)
    m.rect(9,0,5,48,VOID); m.blob(11,12,4,5,VOID,.4,31); m.blob(11,36,4,6,VOID,.4,32)
    m.path([(65,25),(55,24),(47,22),(42,16)],3,DIRT); m.path([(47,22),(34,21.5),(24,24.4),(15,23)],3,DIRT); m.path([(34,21.5),(30,17)],2.4,DIRT); m.path([(47,22),(48,30),(46,33)],2.4,DIRT); m.path([(24,24.4),(28,31),(34,36),(33,41)],2.4,DIRT); m.path([(7,23),(4.6,24)],3,DIRT); m.rect(14,21,2,5,DGRASS); m.rect(6,20,3,7,DGRASS); m.blob(42,14,5,4,DGRASS,.3,41,[TREE,MUD,GRASS]); m.rect(63,23,3,4,DIRT)
    fixwalls(m,[TREE]); m.keep[12:17,39:47]=True
    m.edge(65,23,1,4,'stadt',2.6*16,26*16,1,0)
    m.th('deco','nest',5*16,22.4*16); m.th('warp','',5*16,22.4*16+13,w=26,h=9,to='hort',tx=(2+25+11)*16,ty=(5+51+10)*16,dx=0,dy=-1,snd='kraehe'); m.keep[22:26,3:9]=True
    m.th('trig','',16*16,23*16,w=48,h=80,run='abgrund'); m.th('trig','',58*16,24*16,w=30,h=80,run='moor_in',cond='!p:moor1')
    m.o('gallows',40,14); m.o('gallows2',46,13); m.th('npc','ilse',42.6*16,14.6*16,ghost=True,cond='!ruhe_ilse',**{'if':'!mask:rabe'})
    m.k('shrine','shrine',53,22); m.o('sign',50.6,23.4,text='Westlich: der *Abgrund*. Dahinter das Nest. Umkehren ist keine Schande, es ist ein Lied.'); m.o('hut',34,42.4,text=['Zwei Teller auf dem Tisch. Der Eintopf ist *noch warm*. Er ist seit Jahren noch warm.'])
    m.k('pickup','i_root',30,8.6,item='root',id='moorwurzel',**{'if':'!p:doktor_ok'}); m.k('chest','chest',50,37.6,item='shard'); 
    m.o('gibbet',25,19.4); m.o('gibbet',56,27.4); m.o('cart',44,24.4)
    m.scatter(['tree0','tree1','tree2','tree3'],34,[DGRASS,GRASS,MUD],g=14); m.scatter(['reed'],70,[MUD,DGRASS],g=1); m.scatter(['shroom'],16,[MUD,DGRASS],g=6); m.scatter(['tuft2','tuft','tuft2'],150,[DGRASS,GRASS,MUD],g=0); m.scatter(['bush'],26,[DGRASS,GRASS],kind='bush'); m.scatter(['rock_s','rock_m','bones','bones'],22,[DGRASS,MUD,GRASS]); m.scatter(['grave2','grave3'],10,[DGRASS,MUD],(36,8,50,20)); m.scatter(['pot'],6,[DGRASS,GRASS],kind='pot')
    for x,y in((45,27),(37,24),(29,27),(21,24),(39,34),(30,32),(25,15)): m.k('enemy','hand',x,y)
    for x,y in((48,14),(38,11),(18,20),(33,18),(28,41)): m.k('enemy','kraehe',x,y)
    for x,y in((35,29),(23,31),(45,35),(17,26)): m.k('enemy','speier',x,y)
    for x,y in((52,26),(40,20),(26,26)): m.k('enemy','ghul',x,y,night=True)
    for x,y in((31,24),(46,18),(20,17)): m.k('enemy','motte',x,y)
    m.need((61*16,24.8*16),(42.6*16,15.6*16),(15.4*16,23*16),(53.5*16,23.8*16),(34*16,44.4*16)); m.place('chest','chest',(16,4,28,20),item='coin20'); m.place('chest','chest',(16,34,40,45),item='coin20'); m.check()
# =================================================================== GOTTESACKER / BRUCH
def bruch():
    m=M('bruch',64,48,GRASS,'Gottesacker und Steinbruch',13,music='knochen',ambient='l_wind',light=[.54,.52,.51],fog=.16,fogc=[.28,.26,.27]); m.p['meta']=dict(entry=[4*16,24.8*16])
    m.g[m.noise(6,3)>.6]=DGRASS; m.g[:,34:]=ASH; m.blob(33,20,5,14,ASH,.5,2); m.g[(m.noise(6,5)>.66)&(m.g==ASH)]=DIRT
    border(m,ROCK,3,1.2,6,[(0,22,8,6)])
    for x,y,a,b,s in((41,24,3.4,8,1),(41,8,4,6,2),(57,28,7,3,3),(47,40,4,4,4),(30,8,5,3.4,5),(60,14,3,6,6)): m.blob(x,y,a,b,ROCK,.35,s+40)
    m.blob(33,37,8,6,VOID,.3,50); m.blob(33,37,2.6,2,ASH,.2,51); m.rect(44,17,14,4,ROCK); m.rect(49,16,3,6,ASH)
    m.path([(0,25),(12,24.6),(22,22),(33,20),(37,14.5),(46,14.6),(46,22)],3,DIRT); 
    m.g[13:17,36:47]=np.where(m.g[13:17,36:47]==ROCK,ASH,m.g[13:17,36:47]); m.path([(45,15),(46,16.5)],3,DIRT)
    # Talkessel vor dem Beinhaus: Zugang oben, durch Felsbrocken versperrt
    m.rect(44,4,16,12,ASH); m.rect(44,4,2,8,ROCK); m.rect(43,3,18,3,ROCK); m.rect(47,8,2,9,ROCK); m.rect(47,11,2,2,ASH); m.rect(44,17,18,4,ROCK); m.rect(44,16,3,5,ASH); m.path([(45,18),(46,26),(52,34),(54,38)],3,DIRT)
    m.path([(12,24.6),(16,33),(18,37)],2.6,DIRT); m.path([(18,37),(26,42),(40,43)],2.2,DIRT,[GRASS,DGRASS,ASH]); m.path([(22,22),(20,12),(12,10)],2.4,DIRT); m.rect(0,23,3,4,DIRT)
    fixwalls(m,[ROCK]); m.keep[33:40,15:22]=True
    m.edge(0,23,1,4,'stadt',61.2*16,26*16,-1,0)
    m.th('deco','mausoleum',54*16,12.4*16); m.th('warp','',54*16,12.4*16+12,w=22,h=8,to='beinhaus',tx=(2+25+11)*16,ty=(5+51+10)*16,dx=0,dy=-1); m.keep[12:15,50:58]=True
    m.th('boulder','boulder',48*16,12.9*16,bh=31); 
    m.th('trig','',6*16,24.6*16,w=30,h=80,run='bruch_in',cond='!p:bruch1')
    m.th('npc','bartel',18.5*16,36.4*16,ghost=True,cond='!ruhe_bartel&night',**{'if':'!mask:stein'}); m.o('dirtpile',19.6,36.4); m.o('coffin_open',17,37.4,text='Die vierte Grube ist *sehr klein*. Darin liegt nur ein Glockenseil.'); m.o('sign',20.6,34.6,text='Hier ruht *Bartel*, Totengräber. Er hat angeklopft. Von innen. *Nachts*.')
    m.k('shrine','shrine',9,21.6); m.k('chest','chest',33,36.6,item='shard'); m.k('chest','chest',12,8.6,item='coin20'); m.k('chest','chest',53,38,item='coin50'); m.th('boulder','boulder',46*16+4,24*16,bomb=True,tint='a08070'); 
    for j,y in enumerate((14,17,28.6,31.6,40)):
        for i in range(8):
            x=6+i*2.4+(j%2)*.7
            if m.g[int(y),int(x)] in(GRASS,DGRASS) and not m.keep[int(y),int(x)] and m.r.random()<.86: m.o('grave%d'%m.r.randrange(4),x,y)
    for x in range(5,24):
        for y in(19,):
            if not m.keep[y,x] and m.g[y,x]<16 and not (8<=x<=10): m.o('iron',x,y+.2)
    m.o('brazier',51,14); m.o('brazier',56,14); m.o('skulls',58.4,13.6); m.o('pillar_broken',50,9.2); m.o('gallows2',27,17); m.o('cart',38,18); m.o('cart',50,30)
    m.scatter(['tree0','tree1','tree2','tree3'],18,[GRASS,DGRASS],g=14); m.scatter(['rock_s','rock_m','rock_m','bones','skulls'],40,[ASH,DIRT],g=6); m.scatter(['tuft','tuft2'],90,[GRASS,DGRASS],g=0); m.scatter(['bush2'],14,[GRASS,DGRASS],kind='bush'); m.scatter(['pot'],12,[GRASS,ASH],kind='pot'); m.scatter(['candles'],8,[GRASS,DGRASS],(4,12,26,42)); m.scatter(['coffin','coffin_open'],5,[GRASS,DGRASS,ASH],g=6)
    for x,y in((30,24),(37,30),(52,32),(26,30),(44,36)): m.k('enemy','skelett',x,y)
    for x,y in((10,28),(20,30),(14,16),(24,38),(8,40),(17,12)): m.k('enemy','ghul',x,y,night=True)
    for x,y in((24,14),(12,33),(56,37)): m.k('enemy','ratte',x,y)
    for x,y in((28,12),(40,40)): m.k('enemy','kraehe',x,y)
    m.need((4*16,24.8*16),(18.5*16,38.6*16),(9.5*16,23.6*16),(12.5*16,10.6*16),(45.5*16,13.4*16),(46*16,21*16)); m.check()
    q=list(m.pts); m.pts=[(51*16,13.6*16),(54*16,13.6*16),(56*16,14.8*16)]; m.check(); m.pts=[(46.5*16,27*16),(53.5*16,39.8*16)]; m.check()
# =================================================================== KÜSTE
def kueste():
    m=M('kueste',64,44,SAND,'Die ertrunkene Küste',17,music='kueste',ambient='l_meer',light=[.46,.49,.53],fog=.3,fogc=[.24,.3,.35]); m.p['meta']=dict(entry=[55.5*16,3.4*16])
    yy,xx=np.mgrid[0:44,0:64]; n=(m.noise(7,3)-.5)*5; m.g[(yy+n)<9]=DGRASS; sea=(yy+n)>19; m.g[sea]=WATER
    border(m,ROCK,2.4,1.2,4,[(53,0,6,5),(0,17,64,27)]); m.rect(0,0,2,20,ROCK); m.rect(62,0,2,20,ROCK)
    m.path([(55.5,0),(55,8),(48,13),(36,14),(22,13),(10,13)],3.2,DIRT,[DGRASS,SAND,ROCK]); m.rect(53,0,6,2,DIRT)
    m.rect(43,14,3,20,PLANK); m.keep[13:34,43:46]=True; m.blob(15,34,6.4,4.6,SAND,.2,8); m.rect(12,33,7,3,WET); m.blob(52,36,3,2,SAND,.2,9); m.blob(32,38,2.4,1.6,SAND,.2,10)
    m.tide((yy+n>15.6)&(m.g==SAND)&(yy<25),2); m.tide((yy+n>13.4)&(m.g==SAND)&(yy<25),3)
    fixwalls(m,[ROCK]); m.edge(53,0,6,1,'stadt',56*16,50*16,0,-1)
    m.th('trig','',55.5*16,5*16,w=100,h=24,run='kueste_in',cond='!p:kueste1'); m.k('shrine','shrine',51,9); m.house('turm',9,12); m.o('sign',12,12.6,text='Der Leuchtturm ist aus. Jemand hat *absichtlich* die Lampe gelöscht.')
    m.th('deco','chapel',15.5*16,34*16); m.th('warp','',15.5*16,34*16+12,w=20,h=8,to='kapelle',tx=(2+25+11)*16,ty=(5+51+10)*16,dx=0,dy=-1)
    m.th('npc','enno_g',33*16,14.6*16,sheet='enno',ghost=True,cond='!ruhe_enno_g&day2',**{'if':'!mask:tiefe'}); m.th('deco','boat',31*16,15.6*16,**{'if':'day2'}); m.th('npc','braut',44.5*16+4,32.6*16,ghost=True,cond='!ruhe_braut')
    m.o('wreck',24,18.6); m.o('gibbet',38,11); m.o('net',29,12); m.o('anchor',40,16); m.o('fishcrate',47,15); m.o('fishcrate',47.8,15.6); m.o('boat',48,20)
    for y in(18,22,26,30): m.o('post',42.2,y); m.o('post',46,y)
    for ob,x,y in(('house2',30,31),('house0',37,27),('house4',24,36.4),('house1',8,27)): m.th('deco',ob,x*16,y*16,lit=False,tint='6688a0')
    m.o('lamp_off',34,30); m.o('lamp_off',27.4,33); m.k('chest','chest',52,35.6,item='shard'); m.k('chest','chest',32,37.6,item='coin50'); m.k('chest','chest',4,15,item='coin20')
    m.scatter(['rock_s','rock_m'],26,[SAND,DGRASS]); m.scatter(['bones','net','skulls'],14,[SAND],g=5); m.scatter(['tree0','tree1','tree2'],12,[DGRASS],g=12); m.scatter(['tuft2'],60,[DGRASS],g=0); m.scatter(['barrel','crate','fishcrate'],10,[SAND]); m.scatter(['pot'],8,[SAND,DGRASS],kind='pot'); m.scatter(['bush'],10,[DGRASS],kind='bush'); m.scatter(['pillar_broken'],8,[WATER],(6,26,60,42),g=20)
    for x,y in((26,28),(40,34),(20,30),(48,30),(10,38),(34,24),(55,30)): m.k('enemy','qualle',x,y)
    for x,y in((20,16),(40,17),(28,15)): m.k('enemy','ertrunken',x,y,night=True)
    for x,y in((46,9),(16,9)): m.k('enemy','kraehe',x,y)
    for x,y in((38,14),(12,15)): m.k('enemy','ratte',x,y)
    m.need((55.5*16,3.4*16),(33*16,14.6*16),(44.5*16,32*16),(51.5*16,11*16),(10*16,14*16),(4.5*16,17*16)); m.check(); m.pts=[(44*16,36*16),(15.5*16,35.4*16),(52.5*16,37.4*16)]; m.check(swim=True)
# =================================================================== VERLIESE
class D(M):
    def __init__(s,id,title,wall,floor,**k):
        super().__init__(id,77,73,wall,title,len(id)*3+1,place='dungeon',dungeon=id,**k); s.wall=wall; s.fl=floor; s.rs={}; s.p['meta'].update(entry=[38*16,66*16])
    def xy(s,cx,cy): return 2+cx*25,5+cy*17
    def room(s,cx,cy): x,y=s.xy(cx,cy); s.rect(x,y,22,12,s.fl); s.p['rooms'].append([x-1,y-3,24,16]); s.rs[(cx,cy)]=(x,y); return R(s,x,y)
    def ns(s,cx,cy,**g):   # Durchgang von Raum (cx,cy) nach Norden
        x,y=s.xy(cx,cy); s.rect(x+10,y-5,2,5,s.fl)
        if g: s.th('gate',g.pop('obj'),(x+11)*16,y*16,**g)
    def ew(s,cx,cy,**g):   # nach Osten
        x,y=s.xy(cx,cy); s.rect(x+22,y+5,3,2,s.fl)
        if g: s.th('gate',g.pop('obj'),(x+23)*16+8,(y+7)*16,side=True,**g)
    def ausgang(s,to): x,y=s.xy(1,3); s.rect(x+10,y+12,2,s.h-y-12,s.fl); s.th('warp','',(x+11)*16,(y+14)*16,w=32,h=12,to=to[0],tx=to[1],ty=to[2],dx=0,dy=1); s.p['meta']['exit']=list(to)
class R:
    def __init__(s,m,x,y): s.m,s.x,s.y=m,x,y
    def f(s,x,y,w,h,v): s.m.rect(s.x+x,s.y+y,w,h,v); return s
    def t(s,x,y,w,h,l=1): s.m.f[s.y+y:s.y+y+h,s.x+x:s.x+x+w]=l; return s
    def k(s,kind,obj,x,y,**d): s.m.k(kind,obj,s.x+x,s.y+y,**d); return s
    def o(s,obj,x,y,**d): s.m.o(obj,s.x+x,s.y+y,**d); return s
    def torches(s,*xs): 
        for x in xs: s.m.th('deco','torch',(s.x+x)*16+8,s.y*16-9,z=1)
        return s
    def fill(s,objs,n,**k): s.m.scatter(objs,n,[s.m.fl],(s.x,s.y,s.x+22,s.y+12),**k); return s
    def keepm(s):
        s.m.keep[s.y:s.y+12,s.x+9:s.x+13]=True; s.m.keep[s.y+4:s.y+8,s.x:s.x+22]=True; return s
def hort():
    m=D('hort','Der Rabenhorst',BRICK,FLAG,music='gruft',ambient='l_wind',light=[.27,.27,.38],fog=.1,fogc=[.16,.15,.25]); m.ausgang(('moor',80,24.8*16))
    a=m.room(1,3); m.ns(1,3); a.keepm().torches(5,16).k('enemy','motte',5,4).k('enemy','motte',17,5).o('nest',4,4.4).o('pillar_stone',6,8.6).o('pillar_stone',15,8.6).k('pot','pot',1,10).k('pot','pot',20,10).k('pot','pot',19,10.4).o('sign',8,8.4,text='In Krähenschrift: *Zwei Augen halten das Tor.* Schließ sie von fern.').fill(['bones','web','rock_s'],8)
    a=m.room(1,2); m.ns(1,2,obj='door_bars',cond='on:h1'); m.ew(1,2,obj='side_lock',lock='key'); a.f(4,2,5,8,VOID).f(13,2,5,8,VOID); a.keepm().torches(3,8,13,18).k('enemy','kraehe',3,2).k('enemy','kraehe',18,9).o('pillar_stone',9,1.6).o('pillar_stone',12,1.6).k('pot','pot',1,1).k('pot','pot',20,1).fill(['bones','rock_s'],4)
    a=m.room(0,2); m.ew(0,2); a.f(2,0,7,3,VOID).f(4,1,1,1,FLAG); a.keepm().torches(12,18).k('eye','eye',4,1,grp='h1').k('enemy','ghul',8,6,grp='b').k('enemy','ghul',13,8,grp='b').k('enemy','kraehe',4,8,grp='b').k('enemy','kraehe',16,3,grp='b').k('chest','chest',3,6,item='key',show='clear:b').k('pot','pot',1,10).k('pot','pot',2,10.3).k('pot','pot',20,1).fill(['bones','skulls','rock_s'],7)
    a=m.room(2,2); a.f(6,0,8,12,VOID).f(9,4,2,3,FLAG); a.torches(2,17).k('bchest','bchest',18,5) if False else None
    a.torches(2,17).k('chest','bchest',18,5,item='bow',big=True).k('eye','eye',19,1,grp='h1').k('enemy','speier',17,9).k('enemy','kraehe',3,9).k('pot','pot',1,1).k('pot','pot',20,10).fill(['bones','rock_s'],5)
    a=m.room(1,1); m.ns(1,1,obj='door_boss',lock='boss'); m.ew(1,1); a.keepm().torches(3,8,13,18).k('plate','plate',5,2,grp='p1').k('plate','plate',16,9,grp='p1').k('block','block',5,8).k('block','block',16,3).o('pillar_stone',8,2).o('pillar_stone',13,2).k('enemy','ghul',14,6).k('enemy','motte',4,5).fill(['bones'],4)
    m.ew(0,1,obj='side_bars',cond='on:p1')
    a=m.room(0,1); a.f(3,0,14,12,VOID).f(13,4,3,3,FLAG).f(8,1,3,3,FLAG).f(7,8,4,3,FLAG); a.torches(1,19).k('enemy','speier',9,2).k('enemy','speier',8,9).k('enemy','kraehe',14,2).k('chest','bchest',1,5,item='bkey',big=True).k('pot','pot',1,10).k('pot','pot',19,10).fill(['bones'],2)
    a=m.room(2,1); a.f(4,0,16,12,VOID).f(8,2,2,2,FLAG).f(13,7,3,3,FLAG).f(18,1,3,3,FLAG); a.torches(1).k('enemy','mahr',12,5).k('chest','chest',19,1.4,item='shard').k('pot','pot',1,1).k('pot','pot',14,8)
    a=m.room(1,0); a.torches(3,7,14,18); [a.o('pillar_stone',x,y) for x in(4,17) for y in(3,9)]; m.th('boss','rabe',(a.x+11)*16,(a.y+4)*16); a.fill(['bones','bones','skulls'],8)
    m.need((38*16,66*16),(38*16,(5+34+6)*16)); m.check()
def beinhaus():
    m=D('beinhaus','Das Beinhaus',BONE,CRYPT,music='gruft',ambient='l_tropfen',light=[.32,.27,.3]); m.ausgang(('bruch',54*16,14.6*16))
    a=m.room(1,3); m.ns(1,3); a.keepm().torches(4,17); x,y=m.xy(1,3); m.th('boulder','boulder',(x+11)*16,(y-1.5)*16); a.k('enemy','ghul',4,3).k('enemy','ghul',17,4).o('coffin',2,3).o('coffin',19,3).o('coffin_open',2,8).o('coffin',19,8).k('chest','chest',5,9,item='coin20').k('pot','pot',7,1).k('pot','pot',14,1).fill(['bones','skulls','candles'],9)
    a=m.room(1,2); m.ns(1,2,obj='door_lock',lock='key'); m.ew(1,2,obj='side_bars',cond='on:k1'); a.keepm().torches(3,8,13,18).k('plate','plate',4,2,grp='k1',heavy=True,tint='c09080').k('plate','plate',17,9,grp='k1',heavy=True,tint='c09080').o('pillar_bone',6,4).o('pillar_bone',15,4).o('pillar_bone',6,9.6).o('pillar_bone',15,9.6).k('enemy','skelett',12,3).o('sign',8,2.4,text='*Nur wer sich selbst begräbt, wiegt genug.*').fill(['bones','skulls'],8)
    a=m.room(0,2); m.ew(0,2); a.keepm().torches(10); [a.k('brazier','brazier_off',x,y,grp='f1',time=15) for x,y in((3,2),(18,2),(3,9),(18,9))]; a.k('chest','chest',10,2,item='key',show='on:f1').k('enemy','ratte',6,8).k('enemy','ratte',14,3).k('enemy','ghul',9,9).o('sign',12,2.4,text='Vier Feuer, *ein Atemzug*.').fill(['bones','coffin'],5)
    a=m.room(2,2); m.ns(2,2); a.keepm().torches(3,18); x,y=m.xy(2,2); m.th('boulder','boulder',(x+11)*16,(y-1.5)*16,bomb=True,tint='a08070'); [a.k('enemy','skelett',x,y,grp='s1') for x,y in((6,3),(16,3),(12,9))]; a.k('chest','bchest',18,5,item='bomb',big=True,show='clear:s1').k('pot','pot',1,10,drop='bomb').k('pot','pot',2,10.4,drop='bomb').k('pot','pot',20,10,drop='bomb').fill(['bones','skulls'],7)
    a=m.room(2,1); a.torches(4,10,17).k('enemy','ritter',11,4,grp='r').k('chest','bchest',11,1.6,item='bkey',big=True,show='clear:r').o('pillar_bone',5,3).o('pillar_bone',16,3).o('pillar_bone',5,9).o('pillar_bone',16,9).o('banner',7,-1.2,z=1).o('banner',14,-1.2,z=1).k('pot','pot',1,1,drop='heart').k('pot','pot',20,1,drop='heart').fill(['bones','blood'],5)
    a=m.room(1,1); m.ns(1,1,obj='door_boss',lock='boss'); a.keepm().torches(3,8,13,18).k('enemy','skelett',4,3).k('enemy','kultist',16,3).k('enemy','ghul',14,8).o('coffin',2,2).o('coffin',4,2).o('coffin',17,2).o('coffin',19,2).o('candles',7,1).o('candles',14,1).fill(['bones','skulls'],7)
    m.ew(0,1); x,y=m.xy(0,1); m.th('boulder','boulder',(x+23.5)*16,(y+6.9)*16,bh=31,bomb=True,tint='a08070')
    a=m.room(0,1); a.torches(10).k('enemy','mahr',6,4).k('enemy','mahr',15,8).k('chest','chest',2,5,item='shard'); [a.o('grave%d'%((x*3+y)%4),x,y) for x in(5,8,11,14,17) for y in(2,9)]; a.fill(['bones','candles'],5)
    a=m.room(1,0); a.torches(3,7,14,18); [a.o('skulls',x,1.4) for x in(2,18)]; m.th('boss','knochen',(a.x+11)*16,(a.y+4)*16); a.k('pot','pot',1,10,drop='heart').k('pot','pot',20,10,drop='bomb').fill(['bones'],8)
    m.need((38*16,66*16),(38*16,(5+51+1)*16)); m.check()
def kapelle():
    m=D('kapelle','Die versunkene Kapelle',WWET,WET,music='versunken',ambient='l_tropfen',light=[.22,.33,.36],fog=.12,fogc=[.1,.24,.25]); m.ausgang(('kueste',15.5*16,35.8*16))
    a=m.room(1,3); m.ns(1,3); a.keepm().torches(4,17).t(0,0,22,5).o('pillar_wet',4,3).o('pillar_wet',17,3).o('pillar_wet',4,9).o('pillar_wet',17,9).k('enemy','qualle',8,2).k('enemy','qualle',14,2).k('pot','pot',1,10).k('pot','pot',20,10); x,y=m.xy(1,3); m.f[y-5:y,x+10:x+12]=1; a.o('sign',8,8.4,text='*Wer das Wasser senkt, findet Boden. Wer es hebt, findet Weg.*').fill(['bones','candles'],5)
    a=m.room(1,2); m.ns(1,2,obj='door_bars',cond='on:w1'); m.ew(1,2); a.t(0,0,22,12); a.m.f[a.y+4:a.y+8,a.x:a.x+3]=0; a.m.f[a.y+4:a.y+8,a.x+19:a.x+22]=0; a.torches(3,8,13,18).k('plate','plate',5,2,grp='w1').k('plate','plate',16,2,grp='w1').k('block','block',8,6).o('pillar_wet',7,3).o('pillar_wet',14,3).o('pillar_wet',7,10).o('pillar_wet',14,10).k('enemy','qualle',4,9).k('enemy','qualle',17,9)
    a=m.room(0,2); m.ew(0,2); a.f(4,0,14,12,VOID).t(4,0,14,12); a.torches(1,19).k('chest','chest',1,5,item='key').k('enemy','qualle',10,3).k('enemy','qualle',12,9).k('pot','pot',1,1).k('pot','pot',1,10).o('sign',20,3,text='Unter dem Wasser: *nichts*. Buchstäblich.')
    a=m.room(2,2); a.t(4,0,12,12); a.torches(2,10,18).k('valve','valve',19,3,flag='kap_low').k('enemy','ertrunken',18,8).k('enemy','ertrunken',10,4).k('enemy','qualle',8,9).k('pot','pot',20,10,drop='heart').k('pot','pot',1,1,drop='arrow').o('pillar_wet',17,1.6).fill(['bones'],4)
    a=m.room(1,1); m.ns(1,1,obj='door_boss',lock='boss'); m.ew(1,1,obj='side_lock',lock='key'); a.keepm().torches(3,8,13,18).k('enemy','kultist',5,3).k('enemy','kultist',16,3).k('enemy','ertrunken',11,8).o('pillar_wet',7,2.6).o('pillar_wet',14,2.6).o('coffin_open',2,9).o('coffin',19,9).fill(['bones','candles'],6); m.ew(0,1)
    a=m.room(0,1); a.torches(3,10,18).k('enemy','kultist',6,4,grp='z').k('enemy','ertrunken',12,3,grp='z').k('enemy','ertrunken',12,9,grp='z').k('chest','bchest',3,5,item='sword2',big=True,show='clear:z').k('pot','pot',1,1,drop='heart').k('pot','pot',1,10,drop='heart').fill(['bones','rock_s'],5)
    a=m.room(2,1); a.torches(3,10,18).k('enemy','ritter',14,4,grp='q').k('enemy','kultist',17,8,grp='q').k('chest','bchest',18,5,item='bkey',big=True,show='clear:q').o('pillar_wet',6,3).o('pillar_wet',6,9.6).k('pot','pot',20,1,drop='heart').k('pot','pot',20,10,drop='arrow').fill(['bones'],5)
    a=m.room(1,0); a.f(0,0,22,12,WATER).f(9,5,4,3,WET).f(2,2,3,3,WET).f(17,2,3,3,WET).f(8,10,6,2,WET); a.torches(3,7,14,18); a.k('pot','pot',2,2,drop='heart').k('pot','pot',19,2,drop='arrow').k('pot','pot',4,3,drop='arrow'); m.th('boss','tiefe',(a.x+11)*16,(a.y+4)*16); m.p['meta'].update(bx=(a.x+11)*16,by=(a.y+7)*16)
    m.need((38*16,66*16),(38*16,(5+51+1)*16)); m.check(swim=True)
def schlund():
    m=M('schlund',26,21,VOID,'Unter der Glocke',4,place='dungeon',music='',ambient='l_meer',light=[.2,.25,.33],fog=.2,fogc=[.12,.2,.28],rooms=[[0,0,26,21]]); m.g[:9,:]=WATER; m.g[m.ell(12.5,12.6,10.6,6.2)<1]=FLAG; m.rect(6,7,14,3,FLAG); m.g[:7,:]=WATER; m.rect(10,8,6,10,CARPET); m.g[(m.g==VOID)]=WATER
    m.p['meta'].update(entry=[13*16,17*16]); m.th('boss','mutter',13*16,8.6*16)
    for x,y in((4,12),(21,12),(6,16),(19,16)): m.o('brazier',x,y)
    for x,y in((8,17.4),(17,17.4)): m.k('pot','pot',x,y,drop='heart')
    for x,y in((3.4,14),(21.6,14)): m.k('pot','pot',x,y,drop='heart')
    m.scatter(['bones','skulls','candles'],10,[FLAG],g=8); m.need((13*16,17*16),(13*16,11*16)); m.check()
for f in(stadt,innen,moor,bruch,kueste,hort,beinhaus,kapelle,schlund): f()
# Dinge außerhalb der Dichteprüfung bereinigen
o={}
for k,m in MAPS.items():
    ts=[t for t in m.t if not (t[0]=='look')]
    for t in ts:
        if t[1]=='pot' and t[0]=='deco': t[0]='pot'
        if t[4].get('open','x') is None: del t[4]['open']
        if t[0]=='deco' and t[1]=='sign': t[0]='sign'
    o[k]=dict(w=m.w,h=m.h,g=m.g.flatten().tolist(),f=m.f.flatten().tolist(),t=ts,p=m.p)
json.dump(o,open('/tmp/maps.json','w')); print({k:len(v['t']) for k,v in o.items()})
