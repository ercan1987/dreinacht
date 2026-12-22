"""Eigene Pixelschrift „Dreinacht Text“: 5x7-Raster, proportional, mit deutschen Sonderzeichen."""
import os
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
T='''! 5F
" 07 00 07
# 14 7F 14 7F 14
% 23 13 08 64 62
& 36 49 56 20 50
' 07
( 1C 22 41
) 41 22 1C
* 2A 1C 1C 2A
+ 08 08 3E 08 08
, 80 60
- 08 08 08
. 40
/ 60 18 06 01
0 3E 41 41 41 3E
1 42 7F 40
2 62 51 49 49 46
3 22 41 49 49 36
4 18 14 12 7F 10
5 27 45 45 45 39
6 3C 4A 49 49 30
7 01 71 09 05 03
8 36 49 49 49 36
9 06 49 49 29 1E
: 24
; 80 64
< 08 14 22
= 14 14 14 14
> 22 14 08
? 02 01 59 09 06
A 7E 11 11 11 7E
B 7F 49 49 49 36
C 3E 41 41 41 22
D 7F 41 41 41 3E
E 7F 49 49 41
F 7F 09 09 01
G 3E 41 49 49 3A
H 7F 08 08 08 7F
I 41 7F 41
J 20 40 40 3F
K 7F 08 14 22 41
L 7F 40 40 40
M 7F 02 0C 02 7F
N 7F 04 08 10 7F
O 3E 41 41 41 3E
P 7F 09 09 09 06
Q 3E 41 51 21 5E
R 7F 09 19 29 46
S 26 49 49 49 32
T 01 01 7F 01 01
U 3F 40 40 40 3F
V 1F 20 40 20 1F
W 3F 40 38 40 3F
X 63 14 08 14 63
Y 03 04 78 04 03
Z 61 51 49 45 43
[ 7F 41
] 41 7F
_ 80 80 80 80
a 20 54 54 54 78
b 7F 44 44 44 38
c 38 44 44 28
d 38 44 44 44 7F
e 38 54 54 54 18
f 04 7E 05 01
g 18 A4 A4 A4 7C
h 7F 04 04 04 78
i 7D
j 80 80 7D
k 7F 10 28 44
l 3F 40
m 7C 04 78 04 78
n 7C 04 04 04 78
o 38 44 44 44 38
p FC 24 24 24 18
q 18 24 24 24 FC
r 7C 08 04 04
s 48 54 54 54 24
t 04 3F 44 40
u 3C 40 40 40 7C
v 1C 20 40 20 1C
w 3C 40 30 40 3C
x 44 28 10 28 44
y 1C A0 A0 A0 7C
z 44 64 54 4C 44
| 7F
~ 08 04 08 10 08
„ 80 60 80 60
“ 02 01 02 01
” 01 02 01 02
– 08 08 08 08 08
… 40 00 40 00 40
· 08
’ 02 01
ß 7E 01 49 4E 30
ä 20 55 54 55 78
ö 38 45 44 45 38
ü 3C 41 40 41 7C'''
G={}
for l in T.split('\n'):
    ch,*c=l.split(' '); G[ch]=[int(x,16)<<2 for x in c]
for a,b in(('Ä','A'),('Ö','O'),('Ü','U')): q=list(G[b]); q[1]|=1; q[3]|=1; G[a]=q
G['ß']=[0x7E<<2,1<<2,0x49<<2,0x4E<<2,0x30<<2]
U=100; gl={'.notdef':TTGlyphPen(None).glyph()}; mt={'.notdef':(500,0)}; cm={}; order=['.notdef']
def add(n,ch,cols):
    p=TTGlyphPen(None)
    for x,c in enumerate(cols):
        y=0
        while y<11:
            if c>>y&1:
                y1=y
                while c>>y1&1: y1+=1
                t=(9-y)*U; b=(9-y1)*U; p.moveTo((x*U,b)); p.lineTo((x*U,t)); p.lineTo((x*U+U,t)); p.lineTo((x*U+U,b)); p.closePath(); y=y1
            else: y+=1
    gl[n]=p.glyph(); mt[n]=((len(cols)+1)*U,0); cm[ord(ch)]=n; order.append(n)
add('space',' ',[0,0]); cm[0xa0]='space'
for i,(ch,c) in enumerate(G.items()): add('g%d'%i,ch,c)
f=FontBuilder(10*U,isTTF=True); f.setupGlyphOrder(order); f.setupCharacterMap(cm); f.setupGlyf(gl); f.setupHorizontalMetrics(mt); f.setupHorizontalHeader(ascent=9*U,descent=-2*U); f.setupNameTable(dict(familyName='Dreinacht Text',styleName='Regular')); f.setupOS2(sTypoAscender=9*U,sTypoDescender=-2*U,usWinAscent=9*U,usWinDescent=2*U); f.setupPost()
f.save(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/assets/fonts/text.ttf'))
