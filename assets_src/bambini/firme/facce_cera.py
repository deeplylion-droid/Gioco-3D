"""La faccia di cera del cubo (visione «bambini e squalo», 6): otto facce a pastello nero e rosa su un atlante 1024x512 (4x2, alfa), e la
piastrella pulita da mettere sotto (la faccia cotta nella texture, tolta con le piastrelle vicine).
Le facce: 0 quella approvata, 1 contento, 2 occhiolino, 3 sorpreso, 4 pensieroso, 5 quella che ti guarda di lato, 6 storta, rifatta in fretta
dopo che l'hai lavata, 7 come la 6 ma ci ha riprovato. Uso: python facce_cera.py <colore.jpeg> [prova.jpg]"""
import os, sys, math, cv2, numpy as np
R = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..')); OUT = R + '/godot/assets/models/bambini/firme/'
C = 512; rng = np.random.default_rng(12)
grana = cv2.resize(rng.random((190, 190)).astype(np.float32), (C, C), interpolation=cv2.INTER_LINEAR) * .6 + rng.random((C, C)).astype(np.float32) * .4


def tratto(m, P, w, giri=3, trema=2.2):
    """una linea a pastello: qualche passata che trema"""
    P = np.array(P, np.float32)
    for _ in range(giri):
        q = P + rng.normal(0, trema, P.shape) + rng.normal(0, trema * .7, (1, 2)); t = np.linspace(0, 1, len(q)); T = np.linspace(0, 1, 60)
        s = np.stack([np.interp(T, t, q[:, 0]), np.interp(T, t, q[:, 1])], 1); s = cv2.GaussianBlur(s, (1, 9), 0)
        for a, b in zip(s[:-1], s[1:]): cv2.line(m, tuple(int(v) for v in a), tuple(int(v) for v in b), 1.0, int(max(2, w * rng.uniform(.75, 1.1))), cv2.LINE_AA)


def arco(cx, cy, rx, ry, a0, a1, n=14): return [(cx + rx * math.cos(math.radians(a)), cy + ry * math.sin(math.radians(a))) for a in np.linspace(a0, a1, n)]
def macchia(m, c, r):
    for _ in range(9): a = rng.uniform(0, 3.1); d = np.array([math.cos(a), math.sin(a)]) * r * .8; o = np.array(c) + rng.normal(0, r * .25, 2); tratto(m, [o - d, o + d], r * .5, 1, 1.5)


