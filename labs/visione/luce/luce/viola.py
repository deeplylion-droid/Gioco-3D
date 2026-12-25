import numpy as np, glob, os, collections
from PIL import Image
D='/home/user/lettura/scatti/fasce/'
LU=np.array([.2126,.7152,.0722])
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def viola(x0):
    H,W=x0.shape[:2]; x=np.clip(x0,0,1)
    x=x*(1-.45)+.45*(x*x*(3-2*x))
    l=(x*LU).sum(-1,keepdims=True)
    om=np.array([.56,.54,1.]); lu=np.array([.84,.88,1.])
    t=om+(lu-om)*ss(.05,.7,l); t=t/np.maximum((t*LU).sum(-1,keepdims=True),.001)
    g=x*t; lg=(g*LU).sum(-1,keepdims=True); g=lg*(1-.85)+g*.85
    g=np.maximum(g,0)**1.12*.9
    x=x*(1-.9)+g*.9
    yy,xx=np.mgrid[0:H,0:W]; dx=(xx/W-.5); dy=(yy/H-.5)*.75
    r=np.sqrt(dx*dx+dy*dy); v=1-ss(.25,.85,r)
    x=x*(1-.5+.5*v)[...,None]
    return x
g=collections.defaultdict(list)
for f in sorted(glob.glob(D+'*.jpg')):
    im=np.asarray(Image.open(f).convert('RGB')).astype(np.float32)/255
    z=os.path.basename(f)[:-4].rsplit('_',1)[0]
    if z not in('sala_accesa','sala_risolta_buio','sottomarino'): continue
    for r in range(im.shape[0]//270):
        for c in range(3):
            t=im[r*270:(r+1)*270,c*480:(c+1)*480]; et=t[:14,:190]*255
            if not ((et[...,0]>150)&(et[...,1]>150)&(et[...,2]<120)).any(): continue
            a=(t[16:]*LU).sum(-1)*100; b=(viola(t)[16:]*LU).sum(-1)*100
            g[z].append((np.median(a),np.median(b),(a<4).mean()*100,(b<4).mean()*100,np.percentile(a,95),np.percentile(b,95)))
for z,l in g.items():
    m=np.mean(l,0); print(z,'mediana %.1f -> %.1f | sotto 4: %.0f%% -> %.0f%% | p95 %.1f -> %.1f'%tuple(m))
