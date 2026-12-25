import sys, math
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/racconto_foto')
from scena import *
N=1024; CAMPO=44.7; SU=-0.045; K=math.tan(math.radians(CAMPO/2))
def pr(p):
    q=np.array(p,float)-OCCHI; u=q[0]/q[2]; v=q[1]/q[2]-SU
    return ((u/(2*K)+0.5)*N,(0.5-v/(2*K))*N)
def scala(z): return N/(z*2*K)          # pixel per metro
def togli_blu(im):
    a=np.asarray(im.convert('RGB'),float); r,g,b=a[...,0],a[...,1],a[...,2]
    y=np.linspace(0,1,a.shape[0])[:,None]
    sf=np.array([150,196,226]); d=np.linalg.norm(a-sf,axis=-1)
    m=np.clip((d-34)/14,0,1)
    m=np.where((b>g)&(g>r)&(b-r>38)&(r>95)&(b>165),np.minimum(m,np.clip((d-46)/12,0,1)),m)
    al=(m*255).astype('uint8'); im=im.convert('RGBA'); im.putalpha(Image.fromarray(al).filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1.2))); return im
def togli_grigio(im):
    a=np.asarray(im.convert('RGB'),float); s=a.max(-1)-a.min(-1); l=a.mean(-1)
    y=np.linspace(0,1,a.shape[0])[:,None]
    m=((s>16)|(l>214)|(l<78)); al=(m*255).astype('uint8')
    im=im.convert('RGBA'); im.putalpha(Image.fromarray(al).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(7)).filter(ImageFilter.GaussianBlur(1.2))); return im
c97=Image.open(S+'cast_1997.jpg'); cd=Image.open(S+'cast_dopo.jpg')
box={'treccia':(12,14,240,640),'ape':(224,76,408,640),'berretto':(396,100,592,640),'aquilone':(566,62,758,640),'squalo':(736,100,948,640),'fiocco':(930,126,1112,640)}
FIG={n:togli_blu(c97.crop(b)) for n,b in box.items()}
cub=Image.open(S+'cubo_travestito_studio.jpg'); agn=Image.open(S+'agnello_travestito_studio.jpg')
FIG['cubo']=togli_grigio(cub.crop((90,20,390,620))); FIG['agnello']=togli_grigio(agn.crop((60,20,420,620)))
# la bambina col cappello d'agnello (come nella P9): dal gruppo cresciuto, muro scuro -> ritaglio a mano
b=cd.crop((1340,180,1504,840)); mm=Image.new('L',b.size,0); dr=ImageDraw.Draw(mm)
dr.polygon([(8,60),(30,20),(70,6),(110,18),(156,64),(150,90),(120,95),(128,120),(162,140),(180,215),(160,262),(150,268),(152,350),(146,390),(140,640),(30,640),(28,390),(22,340),(20,262),(0,240),(0,210),(14,150),(48,120),(34,90),(6,90)],fill=255)
b=b.convert('RGBA'); b.putalpha(mm.filter(ImageFilter.GaussianBlur(1.5))); FIG['agnellino97']=b
# il piu' piccolo coi braccioli, seduto nella barca (dalla P3)
p3=Image.open(S+'P03.jpg'); b=p3.crop((300,580,560,850)); mm=Image.new('L',b.size,0); dr=ImageDraw.Draw(mm)
dr.ellipse((92,12,190,124),fill=255); dr.polygon([(118,110),(166,110),(196,128),(250,160),(250,218),(206,232),(206,270),(74,270),(74,240),(10,236),(10,170),(64,150),(84,126)],fill=255)
b=b.convert('RGBA'); b.putalpha(mm.filter(ImageFilter.GaussianBlur(1.5))); FIG['balena']=b
# le quattro maschere di adesso: il corpo in muta del cubo e una testa
corpo=FIG['cubo'].crop((0,205,300,600))
def masch(tipo):
    im=Image.new('RGBA',(300,600),(0,0,0,0)); im.alpha_composite(corpo,(0,205)); d=ImageDraw.Draw(im)
    if tipo=='secchiello':
        d.polygon([(80,40),(214,40),(236,214),(58,214)],fill=(196,34,26,255)); d.ellipse((58,190,236,236),fill=(150,20,16,255)); d.ellipse((80,26,214,56),fill=(222,60,44,255)); d.ellipse((108,112,130,140),fill=(20,10,10,255)); d.ellipse((162,112,184,140),fill=(20,10,10,255))
    if tipo=='coccodrillo':
        d.ellipse((70,50,230,230),fill=(58,138,58,255)); d.ellipse((96,140,206,250),fill=(74,160,72,255)); d.ellipse((92,40,138,86),fill=(236,230,200,255)); d.ellipse((164,40,210,86),fill=(236,230,200,255)); d.ellipse((110,56,126,76),fill=(16,16,16,255)); d.ellipse((180,56,196,76),fill=(16,16,16,255))
    if tipo=='ombrello':
        d.pieslice((20,20,280,300),180,360,fill=(150,86,196,220)); d.ellipse((96,120,204,238),fill=(40,30,56,255)); d.ellipse((106,140,194,196),fill=(120,190,210,255))
        for x in range(30,280,28): d.line([(x,158),(x+6,330)],fill=(190,110,220,200),width=6)
    if tipo=='delfino':
        d.ellipse((66,40,234,236),fill=(66,112,176,255)); d.ellipse((104,150,196,250),fill=(196,210,220,255)); d.ellipse((84,98,140,146),fill=(20,20,24,255)); d.ellipse((160,98,216,146),fill=(20,20,24,255)); d.line([(70,120),(230,120)],fill=(20,20,24,255),width=8)
    return im
