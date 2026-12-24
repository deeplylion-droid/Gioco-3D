"""Bozza interna (non e' un asset): prova che la foto nera si legge prima come «barca sotto la luna» e poi come
«culla sotto l'occhio», e che la foto tenuta in mano combacia con la stanza vera.
Una stanza a scatola con raggi (numpy), una barca appesa (SDF), ritagli dei bambini gia' nel progetto."""
import sys, math
import numpy as np
from PIL import Image, ImageFilter, ImageDraw
S='/tmp/claude-0/s/039842774802/scratchpad/racconto_'
O='/tmp/claude-0/s/039842774802/scratchpad/racconto_foto/'
OCCHI=np.array([0.0,1.60,0.0])
SM=3.2; ALTO=2.75; FONDO=6.3           # la stanza dopo il portello, dal punto della foto (3,2 m dal portello)
OBLO=np.array([0.0,2.02,FONDO]); R_OBLO=0.62
BC=np.array([0.0,0.98,4.25]); BR=np.array([0.78,0.66,1.55])   # la barca: centro e raggi; bordo a y 0,88
BORDO=0.88
LANT=np.array([-0.62,0.16,2.35])

def ell(p,c,r):
    q=(p-c)/r; k0=np.linalg.norm(q,axis=-1); k1=np.linalg.norm(q/r,axis=-1)+1e-6
    return k0*(k0-1.0)/k1

def caps(p,a,b,r):
    pa=p-a; ba=b-a
    h=np.clip((pa@ba)/(ba@ba),0,1)[...,None]
    return np.linalg.norm(pa-ba*h,axis=-1)-r

def mappa(p):
    fuori=ell(p,BC,BR); dentro=ell(p,BC,BR-0.05)
    scafo=np.maximum(np.maximum(fuori,-dentro),p[...,1]-BORDO)
    orlo=np.abs(np.maximum(ell(p*np.array([1,0,1])+np.array([0,BORDO,0]),BC*np.array([1,0,1])+np.array([0,BORDO,0]),BR*1.0),0)) if False else None
    coperta=np.maximum(ell(p,BC+np.array([0,-0.02,0.0]),BR-0.055),p[...,1]-0.70-0.05*np.sin(p[...,0]*9)*np.sin(p[...,2]*5))
    cusc=ell(p,np.array([0,0.80,5.25]),np.array([0.38,0.13,0.24]))
    c1=np.minimum(caps(p,np.array([0,BORDO-0.03,2.86]),np.array([-1.35,ALTO,3.0]),0.014),caps(p,np.array([0,BORDO-0.03,2.86]),np.array([1.35,ALTO,3.0]),0.014))
    c2=np.minimum(caps(p,np.array([0,BORDO-0.03,5.64]),np.array([-1.35,ALTO,5.6]),0.014),caps(p,np.array([0,BORDO-0.03,5.64]),np.array([1.35,ALTO,5.6]),0.014))
    lant=np.minimum(np.linalg.norm((p-LANT)/np.array([1,1.5,1]),axis=-1)-0.075,caps(p,LANT+np.array([0,.13,0]),LANT+np.array([0,.22,0]),0.05))
    d=np.stack([scafo,coperta,cusc,np.minimum(c1,c2),lant],-1)
    i=np.argmin(d,-1)
    return np.take_along_axis(d,i[...,None],-1)[...,0], i

def marcia(o,d,tmax=9.0,passi=90):
    t=np.full(d.shape[:-1],0.25); m=np.full(d.shape[:-1],-1)
    vivo=np.ones(d.shape[:-1],bool)
    for _ in range(passi):
        if not vivo.any(): break
        p=o[vivo]+d[vivo]*t[vivo][:,None]
        dd,i=mappa(p)
        tt=t[vivo]+np.clip(dd,0.002,0.5)*0.9
        col=dd<0.004
        idx=np.argwhere(vivo)
        mm=m[vivo]; mm[col]=i[col]; m[vivo]=mm
        t[vivo]=np.where(col,t[vivo],tt)
        nuovo=vivo.copy(); nuovo[vivo]=~col&(tt<tmax); vivo=nuovo
    return t,m

def normale(p):
    e=0.004; n=np.zeros_like(p)
    for k in range(3):
        dv=np.zeros(3); dv[k]=e
        n[...,k]=mappa(p+dv)[0]-mappa(p-dv)[0]
    return n/(np.linalg.norm(n,axis=-1,keepdims=True)+1e-9)

def scatola(o,d):
    t=np.full(d.shape[:-1],1e9); w=np.full(d.shape[:-1],-1)
    for k,(ax,val) in enumerate([(1,0.0),(1,ALTO),(0,-SM),(0,SM),(2,FONDO)]):
        with np.errstate(divide='ignore',invalid='ignore'):
            tt=(val-o[...,ax])/d[...,ax]
        ok=(tt>1e-3)&(tt<t); t=np.where(ok,tt,t); w=np.where(ok,k,w)
    return t,w

