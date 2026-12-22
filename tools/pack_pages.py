"""Legt den Web-Export spielfertig in docs/ ab (GitHub Pages)."""
import os,json,shutil
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); S=R+'/build/web/'; O=R+'/docs/'
shutil.rmtree(O,ignore_errors=True); os.makedirs(O)
for n in('index.js','index.wasm','index.pck','index.audio.worklet.js','index.audio.position.worklet.js'): shutil.copy(S+n,O+n)
shutil.copy(R+'/web/poster.png',O); shutil.copy(R+'/godot/icon.png',O+'icon.png'); open(O+'.nojekyll','w').close()
U='https://ercan1987.github.io/dreinacht/'
K=f'''<link rel="icon" type="image/png" href="icon.png">
<link rel="apple-touch-icon" href="icon.png">
<link rel="manifest" href="manifest.webmanifest">
<meta name="theme-color" content="#04050a">
<meta name="description" content="Düsteres 2D-Action-Adventure im Browser: drei Tage, drei Glocken, eine schwarze Flut.">
<meta property="og:title" content="Dreinacht">
<meta property="og:description" content="Drei Tage. Drei Glocken. Eine Flut. Direkt im Browser spielen.">
<meta property="og:image" content="{U}poster.png">
<meta property="og:url" content="{U}">'''
Z={n:os.path.getsize(S+n) for n in('index.wasm','index.pck')}
h=open(R+'/web/index.html').read().replace('__KOPF__',K).replace('__TEILE__','{}').replace('__GROESSE__',json.dumps(Z)).replace('__SUMME__',str(sum(Z.values())))
open(O+'index.html','w').write(h)
json.dump(dict(name='Dreinacht',short_name='Dreinacht',start_url='./',display='fullscreen',orientation='landscape',background_color='#04050a',theme_color='#04050a',icons=[dict(src='icon.png',sizes='256x256',type='image/png')]),open(O+'manifest.webmanifest','w'))
print(sorted(os.listdir(O)))
