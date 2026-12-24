import sys
from PIL import Image, ImageDraw
# monta.py uscita larghezza_cella colonne file:etichetta ...
out,W,C=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); L=[a.split(':',1) for a in sys.argv[4:]]
ims=[Image.open(f'fuori/{p}.png').convert('RGB') for p,_ in L]
H=int(W*ims[0].size[1]/ims[0].size[0]); R=(len(L)+C-1)//C
f=Image.new('RGB',(W*C,H*R)); d=ImageDraw.Draw(f)
for i,(im,(p,e)) in enumerate(zip(ims,L)):
    x,y=(i%C)*W,(i//C)*H; f.paste(im.resize((W,H),Image.LANCZOS),(x,y)); d.text((x+8,y+6),e,fill=(255,255,0))
f.save('fuori/'+out,quality=88)
