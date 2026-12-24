# Misure dell'immagine, nelle unita' del reparto luce: luminanza = segnale sullo schermo da 0 a 100.
import numpy as np
from PIL import Image
def misura(im, etichetta=False):
    im=im.convert('RGB'); a=np.asarray(im).astype(np.float32)/255.
    L=(0.2126*a[...,0]+0.7152*a[...,1]+0.0722*a[...,2])*100
    ok=np.ones(L.shape,bool)
    if etichetta: ok[:int(L.shape[0]*.07),:int(L.shape[1]*.42)]=False
    v=L[ok]; r={}
    r['sotto4']=(v<4).mean()*100; r['sotto6']=(v<6).mean()*100
    r['med']=np.median(v); r['p95']=np.percentile(v,95); r['p99']=np.percentile(v,99)
    # tinta dominante (finestra di 60 gradi) fra i pixel colorati e non neri
    mx=a.max(-1); mn=a.min(-1); d=mx-mn; s=np.where(mx>0,d/np.maximum(mx,1e-6),0)
    c=(mx>.06)&(s>.25)&ok
    r['colorati']=c.mean()*100
    if c.sum()>300:
        R,G,B=a[...,0][c],a[...,1][c],a[...,2][c]; M=mx[c]; D=d[c]
        h=np.where(M==R,((G-B)/D)%6,np.where(M==G,(B-R)/D+2,(R-G)/D+4))*60
        H,_=np.histogram(h%360,bins=36,range=(0,360))
        cc=np.concatenate([H,H]); w=[cc[i:i+6].sum() for i in range(36)]; i=int(np.argmax(w))
        r['dom']=w[i]/H.sum()*100; r['tinta']=(i*10+30)%360
        # seconda tinta: la finestra migliore ad almeno 90 gradi dalla prima
        best=0
        for j in range(36):
            dist=min((j-i)%36,(i-j)%36)
            if dist>=9: best=max(best,w[j])
        r['seconda']=best/H.sum()*100
    else: r['dom']=np.nan; r['tinta']=-1; r['seconda']=np.nan
    # miniatura 160x90 in grigio: contrasto fra blocchi e quota di blocchi che si staccano dal fondo
    g=np.asarray(im.convert('L').resize((160,90),Image.BOX)).astype(np.float32)/2.55
    b=g[:90,:160].reshape(9,10,16,10).mean((1,3))
    r['mini_std']=float(b.std()); r['mini_stacca']=float((np.abs(b-np.median(b))>4).mean()*100)
    # piatti: riquadri di 1/32 di schermo senza dettaglio (deviazione < 0,6)
    t=max(8,L.shape[1]//32); hh,ww=L.shape[0]//t*t,L.shape[1]//t*t
    T=L[:hh,:ww].reshape(hh//t,t,ww//t,t).transpose(0,2,1,3).reshape(-1,t*t)
    r['piatti']=(T.std(1)<0.6).mean()*100
    return r
