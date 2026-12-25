"""La firma del cubo: la maschera delle fughe delle piastrelle (FirmaLuce, visione «bambini e squalo», intervento 1).
Le quattro facce di piastrelle della testa sono quattro isole pulite nella texture (la faccia col sorriso, il retro, i due
lati). Le linee si seguono sulla texture vera: per ogni fuga il cammino più scuro/inciso vicino alla sua retta (programmazione
dinamica), così la luce sta dentro la fuga modellata e non sopra una griglia finta. Dove ci sono alghe, ruggine e
cirripedi la fuga è coperta e si spegne.
Uso: /home/user/tools/blender-venv/bin/python assets_src/bambini/firme/maschera_fughe.py <colore.jpeg> <normali.jpeg> <uscita.png> [prova.jpg]
(le texture del GLB calmo, estratte)"""
import sys
import cv2
import numpy as np

# x0, y0, x1, y1 nella texture 2048
ISOLE = {'lato_a': (160, 1160, 358, 1378), 'retro': (160, 1400, 384, 1640), 'lato_b': (510, 1580, 708, 1804), 'faccia': (510, 1818, 730, 2044)}


def cammino(costo):
    """il cammino di costo minimo dalla prima all'ultima riga, un passo di lato al massimo"""
    h, w = costo.shape
    d = costo.copy(); da = np.zeros((h, w), int)
    for y in range(1, h):
        for x in range(w):
            a, b = max(0, x - 1), min(w, x + 2)
            k = a + int(np.argmin(d[y - 1, a:b] + 0.12 * np.abs(np.arange(a, b) - x)))
            da[y, x] = k; d[y, x] += d[y - 1, k]
    x = int(np.argmin(d[-1])); out = []
    for y in range(h - 1, -1, -1):
        out.append(x); x = da[y, x]
    return out[::-1]


def picchi(prof, passo_min, n_max=8):
    p = prof - cv2.GaussianBlur(prof[None], (0, 0), 14)[0]
    ordine = np.argsort(-p); presi = []
    for i in ordine:
        if p[i] < 0.30 * p[ordine[0]] or len(presi) >= n_max:
            break
        if all(abs(i - j) >= passo_min for j in presi):
            presi.append(int(i))
    return sorted(presi)


col = cv2.imread(sys.argv[1]); nor = cv2.imread(sys.argv[2]).astype(np.float32)
g = cv2.cvtColor(col, cv2.COLOR_BGR2GRAY)
hsv = cv2.cvtColor(col, cv2.COLOR_BGR2HSV)
buco = cv2.morphologyEx(g, cv2.MORPH_BLACKHAT, np.ones((9, 9), np.uint8)).astype(np.float32) / 60
inc_x = np.abs(cv2.Sobel(nor[:, :, 2], cv2.CV_32F, 1, 0, ksize=3)) / 160
inc_y = np.abs(cv2.Sobel(nor[:, :, 1], cv2.CV_32F, 0, 1, ksize=3)) / 160
pulita = ((hsv[:, :, 1] < 70) & (g > 105)).astype(np.float32)
pulita = cv2.GaussianBlur(cv2.morphologyEx(pulita, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8)), (0, 0), 5)
out = np.zeros(g.shape, np.float32)
for nome, (x0, y0, x1, y1) in ISOLE.items():
    for verso in (0, 1):                       # 0: righe verticali nella texture, 1: orizzontali
        s = np.clip(buco, 0, 1) * 0.6 + np.clip(inc_y if verso else inc_x, 0, 1)
        s = cv2.GaussianBlur(s, (0, 0), 1.4)[y0:y1, x0:x1]
        pu = pulita[y0:y1, x0:x1]
        if verso:
            s, pu = s.T, pu.T
        h, w = s.shape
        c = slice(int(h * .15), int(h * .85))
        prof = np.array([np.median(cv2.GaussianBlur(s[c], (3, 1), 0)[:, x]) + s[c][:, x].mean() for x in range(w)], np.float32)
        righe = [r for r in picchi(prof, 30) if 14 < r < w - 14]
        print(nome, 'verticali' if verso == 0 else 'orizzontali', righe)
        for r in righe:
            a, b = max(0, r - 9), min(w, r + 10)
            cam = cammino(0.9 - np.clip(s[:, a:b], 0, 0.9) + 0.02 * np.abs(np.arange(a, b) - r))
            for y in range(1, h):
                p, q = (a + cam[y - 1], y - 1), (a + cam[y], y)
                if verso:
                    p, q = p[::-1], q[::-1]
                cv2.line(out, (x0 + p[0], y0 + p[1]), (x0 + q[0], y0 + q[1]), 1.0, 3)
filo = cv2.GaussianBlur(out, (0, 0), 1.1)
alone = cv2.GaussianBlur(out, (0, 0), 5) * 0.35       # la luce che sfuma sulla ceramica accanto
m = np.clip(np.maximum(filo * 1.25, alone), 0, 1) * np.clip(pulita * 1.7 - 0.35, 0.0, 1)
nero = cv2.GaussianBlur(((g < 60) | ((hsv[:, :, 1] > 90) & (hsv[:, :, 0] > 160))).astype(np.float32), (0, 0), 2)
m *= 1 - np.clip(nero * 1.5, 0, 1)                     # il sorriso e le guance restano neri
# il secondo canale (verde): le stesse fughe più grosse, per quando è lontano e una fuga è più stretta di un pixel
grosso = np.clip(cv2.GaussianBlur(cv2.dilate(out, np.ones((9, 9), np.uint8)), (0, 0), 2), 0, 1) * np.clip(pulita * 2.0 - 0.3, 0, 1) * (1 - np.clip(nero * 1.5, 0, 1))
# (il buio fuori dalle isole è zero; 1024 basta: le fughe sono larghe 3-4 px a 2048)
r = lambda a: cv2.resize(a, (1024, 1024), interpolation=cv2.INTER_AREA)
cv2.imwrite(sys.argv[3], (np.dstack([r(m) * 0, r(grosso), r(m)]) * 255).astype(np.uint8))
if len(sys.argv) > 4:
    p = (col * 0.6).astype(np.float32); p[:, :, 0] += m * 200; p[:, :, 1] += m * 200
    cv2.imwrite(sys.argv[4], np.clip(p, 0, 255)[1150:2048, 150:750])
