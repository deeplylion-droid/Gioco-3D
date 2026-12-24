#!/usr/bin/env python3
"""Leggibilita del buio, da uno scatto vero del motore (qualunque risoluzione).
Uso: metriche.py <immagine...> [--fasce] [--json out.json]
nero      % di pixel col canale piu forte sotto 13/255 (5%): il nero piatto
strada    luminanza media del trapezio dove si cammina (0-255)
contrasto p95-p5 della luminanza nel trapezio
appiglio  luminanza del blocco piu chiaro di una griglia 16x9 (c'e qualcosa da guardare?)
sagome    % dei blocchi 16x9 con uno stacco di almeno 8 dal vicino (le forme si staccano dal fondo)
tinta     % del colore dentro i 40 gradi di tinta piu forti (100 = una tinta sola)
"""
import sys, json, os, re, glob, collections
import numpy as np
from PIL import Image

def misura(t):
    h, w, _ = t.shape
    lum = 0.2126*t[...,0]+0.7152*t[...,1]+0.0722*t[...,2]
    mx, mn = t.max(2), t.min(2)
    nero = float((mx < 13).mean()*100)
    # trapezio della strada: dal 62% al 97% dell'altezza, largo 22% in alto e 60% in basso
    y0, y1 = int(h*.62), int(h*.97)
    yy = np.arange(y0, y1)
    vals = []
    for y in yy:
        k = (y-y0)/max(1, y1-y0)
        mezzo = (0.11+0.19*k)*w
        vals.append(lum[y, int(w/2-mezzo):int(w/2+mezzo)])
    v = np.concatenate(vals)
    p5, p95 = np.percentile(v, [5, 95])
    g = np.array([[lum[int(h*j/9):int(h*(j+1)/9), int(w*i/16):int(w*(i+1)/16)].mean() for i in range(16)] for j in range(9)])
    dx = np.abs(np.diff(g, axis=1)); dy = np.abs(np.diff(g, axis=0))
    st = np.zeros((9, 16), bool)
    st[:, 1:] |= dx >= 8; st[1:, :] |= dy >= 8
    c = (mx-mn); peso = c.sum()
    if peso < h*w*2: tinta = 0.0
    else:
        r, gg, b = t[...,0], t[...,1], t[...,2]
        cc = np.where(c == 0, 1, c)
        hue = np.where(mx == r, ((gg-b)/cc) % 6, np.where(mx == gg, (b-r)/cc+2, (r-gg)/cc+4))*60
        hist, _ = np.histogram(hue, bins=36, range=(0, 360), weights=c)
        giro = np.concatenate([hist, hist[:3]])
        tinta = float(max(giro[i:i+4].sum() for i in range(36))/hist.sum()*100)
    return dict(nero=round(nero,1), strada=round(float(v.mean()),1), contrasto=round(float(p95-p5),1),
                appiglio=round(float(g.max()),1), sagome=round(float(st.mean()*100),1), tinta=round(tinta,1))

if __name__ == '__main__':
    arg = [a for a in sys.argv[1:] if not a.startswith('--')]
    fasce = '--fasce' in sys.argv
    out = []
    for f in arg:
        im = np.asarray(Image.open(f).convert('RGB')).astype(np.float32)
        if fasce:
            for r in range(im.shape[0]//270):
                for c in range(im.shape[1]//480):
                    t = im[r*270:(r+1)*270, c*480:(c+1)*480].copy()
                    if t.max() < 1: continue
                    # l'etichetta gialla in alto a sinistra non conta
                    t[:16, :170] = t[16:32, :170]
                    out.append((os.path.basename(f), r*3+c, misura(t)))
        else:
            out.append((os.path.basename(f), 0, misura(im)))
    z = collections.defaultdict(list)
    for n, k, m in out: z[re.sub(r'_\d+\.jpg$', '', n) if fasce else n].append(m)
    print('%-26s %4s %6s %7s %9s %8s %7s %6s | %s' % ('zona','n','nero','strada','contrasto','appiglio','sagome','tinta','viste fuori soglia'))
    for n, v in z.items():
        med = {k: np.mean([m[k] for m in v]) for k in v[0]}
        fuori = sum(1 for m in v if m['nero'] > 60 or m['strada'] < 8 or m['contrasto'] < 12 or m['appiglio'] < 30)
        print('%-26s %4d %6.1f %7.1f %9.1f %8.1f %7.1f %6.1f | %d (%d%%)' % (n[:26], len(v), med['nero'], med['strada'], med['contrasto'], med['appiglio'], med['sagome'], med['tinta'], fuori, round(100*fuori/len(v))))
