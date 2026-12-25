"""Lo sviluppo: una soglia per ogni punto (0 compare subito, 1 per ultimo). Prima le tinte calde (lanterna, barca), poi il
disco chiaro (la «luna»), poi le sagome, poi il bambino, per ultimi la pupilla e i neri."""
import sys
sys.path.insert(0,'/tmp/claude-0/s/039842774802/scratchpad/racconto_foto')
from figure import *
from componi import g
def bl(a,r): return np.asarray(Image.fromarray((np.clip(a,0,1)*255).astype('uint8')).filter(ImageFilter.GaussianBlur(r)),float)/255
v=np.load(O+'comp_allora.npy'); img_c=g(v); img=g(np.load(O+'comp_senza.npy')); img0=img
y,x=np.mgrid[0:N,0:N].astype(float)
# maschere (nel gioco: dipinte a mano o prese dagli strati del render)
t=np.load(O+'t.npy')
u1,w1=pr(OBLO); ru=R_OBLO/FONDO/(2*K)*N
luna=np.clip((ru-np.hypot(x-u1,y-w1))/6,0,1)
pup=np.clip((ru*0.62-np.hypot(x-u1,y-w1))/10,0,1)
ub,wb=pr((0,0.80,4.2)); barca=((np.abs(x-512)/250)**2.4+(np.where(y<705,(705-y)/104.0,(y-705)/190.0))**2.0<1).astype(float); barca=bl(barca,9)
bam=((np.abs(x-512)/80)**2+((y-606)/92)**2<1).astype(float); bam=bl(bam,10)
gente=((np.abs(x-512)>262)&(y>480)).astype(float); gente=bl(gente,22)
lum=bl(img.mean(-1),5)
s=0.80-0.18*lum
s=s*(1-gente)+gente*(0.62-0.12*lum)
s=s*(1-luna)+luna*0.28
s=s*(1-barca)+barca*(0.13+0.05*(1-lum))
st=np.load(O+'strati.npy'); inter=bl(((st==1)|(st==2)|(st==3)).astype(float),3); s=s*(1-inter)+inter*0.70
s=s+0.05*(rumore((N,N),90,3)-0.5)+0.04*(rumore((N,N),22,5)-0.5)
def foto(k,seme=0):
    b=(bam/(1+np.exp(-(k-0.80-0.05*rumore((N,N),40,9))/0.022)))[...,None]
    img=img0*(1-b)+img_c*b
    m=1/(1+np.exp(-(k-s)/0.035))[...,None]
    lat=np.array([0.075,0.088,0.078])*(0.75+0.5*rumore((N,N),160,11)[...,None])+0.012*(rumore((N,N),3,12)[...,None]-0.5)
    # quello che e' appena comparso e' slavato e verdastro, poi prende corpo
    eta=np.clip((k-s)/0.30,0,1)[...,None]
    grig=img.mean(-1,keepdims=True); tinta=np.array([0.93,1.02,0.86])
    giov=bl(img.mean(-1),9)[...,None]*0.55*tinta+0.10
    # nella luna la pupilla non c'e' ancora: un disco chiaro
    base=img*eta+giov*(1-eta)
    disco=(luna*(1-1/(1+np.exp(-(k-0.86)/0.03))))[...,None]
    base=base*(1-disco)+np.array([0.80,0.76,0.74])*disco*(0.55+0.45*eta)
    out=lat*(1-m)+base*m
    r=np.hypot(x-512,y-512)/724; out=out*(1.05-0.42*r[...,None]**2)
    return np.clip(out+0.018*(np.random.default_rng(seme).random((N,N,1))-0.5),0,1)
def carta(a,consumo=1.0):
    W,H=int(N/0.896),int(N/0.738); c=np.ones((H,W,3))*np.array([0.80,0.77,0.69]); 
    sp=rumore((H,W),70,21)[...,None]; c*=0.86+0.2*sp; yy,xx=np.mgrid[0:H,0:W]
    e=np.minimum(np.minimum(xx,W-xx),np.minimum(yy,H-yy)); c*=(0.72+0.28*np.clip(e/60,0,1))[...,None]
    x0,y0=int(W*0.051),int(H*0.061); c[y0:y0+N,x0:x0+N]=a
    im=Image.fromarray((np.clip(c,0,1)*255).astype('uint8')); m=Image.new('L',(W,H),0); ImageDraw.Draw(m).rounded_rectangle((0,0,W-1,H-1),34,fill=255)
    return im,m,(x0,y0)
if __name__=='__main__':
    ks=[0.06,0.20,0.40,0.62,0.76,1.0]; w=520
    sh=Image.new('RGB',(3*w+16,2*(w+8)),(22,22,22))
    for i,kk in enumerate(ks):
        im=Image.fromarray((foto(kk,i)*255).astype('uint8')).resize((w,w),Image.LANCZOS); sh.paste(im,((i%3)*(w+8),(i//3)*(w+8)))
    sh.save(O+'foglio_sviluppo.jpg',quality=88)
    Image.fromarray((foto(1.0)*255).astype('uint8')).save(O+'foto_finita.png')