def faccia(i):
    n, r = np.zeros((C, C), np.float32), np.zeros((C, C), np.float32); L, D = 168, 344
    if i == 0: tratto(n, [(L, 190), (L, 262)], 26); tratto(n, [(D, 190), (D, 262)], 26); tratto(n, arco(256, 296, 50, 36, 15, 165), 17); macchia(r, (112, 318), 36); macchia(r, (400, 318), 36)
    if i == 1: tratto(n, [(L, 178), (L, 262)], 28); tratto(n, [(D, 180), (D, 260)], 28); tratto(n, arco(256, 280, 92, 74, 8, 172), 18); macchia(r, (100, 312), 40); macchia(r, (412, 316), 40)
    if i == 2: tratto(n, [(L, 186), (L, 262)], 26); tratto(n, arco(D, 246, 34, 24, 200, 340), 17); tratto(n, arco(262, 294, 58, 42, 5, 150), 17); macchia(r, (108, 322), 36); macchia(r, (404, 316), 38)
    if i == 3: tratto(n, arco(L, 222, 26, 34, 0, 360, 20), 14); tratto(n, arco(D, 222, 28, 36, 0, 360, 20), 14); macchia(n, (L, 226), 9); macchia(n, (D, 226), 9); tratto(n, arco(256, 330, 20, 26, 0, 360, 18), 14); macchia(r, (106, 316), 34); macchia(r, (406, 316), 34)
    if i == 4: tratto(n, [(L, 200), (L, 262)], 25); tratto(n, [(D, 200), (D, 262)], 25); tratto(n, [(212, 330), (240, 322), (268, 334), (298, 324)], 15); tratto(n, [(136, 168), (196, 152)], 11); tratto(n, [(316, 152), (376, 168)], 11); macchia(r, (112, 322), 30); macchia(r, (400, 322), 30)
    if i == 5: tratto(n, arco(L, 224, 34, 38, 0, 360, 20), 13); tratto(n, arco(D, 224, 34, 38, 0, 360, 20), 13); macchia(n, (L + 18, 230), 12); macchia(n, (D + 18, 230), 12); tratto(n, arco(256, 300, 46, 28, 12, 168), 16); macchia(r, (108, 326), 34); macchia(r, (404, 326), 34)
    if i == 6: tratto(n, [(150, 168), (176, 262)], 30, 4, 5); tratto(n, [(352, 214), (338, 292)], 22, 4, 5); tratto(n, [(196, 316), (232, 352), (286, 338), (326, 288), (344, 296)], 18, 4, 6); macchia(r, (92, 330), 44); macchia(r, (420, 350), 28)
    if i == 7: tratto(n, [(158, 182), (170, 264)], 27, 4, 4); tratto(n, [(348, 196), (340, 270)], 25, 4, 4); tratto(n, [(192, 306), (226, 342), (280, 342), (324, 300)], 17, 4, 5); tratto(n, [(204, 318), (250, 356), (312, 324)], 9, 2, 5); macchia(r, (100, 324), 38); macchia(r, (412, 334), 34)
    buca = np.clip((grana - .16) / .22, 0, 1); an = np.clip(cv2.GaussianBlur(n, (0, 0), 1.0) * 1.15, 0, 1) * (.55 + .45 * buca); ar = np.clip(cv2.GaussianBlur(r, (0, 0), 1.2), 0, 1) * (.35 + .5 * buca)
    a = an + ar * (1 - an); col = (np.array([.030, .030, .036]) * an[..., None] + np.array([.86, .30, .40]) * (ar * (1 - an))[..., None]) / np.maximum(a, 1e-4)[..., None]
    col = np.where(a[..., None] < .004, np.array([.05, .05, .055]), col); return np.dstack([col, a])


at = np.zeros((1024, 2048, 4), np.float32)
for i in range(8): at[(i // 4) * C:(i // 4 + 1) * C, (i % 4) * C:(i % 4 + 1) * C] = faccia(i)
b = cv2.resize(at, (1024, 512), interpolation=cv2.INTER_AREA); b[..., :3] = np.clip(b[..., :3], 0, 1) ** (1 / 2.2)
cv2.imwrite(OUT + 'facce_cera.png', (b[:, :, [2, 1, 0, 3]] * 255).astype(np.uint8))
# la piastrella pulita: l'isola della faccia nella texture 2048 (x 510..730, y 1818..2044): via il nero e il rosa
im = cv2.imread(sys.argv[1]); x0, y0, x1, y1 = 512, 1816, 732, 2036; q = im[y0:y1, x0:x1].copy(); h = cv2.cvtColor(q, cv2.COLOR_BGR2HSV); g = cv2.cvtColor(q, cv2.COLOR_BGR2GRAY)
cen = np.zeros(g.shape, np.uint8); cen[24:196, 44:172] = 1
m = (((g < 95) | ((h[..., 1] > 55) & ((h[..., 0] > 160) | (h[..., 0] < 6)))) & (cen > 0)).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); m = cv2.dilate(m, np.ones((9, 9), np.uint8))
puli = cv2.inpaint(q, m, 7, cv2.INPAINT_TELEA); cv2.imwrite(OUT + 'faccia_pulita.png', puli); print('tolti', int(m.sum()), 'texel')
if len(sys.argv) > 2:
    pr = np.full((512, 1024, 3), 225, np.float32); pr = pr * (1 - b[..., 3:]) + b[:, :, [2, 1, 0]] * 255 * b[..., 3:]; o = np.zeros((512, 1024 + 440, 3)); o[:, :1024] = pr; o[:220, 1024:1244] = q; o[:220, 1244:1464] = puli; cv2.imwrite(sys.argv[2], o)
