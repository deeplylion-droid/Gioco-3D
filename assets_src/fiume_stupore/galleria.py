"""Le texture della Galleria della nanna (docs/visione/reparti/risalita_fiume.md, 8): la mappa delle stelline fosforescenti da
cameretta, la stessa per il soffitto e per il suo riflesso calcolato nell'acqua, e i sei secchielli coi visi a pastello
(occhi chiusi da una parte, aperti dall'altra). Niente scritte, niente immagini generate.
Uso: /home/user/tools/blender-venv/bin/python assets_src/fiume_stupore/galleria.py [stelle|visi]"""
import math, os, sys
import cv2
import numpy as np
from PIL import Image
QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(QUI, '..', 'scarabocchi'))
import pastello as P
OUT = os.path.join(QUI, '..', '..', 'godot', 'assets', 'fiume_stupore')
P.COLORI['turchese'] = (40, 178, 176)
P.COLORI['scuro'] = (34, 28, 36)

# il soffitto: 10,35 m (x) per 22,8 m (z), 2048 x 4096
LX, LZ = 10.35, 22.8
W, H = 2048, 4096


def stella(cx, cy, r, ang, punte=5, dentro=0.52):
    p = []
    for i in range(punte * 2):
        a = ang + math.pi * i / punte
        q = r * (1 if i % 2 == 0 else dentro)
        p.append((cx + q * math.cos(a), cy + q * math.sin(a)))
    return p


