"""Verpackt den Web-Export für die private Vorschau (Engine in Teile < 20 MB)."""
import os,json,shutil,glob
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); S=R+'/build/web/'; O=R+'/build/page/'
shutil.rmtree(O,ignore_errors=True); os.makedirs(O); T={}; Z={}
import zlib,base64
summe=0
for n in('index.wasm','index.pck'):
    d=open(S+n,'rb').read(); Z[n]=len(d); T[n]=[]; c=zlib.compressobj(9,zlib.DEFLATED,-15); d=c.compress(d)+c.flush()
    for i in range(0,len(d),6_000_000):
        q='%s_%d.txt'%(n.replace('.','_'),i//6_000_000); e=base64.b64encode(d[i:i+6_000_000]); summe+=len(e); open(O+q,'wb').write(e); T[n].append(q)
for n in('index.js','index.audio.worklet.js','index.audio.position.worklet.js'): shutil.copy(S+n,O+n)
h=open(R+'/web/index.html').read().replace('__KOPF__','<link rel="icon" href="data:,">').replace('__TEILE__',json.dumps(T)).replace('__GROESSE__',json.dumps(Z)).replace('__SUMME__',str(summe)); open(O+'index.html','w').write(h)
if os.path.exists(R+'/web/poster.png'): shutil.copy(R+'/web/poster.png',O)
print({f:os.path.getsize(O+f) for f in sorted(os.listdir(O))})
