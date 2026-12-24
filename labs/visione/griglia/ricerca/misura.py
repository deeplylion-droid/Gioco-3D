import sys, glob, os, json
import numpy as np
from PIL import Image
W,H=640,360
def hsv(a):
    a=a.astype(np.float32)/255.
    mx=a.max(-1); mn=a.min(-1); d=mx-mn
    r,g,b=a[...,0],a[...,1],a[...,2]
    h=np.zeros_like(mx)
    m=d>1e-6
    rc=np.where(m,(mx-r)/np.where(m,d,1),0); gc=np.where(m,(mx-g)/np.where(m,d,1),0); bc=np.where(m,(mx-b)/np.where(m,d,1),0)
    h=np.where(mx==r,bc-gc,np.where(mx==g,2+rc-bc,4+gc-rc))/6.%1.
    s=np.where(mx>1e-6,d/np.where(mx>1e-6,mx,1),0)
    return h,s,mx
def stat(p):
    a=p.astype(np.float32)
    L=0.2126*a[...,0]+0.7152*a[...,1]+0.0722*a[...,2]
    # maschera etichetta
    mask=np.ones(L.shape,bool); mask[:22,:260]=False
    # maschera mirino
    v=L[mask]
    out={}
    out['nero8']=float((v<8).mean()*100)
    out['nero16']=float((v<16).mean()*100)
    out['p50']=float(np.percentile(v,50)); out['p95']=float(np.percentile(v,95)); out['p99']=float(np.percentile(v,99))
    out['media']=float(v.mean())
    # riquadri 20x20
    t=20
    hh,ww=L.shape[0]//t*t, L.shape[1]//t*t
    T=L[:hh,:ww].reshape(hh//t,t,ww//t,t).transpose(0,2,1,3).reshape(-1,t*t)
    sd=T.std(1)
    out['piatti']=float((sd<1.5).mean()*100)   # % riquadri senza dettaglio
    h,s,vv=hsv(a)
    ok=(vv>20/255.)&(s>0.30)&mask
    out['colorati']=float(ok.sum()/mask.sum()*100)
    if ok.sum()>200:
        hist,_=np.histogram(h[ok],bins=36,range=(0,1),weights=vv[ok])
        # finestra 60 gradi = 6 bin
        c=np.concatenate([hist,hist[:6]]); best=max(c[i:i+6].sum() for i in range(36))
        i=max(range(36),key=lambda i:c[i:i+6].sum())
        out['mono']=float(best/hist.sum()*100); out['tinta']=(i*10+30)%360
    else: out['mono']=0.; out['tinta']=-1
    return out
if __name__=='__main__':
    res={}
    for f in sorted(glob.glob('/home/user/lettura/scatti/occhi_*.jpg')):
        im=np.array(Image.open(f).convert('RGB'))
        z=os.path.basename(f)[6:-4]; res[z]=[]
        for y in range(0,im.shape[0]-H+1,H):
            for x in range(0,im.shape[1]-W+1,W):
                p=im[y:y+H,x:x+W]
                if p[30:].max()<14: 
                    # riquadro vuoto in fondo al foglio? distinguo dalla presenza dell'etichetta gialla
                    lab=p[:22,:260]
                    if lab.max()<60: continue
                r=stat(p); r['xy']=(y//H,x//W); res[z].append(r)
    json.dump(res,open('misura.json','w'))
    print(f"{'zona':22s} n  nero<8 nero<16 med  p95  p99  piatti% mono% | muti(nero<8>80) ciechi(nero16>90) monocr(>85% e colorati>40)")
    for z,l in res.items():
        g=lambda k:np.array([r[k] for r in l])
        muti=(g('nero8')>80).mean()*100; cie=(g('nero16')>90).mean()*100
        mono=((g('mono')>85)&(g('colorati')>40)).mean()*100
        print(f"{z:22s} {len(l):2d} {g('nero8').mean():5.0f} {g('nero16').mean():6.0f} {g('p50').mean():5.1f} {g('p95').mean():5.0f} {g('p99').mean():5.0f} {g('piatti').mean():6.0f} {np.mean([r['mono'] for r in l if r['mono']>0]):6.0f} | {muti:4.0f}% {cie:4.0f}% {mono:4.0f}%")
