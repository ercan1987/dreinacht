import sys,os; sys.path.insert(0,os.path.dirname(__file__))
from px import *
OUT=os.path.join(os.path.dirname(__file__),'../../godot/assets/tiles/')
N=128
def voro(n,cx,cy,seed,jit=.8,sx=1,sy=1):
    r=np.random.RandomState(seed); yy,xx=np.mgrid[0:n,0:n]+.5
    gx=n/cx; gy=n/cy; P=[]
    for j in range(cy):
        for i in range(cx):
            P.append(((i+.5+(j%2)*.5+(r.rand()-.5)*jit)*gx,(j+.5+(r.rand()-.5)*jit)*gy))
    P=np.array(P); D=[]
    for px,py in P:
        dx=np.abs(xx-px%n); dx=np.minimum(dx,n-dx); dy=np.abs(yy-py%n); dy=np.minimum(dy,n-dy)
        D.append(np.hypot(dx*sx,dy*sy))
    D=np.array(D); o=np.argsort(D,0); id_=o[0]; d1=np.take_along_axis(D,o[:1],0)[0]; d2=np.take_along_axis(D,o[1:2],0)[0]
    # Richtung zum Zentrum
    cxm=P[id_][...,0]; cym=P[id_][...,1]
    dx=(xx-cxm+n/2)%n-n/2; dy=(yy-cym+n/2)%n-n/2
    return id_,d1,d2-d1,dx,dy
def save(a,name): Image.fromarray(np.clip(a,0,255).astype(np.uint8)).save(OUT+name+'.png')
def roll(a,k): return np.roll(np.roll(a,k,0),k,1)
def cobble(seed=1,ramp='cold',c=(12,14),base=.36):
    id_,d,e,dx,dy=voro(N,*c,seed,.7); r=np.random.RandomState(seed)
    tone=r.rand(c[0]*c[1])[id_]
    t=base+tone*.17+(-dx*.5-dy*.7)*.035+(fbm(N,seed+1)-.5)*.2
    t[e<1.7]=.1; t[(e>=1.7)&(e<2.8)&(dx+dy<0)]+=.12; t[(e>=1.7)&(e<2.8)&(dx+dy>1)]-=.1
    a=ramp_img(t,ramp,.3)
    m=(fbm(N,seed+7)>.66)&(e<2.6); a[m]=ramp_img(t*0+.35+tone*.2,'moss')[m]
    return a
