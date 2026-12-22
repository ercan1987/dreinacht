"""Kleine Pixel-Zeichenbibliothek: Farbrampen, geformte Körper mit Licht von oben links, Umrisse."""
import numpy as np
from PIL import Image
def _h(s): return np.array([[int(c[i:i+2],16) for i in (0,2,4)] for c in s.split()],float)
R={
'stone':_h('0b0d14 1a1f2b 2c3442 454f5c 6b7478 9aa09a'),
'cold':_h('080b14 131a2a 212d42 35465e 566b80 8da0a8'),
'grass':_h('0b1113 14201f 212f2a 34422f 525d3b 7b7f50'),
'dirt':_h('110c10 221a1c 382a28 544036 775d47 a08363'),
'wood':_h('130b0e 28171a 432721 643c2c 8a5b3c b68858'),
'greywood':_h('0f0d12 211e24 383338 57504e 7d746a a89d88'),
'bone':_h('2b2428 51464a 83766c b5a78e ddd0b0 f5ecd2'),
'blood':_h('18060c 380c15 62141d 922a28 c2523c e88c5e'),
'blue':_h('090b17 141b32 233050 384b72 5a7598 92adbd'),
'ember':_h('3a120a 7a2a0e c25a16 f09a2c ffd468 fff4c0'),
'green':_h('07130f 10281d 1c472f 387344 6fa558 bad78a'),
'violet':_h('0d0815 1e122f 382050 5a3976 88629e bf9cc4'),
'water':_h('03050a 060b14 0b1522 122334 1d384a 3a626e'),
'skin':_h('2a161a 583132 8c584a bb886b deb491 f3d9b8'),
'pale':_h('1c1e2a 3a4150 68727c 98a3a4 c6cec4 f0f2e2'),
'metal':_h('0d0f15 21252e 3c424e 646b75 98a0a4 d8dcd6'),
'black':_h('05060a 0b0d14 141722 20253a 323a54 525e78'),
'gold':_h('24120c 4e2a14 86501c bd8428 e6bc50 fcecA0'.lower()),
'moss':_h('0a1210 142019 213326 354a2f 55683c 808c54'),
'ash':_h('121116 232228 39373d 555257 7b7675 a8a299'),
'flesh':_h('1a0a10 3c1620 6a2a34 9a4a4a c47a6a e8b49a'),
'sea':_h('050d12 0b1d25 13333c 215258 3f7f7c 7fb8a8'),
}
B4=(np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])+.5)/16
class C:
    def __init__(s,w,h):
        s.w,s.h=w,h; s.a=np.zeros((h,w,4)); s.Y,s.X=np.mgrid[0:h,0:w]+0.5
    def _put(s,m,ramp,t,dith=.35,al=255):
        r=R[ramp] if isinstance(ramp,str) else ramp
        n=len(r)-1
        b=(np.tile(B4,(s.h//4+1,s.w//4+1))[:s.h,:s.w]-.5)*dith
        i=np.clip(np.floor(np.clip(t,0,.999)*n+.5+b),0,n).astype(int)
        s.a[m,:3]=r[i][m]; s.a[m,3]=al
        return s
    def ell(s,cx,cy,rx,ry,ramp,lo=.12,hi=.85,lx=-.45,ly=-.7,dith=.3,al=255,clip=None):
        dx=(s.X-cx)/rx; dy=(s.Y-cy)/ry; d=dx*dx+dy*dy; m=d<=1
        if clip is not None: m&=clip
        z=np.sqrt(np.clip(1-d,0,1)); l=(dx*lx+dy*ly+z*.6)/1.03
        s._put(m,ramp,lo+(hi-lo)*np.clip(l*.62+.38,0,1),dith,al); return m
    def cap(s,x0,y0,x1,y1,r0,r1,ramp,lo=.12,hi=.8,dith=.25,al=255):
        vx,vy=x1-x0,y1-y0; L=max(1e-6,vx*vx+vy*vy)
        t=np.clip(((s.X-x0)*vx+(s.Y-y0)*vy)/L,0,1); px=s.X-x0-t*vx; py=s.Y-y0-t*vy
        r=r0+(r1-r0)*t; d=np.hypot(px,py); m=d<=r
        l=(-.55*px-.6*py)/np.maximum(r,.1)
        s._put(m,ramp,lo+(hi-lo)*np.clip(l*.5+.5,0,1),dith,al); return m
    def pmask(s,pts):
        m=np.zeros((s.h,s.w),bool); n=len(pts)
        for i in range(n):
            x0,y0=pts[i]; x1,y1=pts[(i+1)%n]
            if y0==y1: continue
            c=((y0>s.Y)!=(y1>s.Y))&(s.X<(x1-x0)*(s.Y-y0)/(y1-y0)+x0); m^=c
        return m
    def poly(s,pts,ramp,t0=.6,t1=.3,ax=(0,1),dith=.3,al=255,noise=0,seed=0):
        """Fläche mit linearem Verlauf t0->t1 entlang ax"""
        m=s.pmask(pts); q=s.X*ax[0]+s.Y*ax[1]
        if not m.any(): return m
        a,b=q[m].min(),q[m].max(); t=t0+(t1-t0)*(q-a)/max(1e-6,b-a)
        if noise: t=t+(np.random.RandomState(seed).rand(s.h,s.w)-.5)*noise
        s._put(m,ramp,t,dith,al); return m
    def rect(s,x,y,w,h,ramp,t0=.5,t1=None,ax=(0,1),**k):
        return s.poly([(x,y),(x+w,y),(x+w,y+h),(x,y+h)],ramp,t0,t0 if t1 is None else t1,ax,**k)
    def p(s,x,y,ramp,t,al=255):
        x,y=int(x),int(y)
        if 0<=x<s.w and 0<=y<s.h:
            r=R[ramp] if isinstance(ramp,str) else ramp
            s.a[y,x,:3]=r[int(round(t*(len(r)-1)))] ; s.a[y,x,3]=al
    def ps(s,pts,ramp,t):
        for x,y in pts: s.p(x,y,ramp,t)
    def line(s,x0,y0,x1,y1,ramp,t):
        n=int(max(abs(x1-x0),abs(y1-y0)))+1
        for i in range(n):
            f=i/max(1,n-1); s.p(np.floor(x0+(x1-x0)*f+.5),np.floor(y0+(y1-y0)*f+.5),ramp,t)
    def shade(s,m,f):
        s.a[m,:3]*=f
    def outline(s,col=(6,6,12),sel=True,diag=False):
        o=s.a[...,3]>0; e=np.zeros_like(o)
        for dx,dy in ((1,0),(-1,0),(0,1),(0,-1))+(((1,1),(-1,1),(1,-1),(-1,-1)) if diag else ()):
            q=np.zeros_like(o)
            q[max(0,dy):s.h+min(0,dy),max(0,dx):s.w+min(0,dx)]=o[max(0,-dy):s.h+min(0,-dy),max(0,-dx):s.w+min(0,-dx)]
            e|=q
        e&=~o; s.a[e,:3]=col; s.a[e,3]=255; return s
    def blit(s,o,x,y,flip=False):
        a=o.a[:,::-1] if flip else o.a
        x,y=int(round(x)),int(round(y))
        x0,y0=max(0,x),max(0,y); x1,y1=min(s.w,x+o.w),min(s.h,y+o.h)
        if x1<=x0 or y1<=y0: return s
        q=a[y0-y:y1-y,x0-x:x1-x]; al=q[...,3:]/255
        d=s.a[y0:y1,x0:x1]; na=al+(d[...,3:]/255)*(1-al)
        d[...,:3]=np.where(na>0,(q[...,:3]*al+d[...,:3]*(d[...,3:]/255)*(1-al))/np.maximum(na,1e-6),0); d[...,3:]=na*255
        return s
    def flip(s):
        c=C(s.w,s.h); c.a=s.a[:,::-1].copy(); return c
    def img(s): return Image.fromarray(np.clip(s.a,0,255).astype(np.uint8),'RGBA')
def fbm(n,seed,cells=(4,8,16,32),amps=(1,.6,.4,.25)):
    """nahtloses Rauschen n x n in 0..1"""
    r=np.random.RandomState(seed); out=np.zeros((n,n)); yy,xx=np.mgrid[0:n,0:n]/n
    for c,a in zip(cells,amps):
        g=r.rand(c,c); x=xx*c; y=yy*c; xi=x.astype(int); yi=y.astype(int); fx=x-xi; fy=y-yi
        fx=fx*fx*(3-2*fx); fy=fy*fy*(3-2*fy)
        q=lambda i,j:g[(yi+j)%c,(xi+i)%c]
        out+=a*((q(0,0)*(1-fx)+q(1,0)*fx)*(1-fy)+(q(0,1)*(1-fx)+q(1,1)*fx)*fy)
    out-=out.min(); return out/out.max()
def ramp_img(t,ramp,dith=.6):
    r=R[ramp]; n=len(r)-1; h,w=t.shape
    b=(np.tile(B4,(h//4+1,w//4+1))[:h,:w]-.5)*dith
    return r[np.clip(np.floor(np.clip(t,0,.999)*n+.5+b),0,n).astype(int)]
