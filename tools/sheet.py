import glob,sys
from PIL import Image
fs=sorted(sum((glob.glob('/tmp/shots/'+p+'.png') for p in sys.argv[2:]),[])); a=Image.open(fs[0]); n=int(sys.argv[1])
import math; r=math.ceil(len(fs)/2); W=Image.new('RGB',(a.width*2+3,(a.height+3)*r))
for i,f in enumerate(fs): W.paste(Image.open(f).convert('RGB'),((i%2)*(a.width+3),(i//2)*(a.height+3)))
W.resize((W.width*2,W.height*2),0).save('/tmp/s%d.png'%n)
