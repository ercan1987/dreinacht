import sys,os; sys.path.insert(0,os.path.dirname(__file__))
from px import *
import math
OUT=os.path.join(os.path.dirname(__file__),'../../godot/assets/sprites/')
FW,FH=32,32
def head(c,s,d,cx,cy):
    r=s.get('hr',4.6); face=s.get('face','skin'); hood=s.get('hood'); hr=s.get('hoodr','blue'); hair=s.get('hair')
    side=d=='s'
    fcx=cx+(1.3 if side else 0)
    if hood=='hood':
        if d=='s': c.cap(cx-3,cy+1,cx-7,cy+5+s.get('_fl',0),3,1.1,hr,.1,.6)
        c.ell(cx-(.6 if side else 0),cy-.4,r+1.2,r+1.0,hr)
        if d=='u': c.cap(cx,cy+2,cx+1,cy+8+s.get('_fl',0),2.8,1,hr,.12,.66)
    elif hood=='veil':
        c.ell(cx,cy,r+1,r+.8,hr); c.poly([(cx-r-1,cy),(cx+r+1,cy),(cx+r+2,cy+9),(cx-r-2,cy+9)],hr,.55,.2)
    else:
        if d=='u': c.ell(cx,cy,r,r*.98,hair or {'stone':'stone','hang':'black','skull':'bone'}.get(face,'skin'))
    if d!='u':
        fr='skin'
        if face in('skin','old','beard','stubble'): 
            c.ell(fcx,cy+.7,r-.5,r-.6,s.get('skin','skin'),.35,.9)
            ex=[cx-2,cx+1] if not side else [cx+3]
            for e in ex: c.p(e,cy+.6,'black',.05); c.p(e,cy+1.6,'black',.2)
            if face=='old':
                for e in ex: c.p(e,cy-.6,'pale',.8)
            if face=='beard': 
                b=s.get('beard','ash'); c.poly([(fcx-3.4,cy+2),(fcx+3.4,cy+2),(fcx+2.4,cy+6.5),(fcx,cy+8),(fcx-2.4,cy+6.5)],b,.8,.35)
                c.p(fcx-.5,cy+2.6,'blood',.3)
            else: c.p(fcx-.5+(1 if side else 0),cy+3.1,'blood',.35)
        elif face=='mask':     # blasses Gesicht der Läuterin / des Läuters
            c.ell(fcx,cy+.8,r-.7,r-.8,'pale',.6,1.0)
            ex=[cx-2,cx+1] if not side else [cx+3]
            for e in ex:
                c.p(e,cy+.2,'black',0); c.p(e,cy+1.2,'black',0)
                c.p(e,cy+2.2,s.get('tear','blue'),.5)
        elif face=='void':
            c.ell(fcx,cy+.8,r-.6,r-.7,'black',.0,.12)
            ex=[cx-2,cx+1] if not side else [cx+3]
            for e in ex: c.p(e,cy+.8,s.get('eye','ember'),.85); 
        elif face=='skull':
            c.ell(fcx,cy+.2,r-.4,r-.4,'bone',.35,.95); c.rect(fcx-2.2,cy+3,4.4,2.4,'bone',.62,.45)
            ex=[cx-2.2,cx+.8] if not side else [cx+2.4]
            for e in ex:
                for q in((0,0),(1,0),(0,1),(1,1)): c.p(e+q[0],cy+.2+q[1],'black',0)
                if s.get('eye'): c.p(e+.5,cy+.7,s['eye'],.8)
            c.p(fcx-.5,cy+2.6,'black',.1)
            for q in(-2,0,2): c.p(fcx+q-.5,cy+4.4,'black',.2)
        elif face=='beak':
            br=s.get('beakr','bone')
            c.ell(fcx,cy+.4,r-.6,r-.7,br,.25,.85)
            if side: c.poly([(cx+1.5,cy-.6),(cx+9.5,cy+4.6),(cx+1.5,cy+3.8)],br,.85,.3); c.p(cx+2,cy-.4,s.get('eye','ember'),.7); c.p(cx+3,cy-.4,'black',0)
            else:
                c.poly([(cx-1.9,cy+.8),(cx+1.9,cy+.8),(cx+.4,cy+7.2),(cx-.4,cy+7.2)],br,.95,.4)
                for e in(cx-2.6,cx+1.6): c.p(e,cy,'black',0); c.p(e,cy+1,s.get('eye','ember'),.7)
        elif face=='stone':
            c.ell(fcx,cy+.4,r-.2,r-.2,'stone',.3,.95); c.rect(fcx-3.6,cy-1.4,7.2,1.6,'stone',.85,.5)
            ex=[cx-2.6,cx+1] if not side else [cx+2]
            for e in ex: c.p(e,cy+.8,'ember',.75); c.p(e+1,cy+.8,'ember',.5)
            for q in range(-2,3): c.p(fcx+q-.5,cy+3.4,'black',.1)
        elif face=='fish':
            c.ell(fcx,cy+.6,r-.4,r-.6,'sea',.3,.95)
            ex=[cx-3,cx+1.4] if not side else [cx+2]
            for e in ex:
                for q in((0,0),(1,0),(0,1),(1,1)): c.p(e+q[0],cy+q[1]-.4,'pale',.95)
                c.p(e+.6,cy+.6,'black',0)
            for q in range(-2,3): c.p(fcx+q-.5,cy+3.8,'pale',.9 if q%2 else .2)
        elif face=='hang':
            c.ell(cx,cy,r+.4,r+.6,'black',.15,.75)
            ex=[cx-2,cx+1] if not side else [cx+3]
            for e in ex: c.p(e,cy+.6,'pale',.9)
    if hood=='hood' and d!='u':
        m=(np.hypot((c.X-fcx)/(r-.3),(c.Y-cy-.9)/(r-.3))<=1.0)
        pass
    # Haare / Hüte
    if hair and hood is None and d!='u':
        m=c.ell(cx-(1 if side else 0),cy-1.6,r+.4,r-1.0,hair,.2,.8,clip=(c.Y<cy-.4)|((c.X<cx-1.6) if side else (np.abs(c.X-cx)>r-.8)&(c.Y<cy+3)))
    if s.get('long') and hood is None:
        for q in ([-1,1] if not side else [-1]): c.cap(cx+q*(r-.4),cy,cx+q*(r+.2),cy+6,1.5,1,hair,.15,.65)
        if d=='u': c.cap(cx,cy,cx,cy+7,4,2.6,hair,.15,.7)
    hat=s.get('hat'); h2=s.get('hatr','black')
    if hat=='wide':
        c.ell(cx,cy-1.6,r+4.4,1.9,h2,.15,.75); c.poly([(cx-3.4,cy-2),(cx+3.4,cy-2),(cx+2.6,cy-7.5),(cx-2.6,cy-7.5)],h2,.65,.35,(1,0)); c.rect(cx-3.2,cy-3.4,6.4,1,s.get('band','blood'),.6)
    elif hat=='helm':
        c.ell(cx,cy-1.4,r+.8,r-.4,'metal',.2,.95,clip=c.Y<cy+.3); c.rect(cx-r-1.4,cy-.8,2*r+2.8,1.2,'metal',.75,.4); c.p(cx-.5,cy-r-2,'metal',.8)
        if d!='u': c.rect(fcx-.6,cy,1.2,3,'metal',.7)
    elif hat=='cap':
        c.ell(cx,cy-2.2,r+.6,r-1.4,h2,.2,.8,clip=c.Y<cy-.4); c.rect(cx-r-.4,cy-1.2,2*r+.8,1.4,h2,.75,.5)
    elif hat=='kerchief':
        c.ell(cx,cy-1.2,r+.6,r-.4,h2,.2,.85,clip=(c.Y<cy-.6)|(np.abs(c.X-cx)>r-.8)&(c.Y<cy+2))
        if d=='u': c.ell(cx,cy,r+.4,r,h2,.2,.8)
    elif hat=='candle':
        c.ell(cx,cy-2,r+1.8,1.6,'metal',.2,.8); c.rect(cx-1,cy-7,2,5,'bone',.85,.5); c.p(cx-.5,cy-8.5,'ember',.9); c.p(cx-.5,cy-9.5,'ember',.6)
    elif hat=='crown':
        c.rect(cx-r,cy-3,2*r,1.6,'gold',.7,.4)
        for q in(-4,-1.4,1.2,3.6): c.rect(cx+q-.4,cy-5.2,1,2.4,'gold',.85,.6)
    elif hat=='feather':
        for q in(-3,-1,1,3): c.cap(cx+q*.6,cy-3,cx+q*1.5-(2 if side else 0),cy-8+abs(q)*.7,1.2,.4,'black',.3,.9)
    elif hat=='fin':
        c.poly([(cx-1,cy-9),(cx+(-5 if side else 1.2),cy-2),(cx+2.5,cy-3)],'sea',.85,.35)
    elif hat=='horn':
        for q in(-1,1): c.cap(cx+q*3.4,cy-2.5,cx+q*5.6,cy-7,1.3,.4,'bone',.2,.8)
    if s.get('ears')=='bell':
        for q in(-1,1): c.ell(cx+q*(r+1.4),cy+3,1.6,1.9,'gold')
