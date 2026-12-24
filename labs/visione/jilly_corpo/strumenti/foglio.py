import sys
from PIL import Image, ImageDraw
D='/tmp/claude-0/s/039842774802/scratchpad/jilly_corpo/prova/out/'
out=sys.argv[1]; cols=int(sys.argv[2]); w=int(sys.argv[3]); nomi=sys.argv[4:]
ims=[]
for n in nomi:
    im=Image.open(D+n+'.png').convert('RGB'); im=im.resize((w,int(im.height*w/im.width)),Image.LANCZOS); d=ImageDraw.Draw(im); d.rectangle((0,0,7*len(n)+6,13),fill=(0,0,0)); d.text((3,1),n,fill=(255,255,0)); ims.append(im)
h=max(i.height for i in ims); r=(len(ims)+cols-1)//cols
s=Image.new('RGB',(w*cols,h*r))
for i,im in enumerate(ims): s.paste(im,((i%cols)*w,(i//cols)*h))
s.save(D+out,quality=90); print(out,s.size)
