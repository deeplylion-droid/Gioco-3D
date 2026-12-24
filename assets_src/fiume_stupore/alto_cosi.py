"""«Alto così» (docs/visione/reparti/risalita_fiume.md, 9): il cartonato di Jilly col braccio teso, ritagliato dal cartellone del
parco che c'è già (sala_architettura_cartellone_medusa_col.jpg), e l'asta con le tacche a pastello dei sei, anno dopo anno.
Salgono, poi si fermano tutte alla stessa altezza, sotto il braccio, finché il legno è bucato. Niente scritte né numeri.
Uso: /home/user/tools/blender-venv/bin/python assets_src/fiume_stupore/alto_cosi.py"""
import math, os, sys
import cv2
import numpy as np
from PIL import Image, ImageFilter
QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(QUI, '..', 'scarabocchi'))
import pastello as P
G = os.path.join(QUI, '..', '..', 'godot', 'assets')
OUT = os.path.join(G, 'fiume_stupore')
P.COLORI['turchese'] = (40, 178, 176)
P.COLORI['bianco'] = (222, 104, 158)       # l'agnellino: il rosa di lei, sul legno bianco si legge


def ritaglio():
    im = cv2.imread(os.path.join(G, 'ambiente', 'sala', 'sala_architettura_cartellone_medusa_col.jpg'))
    h, w = im.shape[:2]
    k = 1024 / 533.
    m = np.full((h, w), cv2.GC_BGD, np.uint8)
    pol = [(205, 45), (330, 60), (385, 160), (380, 190), (430, 190), (425, 260), (350, 330), (395, 430), (400, 480), (500, 480), (500, 610),
           (480, 640), (420, 680), (350, 700), (300, 720), (260, 750), (220, 740), (180, 710), (100, 680), (105, 620), (50, 590), (50, 480),
           (150, 470), (140, 430), (160, 360), (100, 395), (100, 360), (235, 262), (150, 252), (145, 120)]
    cv2.fillPoly(m, [np.int32(np.array(pol) * k)], cv2.GC_PR_BGD)
    for r, (cx, cy) in [(62, (262, 150)), (50, (262, 190)), (38, (268, 290)), (85, (268, 400))]:
        cv2.circle(m, (int(cx * k), int(cy * k)), int(r * k), cv2.GC_PR_FGD, -1)
    H, Sa, V = [c.astype(int) for c in cv2.split(cv2.cvtColor(im, cv2.COLOR_BGR2HSV))]
    y = np.arange(h)[:, None] / k
    z = m != cv2.GC_BGD
    m[z & ((H > 150) | (H < 4)) & (Sa > 70) & (y > 440)] = cv2.GC_PR_FGD
    m[z & (H > 105) & (H <= 150) & (Sa > 30)] = cv2.GC_PR_FGD
    cv2.grabCut(im, m, None, np.zeros((1, 65)), np.zeros((1, 65)), 8, cv2.GC_INIT_WITH_MASK)
    fg = ((m == 1) | (m == 3)).astype(np.uint8)
    fg = cv2.morphologyEx(fg, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
    n, l, st, _ = cv2.connectedComponentsWithStats(fg)
    fg = (l == 1 + np.argmax(st[1:, 4])).astype(np.uint8)
    return im, fg


def cartonato():
    im, fg = ritaglio()
    bordo_x = 180                                   # spazio a sinistra per il braccio teso
    h, w = fg.shape
    W = w + bordo_x
    A = np.zeros((h, W, 3), np.uint8)
    M = np.zeros((h, W), np.uint8)
    A[:, bordo_x:] = im
    M[:, bordo_x:] = fg
    # via il braccio che pende a sinistra (dal gomito in giù), al suo posto uno teso, alla stessa maniera
    giu = np.int32(np.array([(150, 350), (243, 262), (246, 330), (212, 372), (185, 392), (90, 420), (80, 340)]) * (1024 / 533.) + [bordo_x, 0])
    via = np.zeros_like(M)
    cv2.fillPoly(via, [giu], 1)
    gonna = np.zeros_like(M)
    cv2.ellipse(gonna, (int(268 * 1.921) + bordo_x, int(465 * 1.921)), (int(130 * 1.921), int(130 * 1.921)), 0, 180, 360, 1, -1)
    M[(via > 0) & (gonna == 0)] = 0
    spalla = (int(236 * 1.921) + bordo_x, 498)
    polso = (175, 488)
    buio, pelle, ombra = (40, 26, 32), (176, 128, 112), (150, 104, 92)
    # il braccio: si stringe dal deltoide al polso, il gomito appena giù; il contorno solo sopra e sotto
    t = np.linspace(0, 1, 60)[:, None]
    asse = (1 - t) ** 2 * np.array(spalla) + 2 * t * (1 - t) * np.array(((spalla[0] + polso[0]) // 2 + 20, 520)) + t * t * np.array(polso)
    sp = (31 * (1 - t) + 15 * t + 3.5 * np.exp(-((t - 0.62) / 0.13) ** 2))
    sopra, sotto = asse - [0, 1] * sp, asse + [0, 1] * sp
    forma = np.int32(np.vstack([sopra, sotto[::-1]]))
    cv2.fillPoly(A, [forma], pelle, cv2.LINE_AA)
    cv2.fillPoly(M, [forma], 1)
    cv2.fillPoly(A, [np.int32(np.vstack([sotto - [0, 1] * sp * 0.55, sotto[::-1]]))], ombra, cv2.LINE_AA)
    cv2.polylines(A, [np.int32(sopra[7:])], False, buio, 7, cv2.LINE_AA)
    cv2.polylines(A, [np.int32(sotto[14:])], False, buio, 7, cv2.LINE_AA)
    # il fianco, dov'era il braccio che pendeva
    fianco = [(628, 512), (644, 560), (650, 610), (640, 660), (630, 700)]
    v = np.zeros_like(M)
    cv2.fillPoly(v, [np.int32(fianco + [(720, 700), (720, 512)])], 1)
    v = (v > 0) & (M == 0)
    A[v] = pelle
    M[v] = 1
    cv2.polylines(A, [np.int32(fianco[:4])], False, buio, 7, cv2.LINE_AA)
    cv2.polylines(M, [np.int32(fianco[:4])], False, 1, 7)
    # la mano aperta, piatta: «alto così»
    x0, y0 = polso
    for sp, col in ((0, buio), (-10, pelle)):
        for (dx, dy, lx, ly) in ((-40, -4, 46, 27), ):
            cv2.ellipse(A, (x0 + dx + 18, y0 + dy), (lx + sp, ly + sp // 2), 0, 0, 360, col, -1, cv2.LINE_AA)
            cv2.ellipse(M, (x0 + dx + 18, y0 + dy), (lx, ly), 0, 0, 360, 1, -1)
        for dy, l in ((-16, 104), (-5, 122), (7, 116), (17, 94)):
            cv2.line(A, (x0 - 40, y0 + dy), (x0 - 40 - l + 40, y0 + dy + 3), col, 21 + sp, cv2.LINE_AA)
            cv2.line(M, (x0 - 40, y0 + dy), (x0 - 40 - l + 40, y0 + dy + 3), 1, 21)
        cv2.line(A, (x0 - 14, y0 - 12), (x0 - 40, y0 - 52), col, 21 + sp, cv2.LINE_AA)
        cv2.line(M, (x0 - 14, y0 - 12), (x0 - 40, y0 - 52), 1, 21)
    # il cartone: un bordo crema intorno, e i vuoti fra i tentacoli pieni
    C = cv2.morphologyEx(M, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (75, 75)))
    C = cv2.dilate(C, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (31, 31)))
    # il fondo piatto, dove poggia
    ys = np.where(C.any(1))[0]
    fondo = ys[-1] - 26
    xs = np.where(C[fondo - 60])[0]
    C[fondo - 70:fondo, max(xs[0] - 60, 0):xs[-1] + 60] = 1
    C[fondo:] = 0
    crema = np.array((176, 206, 214), np.float32)
    rng = np.random.default_rng(4)
    r1 = P.rumore((h, W), 3, 90)[..., None]
    r2 = P.rumore((h, W), 8, 14)[..., None]
    a = cv2.GaussianBlur(M.astype(np.float32), (0, 0), 0.9)[..., None]
    col = A * a + crema * (0.86 + 0.2 * r1) * (1 - a)
    # sbiadito, umido in basso, graffiato
    grigio = col.mean(2, keepdims=True)
    col = grigio + (col - grigio) * 0.78
    yy = (np.arange(h)[:, None, None] - ys[0]) / (fondo - ys[0])
    umido = np.clip((yy - 0.72 + (r1 - 0.5) * 0.35) / 0.2, 0, 1)
    col = col * (1 - umido * 0.5) + np.array((30, 44, 52)) * umido * 0.18
    col *= 0.86 + 0.2 * r2
    for _ in range(70):
        p = rng.uniform((0, 0), (W, h)); d = rng.normal(0, 40, 2)
        cv2.line(col, tuple(int(v) for v in p), tuple(int(v) for v in p + d), (150, 180, 190), 1, cv2.LINE_AA)
    al = cv2.GaussianBlur(C.astype(np.float32), (0, 0), 1.2)
    out = np.dstack([np.clip(col, 0, 255), al * 255]).astype(np.uint8)
    x = np.where(C.any(0))[0]
    out = out[ys[0]:fondo, x[0]:x[-1] + 1]
    mpp = 1.62 / out.shape[0]
    print('cartonato', out.shape, 'largo %.2f m, braccio a %.2f m, mano a x %.2f dal bordo' % (out.shape[1] * mpp, (fondo - 486 - 10) * mpp, 0))
    cv2.imwrite(os.path.join(OUT, 'cartonato_lei.png'), out)


CHI = ['turchese', 'bianco', 'rosso', 'verde', 'viola', 'blu']


def faccina(p, x, y, chi, mm, r=15.0, occhi=True):
    """La testa di uno dei sei, r mm: il cubo quadrato, l'agnellino con le orecchie, gli altri tondi."""
    q = r / mm
    col = P.COLORI[chi]
    if chi == 'turchese':
        p.linea((x - q, y - q), (x + q, y - q), col, 5.0); p.linea((x + q, y - q), (x + q, y + q), col, 5.0)
        p.linea((x + q, y + q), (x - q, y + q), col, 5.0); p.linea((x - q, y + q), (x - q, y - q), col, 5.0)
    else:
        p.ovale(x, y, q, q * 0.95, col, 5.0)
    if chi == 'bianco':
        p.ovale(x - q * 1.15, y - q * 0.5, q * 0.5, q * 0.28, col, 4.6)
        p.ovale(x + q * 1.15, y - q * 0.5, q * 0.5, q * 0.28, col, 4.6)
    if occhi:
        for s in (-1, 1):
            p.linea((x + s * q * 0.38 - 1, y - q * 0.2), (x + s * q * 0.38 + 1, y - q * 0.12), col, 4.0)
        p.tratto([(x + q * 0.5 * math.cos(t), y + q * 0.12 + q * 0.42 * math.sin(t)) for t in np.linspace(0.25, math.pi - 0.25, 8)], col, 3.0)


def asta():
    mm = 0.62
    W, H = int(230 / mm), int(1700 / mm)
    rng = np.random.default_rng(97)
    # il legno dipinto di bianco, scrostato
    ven = P.rumore((H, W), 2, 160) * 0.5 + np.repeat(P.rumore((8, W), 5, 5)[:1], H, 0) * 0.5
    scr = P.rumore((H, W), 11, 60) * 0.55 + P.rumore((H, W), 12, 12) * 0.45
    yy = np.linspace(0, 1, H)[:, None]
    legno = np.stack([ven * 40 + 88, ven * 34 + 66, ven * 26 + 46], -1)
    pitt = np.stack([ven * 16 + 196, ven * 16 + 190, ven * 18 + 170], -1)
    via = np.clip((scr - 0.79 + yy * 0.16) / 0.05, 0, 1)[..., None]
    base = pitt * (1 - via) + legno * via
    base *= (1 - 0.45 * np.clip((yy - 0.86) / 0.14, 0, 1))[..., None]
    p = P.Pastello(W, H, 71, mm)
    quota = lambda m: H - m * 1000 / mm
    # quant'erano alti il primo anno e quanto crescono: poi basta, tutti a 1,08
    FERMI = 1.08
    alti = {'turchese': 0.74, 'bianco': 0.60, 'rosso': 0.84, 'verde': 0.68, 'viola': 0.79, 'blu': 0.90}
    cresce = {'turchese': 0.072, 'bianco': 0.080, 'rosso': 0.064, 'verde': 0.075, 'viola': 0.070, 'blu': 0.060}
    posti = {c: W * (0.16 + 0.136 * i) for i, c in enumerate(['bianco', 'verde', 'turchese', 'viola', 'rosso', 'blu'])}
    for anno in range(5):
        for c in CHI:
            m = alti[c] + cresce[c] * anno + rng.normal(0, 0.004)
            if m > FERMI - 0.015:
                continue
            x, y = posti[c] + rng.normal(0, 6), quota(m)
            p.linea((x - 24 / mm, y + rng.normal(0, 3)), (x + 24 / mm, y + rng.normal(0, 3)), P.COLORI[c], 7.5)
            faccina(p, x, y - 24 / mm, c, mm, 13.0)
    # e poi ogni anno la stessa altezza, una sopra l'altra
    for giro in range(15):
        for c in CHI:
            x, y = W * rng.uniform(0.2, 0.8), quota(FERMI + rng.normal(0, 0.0035))
            p.linea((x - rng.uniform(26, 60) / mm, y + rng.normal(0, 5)), (x + rng.uniform(26, 60) / mm, y + rng.normal(0, 5)), P.COLORI[c], 5.5, volte=1)
    for c in CHI:
        faccina(p, posti[c], quota(FERMI) - 26 / mm, c, mm, 13.0)
    dis = np.asarray(p.finisci(bagnato=0.05, sbiadito=0.12), np.float32)
    a = dis[..., 3:] / 255
    col = base * (1 - a) + dis[..., :3] * a
    # il buco dove hanno calcato: il legno scavato, nero in mezzo
    Y, X = np.mgrid[0:H, 0:W]
    d = np.hypot((X - W * 0.52) / (46 / mm), (Y - quota(FERMI)) / (8.5 / mm)) + (P.rumore((H, W), 21, 9) - 0.5) * 0.9
    s = np.clip((1.35 - d) / 0.35, 0, 1)[..., None]
    n = np.clip((0.95 - d) / 0.25, 0, 1)[..., None]
    col = col * (1 - s) + np.array((74, 50, 32)) * s
    col = col * (1 - n) + np.array((7, 5, 4)) * n
    Image.fromarray(np.clip(col, 0, 255).astype(np.uint8)).save(os.path.join(OUT, 'asta_tacche.jpg'), quality=92)
    print('asta', W, H)


cartonato()
asta()