def human(s,d='d',act='walk',f=0):
    c=C(FW,FH); side=d=='s'; cx=16; w=s.get('w',4.6); Ht=s.get('H',22); ro=s.get('robe','blue'); r2=s.get('robe2',ro); lr=s.get('leg','dirt'); br=s.get('boot','wood')
    arm=s.get('arm',ro); hand=s.get('hand','skin'); skirt=s.get('skirt',False); hunch=s.get('hunch',0)
    ph=f%4; bob=[0,-1,0,-1][ph] if act=='walk' else 0
    sw=[1,0,-1,0][ph] if act=='walk' else 0
    lean=0; ax=0
    if act=='atk': lean=[-1,1,1][f]; bob=[0,1,1][f]
    if act=='hurt': lean=-2; bob=-1
    if act=='cast': bob=0
    s=dict(s); s['_fl']=[0,1,0,-1][ph] if act=='walk' else 0
    ground=28; hipy=ground-5; shy=ground-Ht*.6+bob; hy=ground-Ht+5.2+bob+hunch*.6; hx=cx+lean*(1 if side else 0)+(hunch if side else 0)
    if not side and d=='d' and act=='atk': hy+=lean*.6
    if s.get('float'): hipy-=0
    # Umhang hinten
    cl=s.get('cloak')
    if cl and d!='u':
        o=-1.6 if side else 0
        c.poly([(cx-w-.6+o,shy),(cx+w+.6+o*1.4,shy),(cx+w+1.8+o*2,ground-3+bob*.5),(cx-w-1.8+o*1.6-sw*.7*(1 if side else 0),ground-3+bob*.5)],cl,.42,.1)
    if s.get('sack'):
        c.ell(cx+(-6 if side else 4),shy+1,7,8,'greywood',.1,.7)
    # Beine
    if not skirt and not s.get('float'):
        if side:
            for q,(o,t) in enumerate(((-1,.45),(1,.7))):
                fx=cx+o*sw*3.0+(o*1.2 if act=='atk' else 0); ly=ground-1-(1.6 if (act=='walk' and ph in(1,3) and q==(ph==1)) else 0)
                c.cap(cx+o*.4,hipy-1,fx,ly-1,2,1.6,lr,.08,t); c.cap(fx-.3,ly-.5,fx+1.6,ly,1.4,1.3,br,.1,t)
        else:
            for q,o in enumerate((-1,1)):
                lift=1.8 if act=='walk' and ((ph==0 and q==0) or (ph==2 and q==1)) else 0
                c.cap(cx+o*2.1,hipy-1,cx+o*2.3,ground-2-lift,1.9,1.6,lr,.08,.6); c.ell(cx+o*2.3,ground-1-lift,1.9,1.5,br,.12,.7)
    # hinterer Arm
    def armd(o,back=False):
        rx,ry=(cx+o*(w-.2),shy+1.6)
        ln=s.get('al',5.8)
        if side:
            rx=cx+(o*.8); a=sw*o*-2.6
            ex,ey=rx+a,shy+1.6+ln
            if act=='atk' and o>0: ex,ey=[(rx-4,shy-2),(rx+6,shy+3),(rx+5,shy+6)][f]
            if act=='cast': ex,ey=rx+5,shy
        else:
            ex,ey=cx+o*(w+1.2),shy+1.4+ln-(1.2 if sw*o>0 else 0)
            if act=='atk' and o>0:
                ex,ey=([(cx+w+4,shy-3),(cx+w+1,shy+6),(cx-1,shy+8)] if d=='d' else [(cx+w+4,shy),(cx+w,shy-5),(cx-1,shy-7)])[f]
            if act=='cast': ex,ey=cx+o*(w+3.4),shy-3
        if s.get('reach'): ex,ey=(rx+6,shy+3+o) if side else (cx+o*(w-.5),shy+(8 if d=='d' else 2))
        t=.5 if back else .78; aw=s.get('aw',1.9)
        c.cap(rx,ry,ex,ey,aw,aw-.4,arm,.12,t); c.ell(ex,ey+.8,aw-.45,aw-.45,hand,.3,.85 if not back else .55)
        return ex,ey
    if side: armd(-1,True)
    elif d=='u': pass
    # Rumpf
    ww=w*(.78 if side else 1)
    bott=ground-(1 if skirt else 4)+0; bw=ww*(s.get('flare',1.35) if skirt else 1.12)
    if s.get('float'): bott=ground-2; bw=ww*.8
    sx=sw*(.8 if skirt else 0)
    pts=[(hx-ww*.82,shy-.6),(hx+ww*.82,shy-.6),(cx+ww+.2,shy+3),(cx+bw+sx*.6,bott),(cx-bw+sx*.6,bott),(cx-ww-.2,shy+3)]
    m=c.poly(pts,ro,.72,.3)
    # Rundung
    rx_=(c.X-cx)/(bw+.1); c.a[m&(rx_>.45),:3]*=.72; c.a[m&(rx_<-.72),:3]*=.86
    if skirt and act=='walk':
        for q in(-.5,.1,.6): 
            xx=cx+q*bw+sx; c.line(xx,shy+7,xx+q*1.5,bott-1,ro,.15)
    elif skirt:
        for q in(-.5,.1,.6): c.line(cx+q*bw,shy+7,cx+q*bw+q*1.5,bott-1,ro,.15)
    if s.get('ragged'):
        for x in range(int(cx-bw)-1,int(cx+bw)+2):
            if (x*7+f)%3==0: 
                for y in range(int(bott)-2,int(bott)+1): 
                    if 0<=y<FH: c.a[y,x,3]=0
    if s.get('ribs') and d!='u':
        for k in range(3): 
            y=shy+1.5+k*2; c.line(cx-ww+1.4,y,cx+ww-1.6,y,'bone',.8 if k<2 else .6)
        c.line(cx-.5,shy,cx-.5,shy+7,'bone',.55)
    if s.get('apron') and d!='u':
        c.poly([(cx-ww*.5+(1 if side else 0),shy+2),(cx+ww*.55+(1 if side else 0),shy+2),(cx+ww*.9,bott-1),(cx-ww*.7+(1.5 if side else 0),bott-1)],s['apron'],.8,.5)
    if s.get('belt'): c.rect(cx-ww-.2,shy+6.2,2*ww+.4,1.3,s['belt'],.55); 
    if s.get('buckle') and d!='u': c.p(cx+(1 if side else -.5),shy+6.4,'gold',.85)
    if s.get('plates'):
        for q in(-1,1): 
            if not side or q>0: c.ell(cx+(q*(w+.2) if not side else 0),shy+.8,2.8,2.2,s['plates'],.2,.95)
        if d!='u': c.poly([(cx-ww*.7,shy),(cx+ww*.7,shy),(cx+ww*.5,shy+6),(cx-ww*.5,shy+6)],s['plates'],.8,.35)
    if s.get('rock'):
        r=np.random.RandomState(4)
        for _ in range(9):
            qx,qy=cx+r.uniform(-ww,ww),r.uniform(shy+1,bott-1); c.ell(qx,qy,1.8,1.5,'stone',.35,.85)
        c.ps([(cx-3,shy+3),(cx-2,shy+4),(cx+1,shy+8),(cx+2,shy+7)],'moss',.7)
    if cl and d=='u':
        c.poly([(cx-w-.4,shy-.6),(cx+w+.4,shy-.6),(cx+w+1.6+sw*.5,bott+1),(cx-w-1.6+sw*.5,bott+1)],cl,.75,.25)
        for q in(-.4,.35): c.line(cx+q*w,shy+4,cx+q*w*1.3+sw*.5,bott,cl,.12)
        if s.get('feathers'):
            for y in range(3):
                for x in range(-2,3): c.cap(cx+x*2.2+(y%2),shy+2+y*3.4,cx+x*2.4+(y%2),shy+4.5+y*3.4,1.2,.5,cl,.25,.85)
    if cl and d!='u':
        c.poly([(cx-w-.8,shy-1.2),(cx+w+.8,shy-1.2),(cx+w+1.2,shy+3.4),(cx,shy+(2.2 if not side else 3)),(cx-w-1.2,shy+3.4)],cl,.85,.45)
        if s.get('feathers'):
            for x in range(-2,3): c.cap(cx+x*2.3,shy+1,cx+x*2.7,shy+4.4,1.3,.5,cl,.25,.95)
    # Arme vorn
    hp=None
    if side: hp=armd(1)
    else:
        armd(-1); hp=armd(1)
    if s.get('rope') and d!='u': c.line(cx-2,shy-.4,cx+1,shy+1,'bone',.6); c.line(cx+1,shy+1,cx+1,shy+7,'bone',.5)
    if s.get('scarf'):
        sc=s['scarf']; c.ell(hx,shy-.3,w*.86,1.9,sc,.25,.85)
        fl=s['_fl']
        if side: c.cap(hx-3,shy,hx-8,shy+2+fl,1.5,.9,sc,.2,.75)
        elif d=='u': c.cap(hx+1,shy,hx+3+fl,shy+6,1.4,1,sc,.25,.85)
        else: c.cap(hx-2.4,shy+.6,hx-3.2+fl*.5,shy+4.6,1.2,.9,sc,.25,.85)
    if s.get('lantern') and act!='cast':
        lx,ly=(cx-w-.8,shy+8) if not side else (cx-2.8,shy+8.5)
        if d=='u': lx=cx+w+.6
        c.rect(lx-1.4,ly-1.6,3,4,'metal',.45,.2); c.p(lx,ly,'ember',.95); c.p(lx,ly+1,'ember',.65); c.p(lx-1,ly,'ember',.5)
    if d=='u' and s.get('sack'): c.ell(cx+1,shy+2,8,8.5,'greywood',.1,.75)
    head(c,s,d,hx,hy)
    it=s.get('item')
    if it and hp:
        x,y=hp
        if it=='staff': c.line(x+.5,y-11,x+.5,min(27,y+9),'wood',.6); c.ell(x+.5,y-12,1.8,1.8,'gold')
        if it=='spear': c.line(x+.5,y-14,x+.5,min(27,y+8),'wood',.6); c.poly([(x-1,y-13),(x+1,y-18),(x+3,y-13)],'metal',.95,.5)
        if it=='lamp': c.line(x,y-1,x+3,y-1,'metal',.4); c.rect(x+1.4,y,3,4,'metal',.5,.25); c.p(x+2.5,y+1,'ember',.95); c.p(x+2.5,y+2,'ember',.7)
        if it=='shovel': c.line(x+.5,y-8,x+.5,26,'wood',.65); c.rect(x-1,24,3.6,4,'metal',.75,.4)
        if it=='axe': c.line(x+.5,y-8,x+.5,y+6,'wood',.6); c.poly([(x+1,y-8),(x+5,y-9),(x+5,y-3),(x+1,y-4)],'metal',.95,.4,(1,0))
    if act=='roll':
        q=C(FW,FH); col=ro
        a=f*math.pi/2+.4
        q.ell(16,22.5,6,5.6,cl or ro,.15,.85); q.ell(16+math.cos(a)*3,22.5+math.sin(a)*3,2.8,2.8,'pale' if s.get('face')=='mask' else (s.get('hoodr') or ro),.4,1)
        q.cap(16-math.cos(a)*2,22.5-math.sin(a)*2,16-math.cos(a)*5,22.5-math.sin(a)*4.4,1.6,1.2,br,.2,.7)
        if s.get('scarf'): q.cap(16-math.sin(a)*4,22.5+math.cos(a)*3,16-math.sin(a)*6,22+math.cos(a)*5,1.2,.8,s['scarf'],.3,.8)
        c=q
    c.outline((7,6,13)); return c