def flag(seed=3,ramp='stone',s=16,base=.33):
    r=np.random.RandomState(seed); t=np.zeros((N,N)); y=0
    for row in range(N//s):
        off=r.randint(0,4)*8 ; x=0
        while x<N:
            w=[16,24,32][r.randint(3)]; w=min(w,N-x) 
            if N-x-w<12: w=N-x
            v=base+(r.rand()-.5)*.16; X=(np.arange(x,x+w)+off)%N; Y=np.arange(y,y+s)
            b=np.full((s,w),v); b[0,:]=.07; b[:,0]=.07; b[1,1:]+=.13; b[1:,1]+=.09; b[-1,1:]-=.08; b[1:,-1]-=.07
            if r.rand()<.35:
                cx=r.randint(3,w-3); cy=1
                while cy<s-1 and 1<cx<w-1: b[cy,cx]=.09; b[cy,min(w-1,cx+1)]+=.06; cy+=1; cx+=r.randint(-1,2)
            t[np.ix_(Y,X)]=b; x+=w
        y+=s
    t+=(fbm(N,seed+5)-.5)*.22; t[r.rand(N,N)<.012]-=.12
    return ramp_img(t,ramp,.35)
def plank(seed=5,ramp='wood',base=.38):
    r=np.random.RandomState(seed); t=np.zeros((N,N)); g=fbm(N,seed,(4,16),(1,.5))
    for row in range(16):
        y=row*8; x0=r.randint(0,N); L=0
        while L<N:
            w=min(N-L,[32,48,64][r.randint(3)]); X=(np.arange(L,L+w)+x0)%N
            v=base+(r.rand()-.5)*.18; b=np.full((8,w),v)
            for k in range(1,7): b[k]+= (r.rand()-.5)*.1
            b[0]=.08; b[1]+=.1; b[7]-=.1; b[:,0]=.08
            for nx in (2,w-2): b[3,nx%w]=.1
            t[np.ix_(range(y,y+8),X)]=b; L+=w
    return ramp_img(t+(g-.5)*.18,ramp,.25)
def tufts(a,t,ramp,seed,n,dens,lo=.45,hi=.85,h=(2,5)):
    r=np.random.RandomState(seed)
    k=0
    while k<n:
        x,y=r.randint(0,N,2)
        if dens is not None and r.rand()>dens[y,x]: k+=.3; continue
        k+=1
        for b in range(r.randint(2,5)):
            L=r.randint(*h); bx=x+b*1-1; ln=r.randint(-1,2); 
            for i in range(L):
                tt=lo+(hi-lo)*i/L*r.uniform(.8,1.1)
                a[(y-i)%N,(bx+(ln if i>L//2 else 0))%N]=R[ramp][int(np.clip(tt,0,1)*5)]
def grass(seed=11,ramp='grass',base=.27,n=620,hi=.8):
    f=fbm(N,seed); t=base+(f-.5)*.32
    a=ramp_img(t,ramp,.7); tufts(a,t,ramp,seed+1,n,np.clip(f*1.7-.35,0.05,1),.3,hi)
    r=np.random.RandomState(seed+9)
    for _ in range(26): x,y=r.randint(0,N,2); a[y,x]=R['bone'][2]
    return a
def dirt(seed=21,ramp='dirt',base=.36,peb=70,pr='stone'):
    f=fbm(N,seed); t=base+(f-.5)*.34+(fbm(N,seed+3,(32,64),(1,.6))-.5)*.14
    a=ramp_img(t,ramp,.6); r=np.random.RandomState(seed)
    for _ in range(peb):
        x,y=r.randint(0,N,2); w=r.randint(1,3)
        for i in range(w+1): a[y,(x+i)%N]=R[pr][3+(i==0)]; a[(y+1)%N,(x+i)%N]=R[ramp][0]*.6+R[ramp][1]*.4
    return a
def mud(seed=31):
    f=fbm(N,seed,(3,6,12,24)); t=.26+(f-.5)*.3; a=ramp_img(t,'moss',.6)
    p=f<.36; a[p]=ramp_img(.18+f*.4,'water',.4)[p]
    e=(f>=.36)&(f<.4); a[e]=R['moss'][3]*.8
    tufts(a,t,'moss',seed+1,150,np.clip(f*1.6-.4,0,1),.35,.8); return a
def ash(seed=41):
    f=fbm(N,seed); t=.3+(f-.5)*.3; a=ramp_img(t,'ash',.7); r=np.random.RandomState(seed)
    for _ in range(60):
        x,y=r.randint(0,N,2)
        if r.rand()<.4:
            for i in range(r.randint(3,6)): a[(y+i//3)%N,(x+i)%N]=R['bone'][3-(i%3==2)]
        else: a[y,x]=R['ash'][5]; a[(y+1)%N,x]=R['ash'][0]
    return a
def sand(seed=51):
    yy,xx=np.mgrid[0:N,0:N]/N; f=fbm(N,seed)
    t=.36+.07*np.sin((yy*12+np.sin(xx*2*np.pi)*.5+f*2.2)*2*np.pi)+(f-.5)*.2
    a=ramp_img(t,'ash',.5)*np.array([.94,.93,.9]); r=np.random.RandomState(seed)
    for _ in range(34): x,y=r.randint(0,N,2); a[y,x]=R['bone'][4]; a[y,(x+1)%N]=R['bone'][2]
    return a
def carpet():
    t=np.full((N,N),.3); yy,xx=np.mgrid[0:N,0:N]
    t+=((xx+yy)%8==0)*.08+((xx-yy)%8==0)*.08; t+=(fbm(N,61)-.5)*.2
    return ramp_img(t,'blood',.4)
def topfill(seed,ramp,base=.13):
    return ramp_img(base+(fbm(N,seed)-.5)*.16,ramp,.7)
def canopy(seed=71):
    id_,d,e,dx,dy=voro(N,8,9,seed,.95); r=np.random.RandomState(seed); tn=r.rand(72)[id_]
    t=.13+tn*.1+(-dx*.45-dy*.8)*.022+(fbm(N,seed+2,(32,64),(1,.8))-.5)*.34; t-=np.clip(2.6-e,0,2.6)*.05
    a=ramp_img(np.clip(t,0.02,1),'moss',.5); f=fbm(N,seed)
    for _ in range(1500):
        x,y=r.randint(0,N,2); v=t[y,x]
        if v>.2: a[y,x]=R['moss'][min(4,int(v*6)+1)]; a[y,(x+1)%N]=R['moss'][min(4,int(v*6)+1)]; a[(y+1)%N,x]=R['moss'][0]
    return a
# ---- Fassaden 128x32
def face_brick(seed,ramp,moss=.0,bw=16,bh=8,base=.4):
    r=np.random.RandomState(seed); t=np.zeros((32,N)); id_=np.zeros((32,N),int)
    for row in range(32//bh):
        off=(row%2)*bw//2
        for k in range(N//bw):
            X=(np.arange(k*bw,(k+1)*bw)+off)%N; b=np.full((bh,bw),base+(r.rand()-.5)*.2)
            b[-1]=.06; b[:,-1]=.06; b[0,:-1]+=.12; b[1:-1,0]+=.07; b[-2,:-1]-=.09
            if r.rand()<.15: b[1:-1,1:-1]-=.13
            t[np.ix_(range(row*bh,(row+1)*bh),X)]=b
    t+=(fbm(N,seed)[:32]-.5)*.2; t-=np.linspace(-.05,.2,32)[:,None]
    t[0:2]=base+.25; t[2]=.05
    a=ramp_img(t,ramp,.3)
    if moss:
        f=fbm(N,seed+3,(8,16,32),(1,.7,.5))
        for x in range(N):
            L=int(f[0,x]*moss)
            for y in range(L): a[2+y,x]=R['moss'][3 if y<L-2 else 1]
    return a
def face_rock(seed,ramp,base=.4):
    n=N; id_,d,e,dx,dy=voro(n,14,8,seed,.9,1.5,.62); r=np.random.RandomState(seed); tn=r.rand(112)[id_]
    t=(base+tn*.18+(-dx*.75-dy*.12)*.05); t[e<1.1]=.09; t=t[:32]
    t=t+(fbm(N,seed+1)[:32]-.5)*.2-np.linspace(-.08,.24,32)[:,None]; 
    f=fbm(N,seed+2,(8,16),(1,.6))[0]
    a=ramp_img(t,ramp,.35)
    for x in range(N):
        L=2+int(f[x]*5); a[:L,x]=R[ramp][4]*.55+R['grass'][4]*.45 if ramp!='ash' else R[ramp][4]; a[L,x]=R[ramp][0]
    return a
def face_trunks(seed=81):
    r=np.random.RandomState(seed); c=C(N,32); c.rect(0,0,N,32,'black',.12,.0)
    for layer,(tt,cnt) in enumerate(((.18,16),(.42,12))):
        for k in range(cnt):
            x=(k+.5)*N/cnt+r.uniform(-2,2); w=r.uniform(2,3.6)+layer*.8
            c.cap(x,-3,x+r.uniform(-1.5,1.5),29+layer*3,w*.8,w*1.2,'greywood',.02,tt,.3)
            if layer: 
                for s_ in(-1,1): c.cap(x,30,x+s_*4,33,1.4,.7,'greywood',.02,tt)
    a=c.a[...,:3]; f=fbm(N,seed,(8,16,32),(1,.8,.5))[0]
    can=canopy()
    for x in range(N): L=5+int(f[x]*9); a[:L,x]=can[:L,x]; a[L,x]=(4,5,9)
    return a
def face_plaster(seed,base=.34):
    f=fbm(N,seed); t=base+(f[:32]-.5)*.2-np.linspace(0,.15,32)[:,None]; a=ramp_img(t,'greywood',.4)
    a[0:3]=R['wood'][3]; a[3]=R['wood'][0]
    for x in range(0,N,32): a[3:,x:x+3]=R['wood'][2]; a[3:,x]=R['wood'][3]; a[3:,x+3]=R['wood'][0]
    a[24:26]=R['wood'][3]; a[26:]=ramp_img(np.full((6,N),.32)+((np.arange(N)%8==0)*-.2),'wood',.1); return a
def masks():
    a=np.zeros((80,256,4)); r=np.random.RandomState(5); yy,xx=(np.mgrid[0:16,0:16]+.5)/16
    win=np.clip(16*xx*(1-xx)*yy*(1-yy),0,1)**.5
    for v in range(5):
        for m in range(16):
            tl,tr,bl,br=[(m>>k)&1 for k in range(4)]
            g=tl*(1-xx)*(1-yy)+tr*xx*(1-yy)+bl*(1-xx)*yy+br*xx*yy
            n=fbm(16,v*31+m+3,(3,5,8),(1,.8,.6))-.5
            f=g+n*.42*win*(m not in(0,15))*(v<4); on=f>.5
            if v==4:
                hx,hy=xx>.5,yy>.5; f=np.where(hy,np.where(hx,br,bl),np.where(hx,tr,tl))*1.0; on=f>.5; f=np.where(on,1,0)
            if m==0:on[:]=0
            if m==15:on[:]=1
            q=a[v*16:v*16+16,m*16:m*16+16]; q[...,3]=on*255
            q[...,0]=np.clip((f-.5)*2.6,0,1)*255 if m!=15 else 255
            q[...,1]=np.clip((.5-f)*2.6,0,1)*255
    Image.fromarray(a.astype(np.uint8),'RGBA').save(OUT+'mask.png')
if __name__=='__main__':
    T={'grass':grass(),'dirt':dirt(),'cobble':cobble(),'plank':plank(),'flag':flag(),'mud':mud(),'ash':ash(),'sand':sand(),'carpet':carpet(),
       'crypt':flag(8,'ash',16,.3),'wet':flag(9,'sea',16,.3),'dgrass':grass(15,'moss',.25,280,.7),
       'top_brick':topfill(1,'stone'),'top_rock':topfill(2,'cold',.16),'top_bone':topfill(3,'ash',.14),'top_wet':topfill(4,'sea',.12),'top_tree':canopy(),'top_house':topfill(6,'black',.1)}
    for k,v in T.items(): save(v,k)
    F={'brick':face_brick(1,'stone',9),'rock':face_rock(2,'cold'),'bone':face_brick(3,'ash',0,16,8,.42),'wet':face_brick(4,'sea',12,16,8,.38),'tree':face_trunks(),'house':face_plaster(6),'town':face_brick(7,'cold',6,12 if 0 else 16,8,.42)}
    # Schädel in Beinhaus-Wand
    c=C(N,32)
    for x in range(8,N,32):
        c.ell(x+.5,13,4,4,'bone',.2,.75); c.rect(x-2,15,5,3,'bone',.55,.4); c.ps([(x-2,13),(x-1,13),(x+1,13),(x+2,13),(x-2,14),(x+2,14),(x,15)],'black',0); c.ps([(x-1,17),(x+1,17)],'black',.1)
    c.outline(); m=c.a[...,3]>0; F['bone'][m]=c.a[m,:3]
    for k,v in F.items(): save(v,'face_'+k)
    masks()
    # Kontaktbogen
    W=Image.new('RGB',(6*132,3*132+4*36+0),(40,0,40))
    for i,(k,v) in enumerate(T.items()): W.paste(Image.fromarray(np.clip(v,0,255).astype(np.uint8)),((i%6)*132,(i//6)*132))
    for i,(k,v) in enumerate(F.items()): W.paste(Image.fromarray(np.clip(v,0,255).astype(np.uint8)),((i%4)*132,3*132+(i//4)*36))
    W=W.resize((W.width*2,W.height*2),0); W.save('/tmp/tiles.png')
