"""La vernice da mascotte che si sfoglia sul mostro-squalo A (visione «bambini e squalo», intervento 3): scaglie dell'azzurro
della statua del bagnino e, intorno a ogni occhio vero e nero, quello che resta di un grande occhio da cartone dipinto.
Uso: blender-venv/bin/python squalo_vernice.py <posizioni.npz a 2048> <colore.jpeg> <rugosita.jpeg> <cartella d'uscita>"""
import sys, cv2, numpy as np
from scipy import ndimage as nd
d = np.load(sys.argv[1]); pos = d['pos']; nor = d['nor']; ok = np.isfinite(pos[..., 0]); pos = np.nan_to_num(pos)
col = cv2.imread(sys.argv[2])[:, :, ::-1].astype(np.float32) / 255; rug = cv2.imread(sys.argv[3]).astype(np.float32) / 255
nor /= np.linalg.norm(nor, axis=-1, keepdims=True) + 1e-9
rng = np.random.default_rng(11)


def rumore(scala, ottave=4, seme=0):
    """rumore liscio nello spazio (m): griglia 3D di valori a caso, interpolata; continuo sulle cuciture delle UV"""
    r = np.random.default_rng(seme); out = np.zeros(ok.shape, np.float32); amp = 1.0; tot = 0
    for _ in range(ottave):
        q = (pos + 1.6) / scala; dim = np.ceil(q.reshape(-1, 3).max(0)).astype(int) + 3
        g = r.random(dim).astype(np.float32)
        out += amp * nd.map_coordinates(g, [q[..., 0] + 1, q[..., 1] + 1, q[..., 2] + 1], order=1, mode='nearest'); tot += amp; amp *= .55; scala /= 2.05
    return out / tot


grande, fine = rumore(.34, 3, 3), rumore(.055, 4, 5)
lum = col.max(-1)
dorso = np.clip((nor[..., 2] + .35) / .8, 0, 1)
testa = np.exp(-((pos[..., 1] + .75) ** 2) / .30) * np.clip((pos[..., 2] - 1.25) / .3, 0, 1)
quota = .10 + .12 * dorso + .20 * testa                    # quanta vernice resta
campo = grande * .60 + fine * .55
soglia = np.quantile(campo[ok], .5) + (.5 - quota) * 2.0 * campo[ok].std() * 1.25
resta = campo - soglia
blu = (resta > 0) & ok & (lum > .15)
rosso = (col[..., 0] > col[..., 1] * 1.5) & (lum > .25)      # bocca e gengive: niente vernice
mani = (pos[..., 1] < -.98) & (np.abs(pos[..., 0]) > .40)   # gli artigli e le dita: consumate
blu &= ~rosso & ~mani
pancia = np.clip((lum - .52) / .2, 0, 1)
out = col.copy()
azz = np.array([.10, .33, .47]) * (0.80 + .5 * (fine[..., None] - .5)) * (0.86 + .28 * grande[..., None])
avorio = np.array([.70, .69, .63]) * (0.85 + .4 * (fine[..., None] - .5))
vern = azz * (1 - pancia[..., None]) + avorio * pancia[..., None]
# le crepe della vernice secca: linee sottili fra celle vicine
cre = np.abs(rumore(.030, 2, 9) - .5); crepa = np.clip(1 - cre / .012, 0, 1) * .55
vern = vern * (1 - crepa[..., None] * .7)
bordo = np.clip(1 - resta / .018, 0, 1) * blu                # il filo chiaro del fondo dove si stacca
vern = vern * (1 - bordo[..., None] * .75) + np.array([.58, .56, .50]) * bordo[..., None] * .75
k = cv2.GaussianBlur(blu.astype(np.float32), (0, 0), .7)[..., None]
sotto = np.clip(1 + resta / .02, 0, 1) * (~blu)              # l'ombra della scaglia sulla pelle accanto
out = out * (1 - .45 * sotto[..., None])
out = out * (1 - k) + vern * k
r_v = k[..., 0].copy()
# gli occhi da cartone
for c in ((-.066, -.889, 1.763), (.408, -.880, 1.692)):
    c = np.array(c, np.float32); v = pos - c; dist = np.linalg.norm(v, axis=-1)
    vicino = (dist < .30) & ok & (nor[..., 0] * (1 if c[0] > .15 else -1) > .0)
    # assi sulla guancia: avanti (verso il muso) e su
    n = nor[(dist < .06) & ok].mean(0); n /= np.linalg.norm(n); av = np.array([0, -1, 0]) - n * n.dot([0, -1, 0]); av /= np.linalg.norm(av); su = np.cross(av, n); su *= np.sign(su[2])
    a, b = v @ av, v @ su - .012
    e = np.sqrt((a / .074) ** 2 + (b / .098) ** 2)           # il bianco: un uovo alto 20 cm
    i = np.sqrt(((a - .016) / .046) ** 2 + ((b + .012) / .060) ** 2)       # l'iride azzurra
    tinta = np.where((i < 1)[..., None], np.array([.10, .42, .72]), np.array([.80, .79, .73]))
    tinta = np.where((i < .56)[..., None], np.array([.02, .03, .05]), tinta)
    tinta = np.where(((e > .90))[..., None], np.array([.015, .02, .03]), tinta)
    tinta = tinta * (0.86 + .35 * (fine[..., None] - .5)) * (1 - crepa[..., None] * .8)
    scrost = fine * .62 + grande * .38
    s0 = np.quantile(scrost[vicino & (e < 1)], .30)
    c_e = vicino & (e < 1) & (scrost > s0) & (dist > .034)
    bo = c_e & (scrost < s0 + .012)
    tinta = np.where(bo[..., None], np.array([.50, .47, .41]), tinta)
    ke = cv2.GaussianBlur(c_e.astype(np.float32), (0, 0), .7)[..., None]
    out = out * (1 - ke) + tinta * ke; r_v = np.maximum(r_v, ke[..., 0])
    print('occhio', c, 'texel', int(c_e.sum()))