for k in ('secchiello','coccodrillo','ombrello','delfino'): FIG[k]=masch(k)
ALT={'treccia':1.44,'ape':1.32,'berretto':1.27,'aquilone':1.30,'squalo':1.27,'fiocco':1.22,'agnellino97':1.16,'cubo':1.24,'agnello':1.12,'secchiello':1.27,'coccodrillo':1.27,'ombrello':1.32,'delfino':1.30}
def luce(im,x,z,lato,taglio=False):
    a=np.asarray(im,float).copy(); h,w=a.shape[:2]
    yy=np.linspace(0,1,h)[:,None]; xx=np.linspace(0,1,w)[None,:]
    interno=xx if lato<0 else 1-xx          # verso la barca
    d=max(0.6,math.hypot(x-LANT[0],z-LANT[2]))
    calda=np.array([1.0,0.62,0.30])*(1.15/(0.5+d*d*0.55)); rosa=np.array([1.0,0.40,0.68])*(1.1/(0.6+(FONDO-z)**2*0.35))
    a[...,:3]*= (calda*(0.35+0.65*yy[...,None])*(0.45+0.55*interno[...,None]) + rosa*(1-yy[...,None]*0.6)*(0.3+0.7*interno[...,None]) + 0.035)
    a[...,3]*=np.clip((1.0-yy)*(1.0/(0.42 if taglio else 0.12)),0,1)
    return a
def metti(base,nome,x,z,y0=0.0,alt=None,specchio=False,taglia_t=None):
    im=FIG[nome]; bb=im.getchannel('A').point(lambda v:255 if v>60 else 0).getbbox(); im=im.crop(bb)
    if specchio: im=im.transpose(Image.FLIP_LEFT_RIGHT)
    H=(alt or ALT[nome])*(0.84 if nome in box else 1.0)*scala(z); y0=y0+(0.16*ALT[nome] if nome in box else 0.0); W=im.width*H/im.height
    im=im.resize((max(2,int(W)),max(2,int(H))),Image.LANCZOS)
    tg=nome in box; a=luce(im,x,z,-1 if x<0 else 1,tg)
    u,v=pr((x,y0,z)); X=int(u-W/2); Y=int(v-H)
    h,w=a.shape[:2]; xs=slice(max(0,X),min(N,X+w)); ys=slice(max(0,Y),min(N,Y+h))
    if xs.start>=xs.stop or ys.start>=ys.stop: return
    pa=a[ys.start-Y:ys.stop-Y, xs.start-X:xs.stop-X]; al=pa[...,3:4]/255
    if taglia_t is not None: al=al*(taglia_t[ys,xs][...,None]>z-0.02)
    base[ys,xs]=base[ys,xs]*(1-al)+ (pa[...,:3]/255)*al*1.0
def ombre(v,forza=1.0):
    # il buio: meno luce lontano dalla lanterna e dal vetro
    y,x=np.mgrid[0:N,0:N]; u0,v0=pr(LANT); u1,v1=pr(OBLO)
    g=1.15*np.exp(-(((x-u0)/360)**2+((y-v0)/300)**2))+0.95*np.exp(-(((x-u1)/250)**2+((y-v1)/250)**2))+0.35*np.exp(-(((x-512)/330)**2+((y-700)/230)**2))
    return v*np.clip(g*forza+0.05,0,1.25)[...,None]