def rumore(sh,s,seed):
    r=np.random.default_rng(seed); a=r.random((max(2,sh[0]//s+2),max(2,sh[1]//s+2)))
    return np.asarray(Image.fromarray((a*255).astype('uint8')).resize((sh[1],sh[0]),Image.BICUBIC),float)/255

def illumina(p,n,alb,pulita,forza_l=1.0,forza_o=1.0):
    out=np.zeros_like(alb)
    for pos,col,en in ((LANT+np.array([0.05,0.1,-0.05]),np.array([1.0,0.62,0.26]),1.25*forza_l),(OBLO-np.array([0,0.05,0.35]),np.array([1.0,0.36,0.66]),1.35*forza_o),
                       (np.array([0.0,2.3,0.4]),np.array([0.75,0.82,1.0]),0.10 if pulita else 0.03)):
        l=pos-p; r=np.linalg.norm(l,axis=-1,keepdims=True); l=l/r
        out+=alb*col*en*np.clip((n*l).sum(-1,keepdims=True),0,1)/(0.35+r*r)
    return out+alb*np.array([0.02,0.022,0.03])

OCCHIO=Image.open(S+'occhio_grande_1_ciclo.jpg').convert('RGB').crop((662-88,384-88,662+88,384+88)).resize((512,512),Image.LANCZOS)
OCCHIO=np.asarray(OCCHIO,float)/255

def colore(o,d,pulita,riflesso=True):
    tb,m=marcia(o,d); ts,w=scatola(o,d)
    obj=(m>=0)&(tb<ts); t=np.where(obj,tb,ts)
    p=o+d*t[...,None]; n=np.zeros_like(p); alb=np.zeros_like(p)
    # muri
    N=[(0,1,0),(0,-1,0),(1,0,0),(-1,0,0),(0,0,-1)]
    for k in range(5): n[w==k]=N[k]
    a=np.where(((w==2)|(w==3))[...,None],p[...,[2,1]],p[...,[0,2]]); a=np.where((w==4)[...,None],p[...,[0,1]],a)
    pas=np.where((w==0),0.6,0.11); g=np.abs((a/pas[...,None])%1-0.5)
    fuga=(g.max(-1)>0.46)
    cella=np.floor(a/pas[...,None]); h=np.sin(cella[...,0]*12.9+cella[...,1]*78.2)*43758.5; h=h-np.floor(h)
    base=np.where((w==0)[...,None],np.array([0.40,0.38,0.35]),np.array([0.16,0.42,0.46]))
    alb=base*(0.75+0.4*h[...,None]); alb[fuga]*=0.45
    if not pulita: alb=alb*(0.55+0.5*(np.sin(p[...,0:1]*3.1+p[...,1:2]*2.2)*0.5+0.5))
    # oggetti
    if obj.any():
        po=p[obj]; no=normale(po); n[obj]=no
        c=np.array([[1.0,0.33,0.05],[0.10,0.16,0.42],[0.9,0.87,0.78],[0.62,0.52,0.36],[0.2,0.2,0.2]])[m[obj]]
        co=m[obj]==1
        st=(np.abs((po[:,0]*5)%1-0.5)+np.abs((po[:,2]*5)%1-0.5))<0.16
        c[co&st]=[0.85,0.84,0.7]
        fascia=(m[obj]==0)&(po[:,1]>BORDO-0.07); c[fascia]=[0.92,0.88,0.80]; corsi=(m[obj]==0)&(np.abs(((BORDO-po[:,1])/0.13)%1-0.5)>0.44)&~fascia; c[corsi]*=0.45
        alb[obj]=c
    col=illumina(p,n,alb,pulita)
    lam=obj&(m==4); col[lam]=np.array([1.0,0.80,0.42])*2.2
    # l'oblo'
    q=(p-OBLO)[...,:2]; rr=np.linalg.norm(q,axis=-1); ob=(w==4)&~obj&(rr<R_OBLO)
    if ob.any():
        u=np.clip(((q[ob][:,0]/R_OBLO*0.5+0.5)*511).astype(int),0,511); v=np.clip(((0.5-q[ob][:,1]/R_OBLO*0.5)*511).astype(int),0,511)
        e=OCCHIO[v,u]; col[ob]=e*np.array([1.35,0.98,1.18])*0.95+np.array([0.10,0.02,0.06])
    an=(w==4)&~obj&(rr>=R_OBLO)&(rr<R_OBLO+0.10); col[an]=np.array([0.55,0.34,0.15])*(0.35+0.5*(q[an][:,1:2]>0))
    # pavimento bagnato: un riflesso
    if riflesso:
        f=(w==0)&~obj
        if f.any():
            d2=d[f]*np.array([1,-1,1]); o2=p[f]+np.array([0,0.002,0])
            d2=d2+np.stack([np.sin(p[f][:,2]*23)*0.012,np.zeros(f.sum()),np.sin(p[f][:,0]*19)*0.012],-1); d2/=np.linalg.norm(d2,axis=-1,keepdims=True)
            cr,_,_=colore(o2[:,None,:],d2[:,None,:],pulita,False)
            fr=0.10+0.75*(1-np.clip(-d[f][:,1:2],0,1))**3
            col[f]=col[f]*(1-fr)+cr[:,0,:]*fr
    return col,t,obj

def raggi(n,campo,quadro=1.0,su=0.0):
    k=math.tan(math.radians(campo/2))
    y,x=np.mgrid[0:n,0:int(n*quadro)]
    u=((x+0.5)/n-quadro/2)*2*k; v=(0.5-(y+0.5)/n)*2*k
    d=np.stack([u,v+su,np.ones_like(u)],-1); d/=np.linalg.norm(d,axis=-1,keepdims=True)
    return np.broadcast_to(OCCHI,d.shape).copy(),d

def ritaglio(im,sfondo,soglia=38,dim=True):
    a=np.asarray(im.convert('RGB'),float)
    dd=np.linalg.norm(a-np.array(sfondo),axis=-1); m=np.clip((dd-soglia)/18,0,1)*255
    im=im.convert('RGBA'); im.putalpha(Image.fromarray(m.astype('uint8')).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1)))
    return im