rug[..., 1] = rug[..., 1] * (1 - r_v) + (.34 + .25 * fine) * r_v
f = ~ok
out[f] = col[f]
import os
os.makedirs(sys.argv[4], exist_ok=True)
cv2.imwrite(sys.argv[4] + '/squalo_colore.jpg', (np.clip(out, 0, 1)[:, :, ::-1] * 255).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 90])
cv2.imwrite(sys.argv[4] + '/squalo_rugosita.jpg', (np.clip(rug, 0, 1) * 255).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 88])
# le branchie: cinque tagli per lato, la firma (rosso sottile, verde grosso), dietro l'occhio, sulle pieghe del modello
fine_b = np.zeros(ok.shape, np.float32); grossa = fine_b.copy()
for lato, cx, cz in ((1, .15, 1.60), (-1, .15, 1.65)):
    fianco = ok & ((pos[..., 0] - cx) * lato > .12) & (nor[..., 0] * lato > .25)
    for i in range(5):
        h = .125 - .010 * abs(i - 1.5)                     # mezza altezza
        zz = (pos[..., 2] - (cz - .012 * i)) / h
        y0 = -.735 + .038 * i + .022 * zz ** 2              # curvi, le punte all'indietro
        dy = np.abs(pos[..., 1] - y0); punta = np.clip((1 - np.abs(zz)) / .35, 0, 1)
        fine_b = np.maximum(fine_b, fianco * punta * np.clip(1.4 - dy / .0042, 0, 1))
        grossa = np.maximum(grossa, fianco * punta * np.clip(1.6 - dy / .0085, 0, 1))
fi = np.dstack([grossa * 0, grossa, fine_b])
cv2.imwrite(sys.argv[4] + '/firma_squalo.png', (cv2.resize(fi, (1024, 1024), interpolation=cv2.INTER_AREA) * 255).astype(np.uint8))
out[:, :, 0] = np.maximum(out[:, :, 0], fine_b * .9)       # (solo nell'anteprima)
cv2.imwrite(sys.argv[4] + '/_prova_branchie.jpg', (np.clip(out, 0, 1)[:, :, ::-1] * 255).astype(np.uint8))
print('vernice', float(blu[ok].mean()))