def stelle():
    rng = np.random.default_rng(1997)
    k = 2
    luce = np.zeros((H, W), np.float32)
    quale = np.zeros((H, W), np.float32)
    px = lambda x, z: (x / LX * W, z / LZ * H)
    sx, sz = W / LX, H / LZ
    messe = []

    def metti(x, z, r, forza, ang=None, punte=5):
        """x, z, r in metri."""
        ang = rng.uniform(0, 6.28) if ang is None else ang
        pts = [((x + (a - x)) * sx, (z + (b - z)) * sz) for a, b in stella(x, z, r, ang, punte)]
        x0, y0 = int(min(p[0] for p in pts)) - 3, int(min(p[1] for p in pts)) - 3
        x1, y1 = int(max(p[0] for p in pts)) + 4, int(max(p[1] for p in pts)) + 4
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, W), min(y1, H)
        if x1 <= x0 or y1 <= y0:
            return
        m = np.zeros(((y1 - y0) * 4, (x1 - x0) * 4), np.uint8)
        cv2.fillPoly(m, [np.int32([((a - x0) * 4, (b - y0) * 4) for a, b in pts])], 255)
        m = cv2.resize(cv2.GaussianBlur(m, (0, 0), 3), (x1 - x0, y1 - y0), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
        z0 = luce[y0:y1, x0:x1]
        np.maximum(z0, m * forza, out=z0)
        q = quale[y0:y1, x0:x1]
        q[m > 0.03] = rng.uniform(0.06, 1)
        messe.append((x, z))

    # sparse a caso, ma non addosso l'una all'altra
    prova = 0
    while len(messe) < 520 and prova < 9000:
        prova += 1
        x, z = rng.uniform(0.15, LX - 0.15), rng.uniform(0.15, LZ - 0.15)
        if any((x - a) ** 2 + (z - b) ** 2 < 0.17 ** 2 for a, b in messe):
            continue
        grande = rng.random()
        metti(x, z, 0.018 + 0.05 * grande ** 4 + 0.012 * grande, rng.uniform(0.35, 0.95))
    # la costellazione che hanno fatto loro, sopra il punto dove la corrente si ferma: una cupola, un occhio, i tentacoli
    # (soffitto: x da -41 a -30,65; z da 2,6 a 25,4; la ciambella si ferma a x -33,1, z 16)
    cx, cz = -33.6 + 41.0, 19.4 - 2.6
    for t in np.linspace(math.pi * 1.0, math.pi * 2.0, 15):
        metti(cx + 1.25 * math.cos(t), cz - 0.05 - 1.2 * abs(math.sin(t)), 0.05, 1.0)
    for t in np.linspace(-1.2, 1.2, 9):
        metti(cx + t, cz + 0.05 + 0.10 * math.cos(t * 5), 0.036, 0.9)
    metti(cx, cz - 0.55, 0.15, 1.0, ang=-math.pi / 2)
    for j, x0 in enumerate((-0.95, -0.55, -0.15, 0.25, 0.65, 1.0)):
        for i in range(7):
            metti(cx + x0 + 0.13 * math.sin(i * 1.1 + j), cz + 0.34 + i * 0.27, 0.032 - 0.0022 * i, 0.9 - 0.06 * i)
    # la luna di plastica, sopra l'ingresso
    m = np.zeros((H, W), np.uint8)
    c = (int(5.6 * sx), int(3.4 * sz))
    cv2.ellipse(m, c, (int(0.24 * sx), int(0.24 * sz)), 0, 0, 360, 255, -1)
    cv2.ellipse(m, (int(5.72 * sx), int(3.33 * sz)), (int(0.21 * sx), int(0.21 * sz)), 0, 0, 360, 0, -1)
    m = cv2.GaussianBlur(m, (0, 0), 0.8).astype(np.float32) / 255
    luce = np.maximum(luce, m * 0.8)
    quale[m > 0.05] = 0.5
    # la fosforescenza è vecchia: a macchie
    luce *= 0.78 + 0.3 * P.rumore((H, W), 9, 40)
    # un alone piccolo intorno a ognuna
    alone = cv2.GaussianBlur(luce, (0, 0), 7) * 0.5
    vernice = P.rumore((H, W), 4, 240) * 0.6 + P.rumore((H, W), 5, 40) * 0.4
    out = np.stack([np.clip(luce + alone, 0, 1), cv2.dilate(quale, np.ones((9, 9))), vernice], -1)
    Image.fromarray((out * 255).astype(np.uint8)).save(os.path.join(OUT, 'stelle_cameretta.png'))
    print('stelle', len(messe))
    lum = out[..., 0] ** 1.0
    Image.fromarray((np.stack([lum * .7, lum, lum * .5], -1) * 255).astype(np.uint8)[int(H * .45):int(H * .95), :]).resize((900, 1000)).save('/tmp/claude-0/s/668572802573/scratchpad/g1.png')


CHI = {'rosso': (176, 34, 30), 'verde': (40, 122, 58), 'viola': (104, 56, 140), 'blu': (38, 72, 156), 'bianco': (206, 200, 190),
       'turchese': (156, 128, 92)}


def visi():
    """Una striscia per secchiello, 1024x256: u = giro, v = altezza (0 in alto). A u 0,25 gli occhi chiusi, a u 0,75 aperti.
    Il cubo ha una scatola di cartone: 1024x256 = le quattro facce."""
    fogli = []
    for n, (chi, col) in enumerate(CHI.items()):
        w, h = 1024, 256
        base = np.zeros((h, w, 3), np.float32) + np.array(col, np.float32)
        r = P.rumore((h, w), 30 + n, 60)[..., None]
        r2 = P.rumore((h, w), 60 + n, 7)[..., None]
        base = base * (0.74 + 0.34 * r) * (0.93 + 0.12 * r2)
        # sbiadito dal sole, sporco in basso (che a testa in giù sta in alto)
        base += 26 * r
        p = P.Pastello(w, h, 40 + n, 1.0)
        nero = P.COLORI['scuro'] if chi == 'bianco' else P.COLORI['bianco']       # (il bianco sotto la luce nera s'accende)
        if chi == 'turchese':
            nero = P.COLORI['turchese']
        for lato, aperti in ((256, False), (768, True)):
            for s in (-1, 1):
                x, y = lato + s * 54, 104
                if aperti:
                    p.ovale(x, y, 29, 34, nero, 10)
                    p.ovale(x + 2, y + 3, 9, 10, nero, 15)
                else:
                    p.tratto([(x + 32 * math.cos(t), y - 6 + 22 * math.sin(t)) for t in np.linspace(0.12, math.pi - 0.12, 10)], nero, 12)
                    for q in (-20, 0, 20):
                        p.linea((x + q, y + 15 - abs(q) * 0.35), (x + q * 1.25, y + 30 - abs(q) * 0.35), nero, 8)
            if aperti:
                # la bocca: una riga dritta. Fanno finta
                p.linea((lato - 34, 190), (lato + 34, 191), nero, 10)
            else:
                p.tratto([(lato + 34 * math.cos(t), 176 + 17 * math.sin(t)) for t in np.linspace(0.3, math.pi - 0.3, 9)], nero, 10)
            for s in (-1, 1):
                p.ovale(lato + s * 92, 160, 15, 11, P.COLORI['rosa'], 9)
        d = np.asarray(p.finisci(sbiadito=0.1), np.float32)
        a = d[..., 3:] / 255
        fogli.append(base * (1 - a) + d[..., :3] * a)
    im = np.clip(np.vstack(fogli + [np.zeros((512, 1024, 3))]), 0, 255).astype(np.uint8)
    Image.fromarray(im).save(os.path.join(OUT, 'secchielli_visi.jpg'), quality=92)
    print('visi', im.shape)


solo = sys.argv[1:]
if not solo or 'stelle' in solo:
    stelle()
if not solo or 'visi' in solo:
    visi()