S={}
S['hero']=dict(hood='hood',hoodr='blue',robe='blue',cloak='blue',face='mask',scarf='blood',leg='black',boot='wood',belt='wood',buckle=1,lantern=1,arm='blue',hand='pale')
S['rabe']=dict(hood=None,hair='black',robe='black',cloak='black',feathers=1,face='beak',hat='feather',beakr='gold',eye='blood',leg='black',boot='gold',arm='black',hand='bone',w=4.0,H=21,scarf='violet')
S['stein']=dict(robe='stone',rock=1,face='stone',leg='stone',boot='stone',arm='stone',hand='stone',w=8.2,H=26,hr=5,aw=3.3,al=8.4,scarf='dirt')
S['tiefe']=dict(robe='sea',face='fish',hat='fin',hair='sea',leg='sea',boot='sea',arm='sea',hand='sea',w=4.2,H=23,al=7,cloak='water',belt='bone')
S['zwoelf']=dict(hood='hood',hoodr='pale',robe='pale',cloak='pale',face='void',eye='ember',w=5.4,H=26,skirt=True,ears='bell',scarf='gold',arm='pale',hand='bone',belt='gold')
S['h_kerze']=dict(S['hero'],hood=None,hat='candle',hair='bone',face='void',eye='ember')
S['h_hetz']=dict(S['hero'],face='skin',skin='greywood',hat='horn')
S['h_toten']=dict(S['hero'],face='skull')
N={
'ursel':dict(hood='veil',hoodr='ash',robe='violet',face='old',skirt=True,item='staff',w=4.4,H=20,hunch=1),
'kuester':dict(hat='wide',hair='black',robe='black',cloak='black',face='void',eye='pale',skirt=True,w=4.4,H=27,al=8,hand='pale',scarf='pale'),
'agnes':dict(hair='dirt',hat='kerchief',hatr='bone',robe='blood',apron='bone',skirt=True,w=4.4,H=21),
'till':dict(hair='dirt',robe='greywood',scarf='gold',w=3.4,H=15,hr=4.1,al=4,leg='dirt'),
'doktor':dict(hood='hood',hoodr='black',hat='wide',robe='black',cloak='black',face='beak',eye='green',skirt=True,w=4.6,H=24,hand='wood',belt='wood'),
'adele':dict(hood='veil',hoodr='black',robe='black',apron='pale',face='skin',skirt=True,w=4.4,H=21),
'konrad':dict(hat='helm',face='beard',beard='dirt',robe='metal',plates='metal',leg='blue',item='spear',w=5,H=23,arm='blue',scarf='blood'),
'marthe':dict(hair='blood',long=1,robe='green',apron='greywood',skirt=True,w=4.2,H=21,face='skin'),
'veit':dict(face='hang',robe='blood',w=6.2,H=25,aw=2.6,arm='skin',belt='wood',leg='black',item='axe',buckle=1),
'ruprecht':dict(hat='candle',face='beard',beard='pale',robe='dirt',cloak='greywood',item='lamp',w=5,H=22,skirt=True),
'jost':dict(hat='cap',hatr='violet',face='beard',beard='wood',robe='gold',apron='wood',w=6.6,H=21,skirt=True,flare=1.1),
'enno':dict(hat='cap',hatr='sea',face='beard',beard='ash',robe='sea',leg='dirt',w=4.8,H=22,scarf='bone'),
'bartel':dict(hat='cap',hatr='ash',face='old',robe='dirt',leg='black',w=6.4,H=24,item='shovel',aw=2.4),
'ilse':dict(hair='black',long=1,robe='violet',face='skin',skin='pale',w=3.8,H=20,skirt=True,rope=1,ragged=1),
'frau':dict(hat='kerchief',hatr='blue',hair='wood',robe='greywood',apron='ash',skirt=True,w=4.4,H=21,face='old'),
'mann':dict(hat='cap',hatr='wood',face='stubble',robe='greywood',leg='dirt',w=4.8,H=22),
'kind':dict(hair='wood',robe='violet',w=3.4,H=15,hr=4.1,al=4,leg='black',skirt=True),
'bettler':dict(hood='hood',hoodr='dirt',robe='dirt',face='beard',beard='ash',w=4.4,H=18,skirt=True,ragged=1,hunch=1),
'braut':dict(hood='veil',hoodr='pale',robe='pale',face='void',eye='sea',skirt=True,w=4.2,H=23,ragged=1,hand='pale'),
'sackmann':dict(hood='hood',hoodr='greywood',robe='dirt',face='void',eye='blood',sack=1,w=6.4,H=27,aw=2.6,al=9,hand='flesh',leg='black',ragged=0),
'ghul':dict(face='skull',eye='green',robe='flesh',arm='flesh',hand='bone',leg='moss',boot='flesh',w=4.4,H=20,hunch=2,reach=1,skirt=False,ribs=1),
'skelett':dict(face='skull',eye='blood',robe='black',ribs=1,arm='bone',hand='bone',leg='bone',boot='bone',w=4,H=22,aw=1.3,hr=4.8),
'ertrunken':dict(face='fish',hair='moss',long=1,robe='sea',arm='sea',hand='pale',leg='black',boot='sea',w=4.8,H=22,reach=1,ragged=1,skirt=True),
'ritter':dict(hat='helm',face='void',eye='blood',robe='black',plates='metal',cloak='blood',leg='metal',boot='metal',arm='metal',hand='metal',w=6.4,H=26,aw=2.6,item='axe'),
'kultist':dict(hood='hood',hoodr='blood',robe='blood',face='void',eye='ember',skirt=True,w=4.4,H=23,hand='pale'),
}
# Blatt: Zeilen d,u,s ; Spalten: walk0-3, atk0-2, cast, hurt, roll0-3  (13)
COL=[('walk',0),('walk',1),('walk',2),('walk',3),('atk',0),('atk',1),('atk',2),('cast',0),('hurt',0),('roll',0),('roll',1),('roll',2),('roll',3)]
def sheet(s,cols):
    W=C(FW*len(cols),FH*3)
    for r,d in enumerate('dus'):
        for i,(a,f) in enumerate(cols): W.blit(human(s,d,a,f),i*FW,r*FH)
    return W
if __name__=='__main__':
    prev=[]
    for k,s in S.items(): w=sheet(s,COL); w.img().save(OUT+k+'.png'); prev.append(w)
    for k,s in N.items(): w=sheet(s,COL[:8]); w.img().save(OUT+k+'.png')
    P=C(FW*13,FH*3*8)
    for i,w in enumerate(prev): P.blit(w,0,i*96)
    bg=Image.new('RGB',(P.w,P.h),(52,56,60)); im=P.img(); bg.paste(im,(0,0),im); bg.resize((P.w*3,P.h*3),0).save('/tmp/c1.png')
    ks=list(N); Q=C(FW*2*8,FH*2*4)
    for i,k in enumerate(ks):
        x,y=(i%16)*32,(i//16)*64; Q.blit(human(N[k],'d'),x,y); Q.blit(human(N[k],'s','walk',0),x,y+32)
    bg=Image.new('RGB',(Q.w,128),(52,56,60)); im=Q.img(); bg.paste(im,(0,0),im); bg.resize((Q.w*3,128*3),0).save('/tmp/c2.png')
