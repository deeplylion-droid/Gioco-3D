import numpy as np
from PIL import Image
W,H=800,450
def frac(x): return x-np.floor(x)
def h21(x,y): return frac(np.sin(x*127.1+y*311.7)*43758.5453)
def vn(x,y):
    ix,iy=np.floor(x),np.floor(y); fx,fy=x-ix,y-iy; ux=fx*fx*(3-2*fx); uy=fy*fy*(3-2*fy)
    a=h21(ix,iy)*(1-ux)+h21(ix+1,iy)*ux; b=h21(ix,iy+1)*(1-ux)+h21(ix+1,iy+1)*ux
    return a*(1-uy)+b*uy
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mix(a,b,t): return a*(1-t[...,None])+b*t[...,None]
V=lambda *a: np.array(a,float)
NAVE=None   # (centro u, mezza larghezza, quota del fondo): la nave fa ombra al mare
def mare_fondo(d,ox,oz,t,lampo,oy=1.6):
    su=d[...,1]
    c=mix(V(.00010,.00034,.00080),V(.00050,.0030,.0048),ss(-.60,.12,su)); c=mix(c,V(.0016,.0105,.0140),ss(.02,.80,su))
    s2=np.maximum(su,.04); px=ox+d[...,0]/s2*20; pz=oz+d[...,2]/s2*20
    inc=vn(px*.22+t*.35,pz*.22+t*.2)*.6+vn(px*.55-t*.5,pz*.55-t*.3)*.4
    inc=ss(.45,.80,inc)*ss(.04,.45,su)
    c=c+V(.0014,.0085,.0108)*inc[...,None]
    l=lampo*V(.034,.085,.105)*(.10+.55*ss(-.35,.85,su)+1.1*inc)[...,None]
    c=c+l
    if NAVE is not None:
        cu,mz,q=NAVE; k=np.maximum((q-oy)/s2,0); u=ox+d[...,0]*k; dentro=ss(mz+9,mz-5,np.abs(u-cu))*ss(.02,.16,su)
        c=c*(1-.93*dentro)[...,None]
    return c
def vela(col,dist,d,ox,oz,t,lampo,dens=1.0):
    ass=np.exp(-dist[...,None]*V(.115,.045,.035)*dens); k=1-np.exp(-dist*.040*dens)
    return mix(col*ass,mare_fondo(d,ox,oz,t,lampo),k)
def agx(c,esp=1.4,contr=1.15):
    c=np.maximum(c*esp,1e-10)
    m=np.array([[.842479062253094,.0784335999999992,.0792237451477643],[.0423282422610123,.878468636469772,.0791661274605434],[.0423756549057051,.0784336,.879142973793104]])
    v=c@m.T; v=np.clip(np.log2(v),-12.47393,4.026069); v=(v+12.47393)/(4.026069+12.47393)
    x2=v*v; x4=x2*x2; v=15.5*x4*x2-40.14*x4*v+31.96*x4-6.868*x2*v+.4298*x2+.1191*v-.00232
    v=np.clip(v,0,1); v=np.clip((v-.18)*contr+.18 if False else v,0,1)
    inv=np.array([[1.19687900512017,-.0980208811401368,-.0990297440797205],[-.0528968517574562,1.15190312990417,-.0989611768448433],[-.0529716355144438,-.0980434501171241,1.15107367264116]])
    v=np.clip(v@inv.T,0,1); return v   # gia' in spazio di uscita (gamma 2.2 circa)
def cam(pos,mira,fov):
    f=mira-pos; f=f/np.linalg.norm(f); r=-np.cross(f,V(0,1,0)); r/=np.linalg.norm(r); u=-np.cross(r,f)
    y,x=np.mgrid[0:H,0:W]; th=np.tan(np.radians(fov)/2); px=(2*(x+.5)/W-1)*th*W/H; py=(1-2*(y+.5)/H)*th
    d=f+px[...,None]*r+py[...,None]*u; return d/np.linalg.norm(d,axis=-1,keepdims=True)
# lei: figura piatta (campana, busto, testa, nastri), larga ~4 m, alta 5,5; ritorna copertura e luce
def lei_sagoma(x,y,aperte,t=0.0):
    corpo=np.zeros_like(x); luce=np.zeros_like(x)
    def ell(cx,cy,rx,ry): return 1-np.sqrt(((x-cx)/rx)**2+((y-cy)/ry)**2)
    camp=np.where(y>1.55,ell(0,1.6,1.05,.95),-1); corpo=np.maximum(corpo,ss(0,.04,camp)); luce=np.maximum(luce,ss(0,.04,camp)*(.35+.9*np.exp(-np.maximum(camp,0)*9)))
    bus=1-np.abs(x)/np.interp(y,[2.3,2.7,3.3,3.65,3.8],[.30,.17,.24,.30,.12]); bus=np.where((y>2.3)&(y<3.8),bus,-1); corpo=np.maximum(corpo,ss(0,.12,bus))
    te=ell(0,4.12,.40,.46); corpo=np.maximum(corpo,ss(0,.06,te))
    ca=ell(0,4.10+.0,.62+.08*np.sin(y*9),.62); corpo=np.maximum(corpo,ss(0,.08,np.where(y>3.4,ca,-1))); luce=np.maximum(luce,ss(0,.1,np.where(y>3.4,ca,-1))*.16)
    for l in (-1,1):
        if aperte: P=[(.24*l,3.55),(1.05*l,3.75),(1.85*l,4.15)]
        else: P=[(.24*l,3.55),(.62*l,3.05),(.40*l,3.35)]
        for (a,b),(c,e) in zip(P[:-1],P[1:]):
            dx,dy=c-a,e-b; L=dx*dx+dy*dy; k=np.clip(((x-a)*dx+(y-b)*dy)/L,0,1); dd=np.hypot(x-a-k*dx,y-b-k*dy); corpo=np.maximum(corpo,ss(.085,.055,dd))
        if aperte:
            for j in range(4):
                an=.15+j*.22; dd=np.abs((x-1.85*l)*np.sin(an)*l*l-(y-4.15)*np.cos(an)*1.0*1) if False else 9
    for k in range(9):
        a=(k-4)/4*.82; w=.10*(1-(1.6-y)/5.2); xs=a*(1+.10*(1.6-y))+.16*np.sin(y*1.7+k*1.3+t)*(1.6-y)/3; m=(y<1.62)&(y>-2.9+.35*abs(k-4)*.5)
        dd=np.abs(x-xs)/np.maximum(w,.02); c=ss(1.0,.6,dd)*m; corpo=np.maximum(corpo,c); luce=np.maximum(luce,c*.45)
    return np.clip(corpo,0,1),np.clip(luce,0,1.3)
def salva(c,nome,dentro=None):
    o=agx(c); im=(np.clip(o,0,1)*255+.5).astype(np.uint8); Image.fromarray(im).save(nome,quality=93)
    L=im@V(.2126,.7152,.0722)
    r=dict(mediana=round(float(np.median(L)),1),p95=round(float(np.percentile(L,95)),1),p99=round(float(np.percentile(L,99)),1),sotto12=round(float((L<12).mean()),2),sotto4=round(float((L<4).mean()),2))
    if dentro is not None: r['dentro_mediana']=round(float(np.median(L[dentro])),1); r['fuori_mediana']=round(float(np.median(L[~dentro])),1); r['quota_vetro']=round(float((~dentro).mean()),2)
    print(nome,r); return L
