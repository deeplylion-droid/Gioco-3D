"""La settima ombra del girotondo (visione «bambini e squalo», 5): la sagoma di lei presa dalla vista di fronte approvata
(docs/concept/medusa_turnaround.jpg), divisa in corpo e due braccia, in poligoni. Lei alta 1, i piedi a 0, x al centro.
Uso: blender-venv/bin/python sagoma.py [prova.png] -> godot/assets/bambini_oggetti/sagoma_lei.json"""
import json, os, sys, cv2, numpy as np
R = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
im = cv2.imread(R + '/docs/concept/medusa_turnaround.jpg'); h, w = im.shape[:2]; im = im[:, :int(w * .338)]; s = 1300 / w; im = cv2.resize(im, None, fx=s, fy=s)
m = (cv2.GaussianBlur(im, (5, 5), 0).max(2) > 46).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8))
n, l, st, _ = cv2.connectedComponentsWithStats(m); m = (l == 1 + np.argmax(st[1:, 4])).astype(np.uint8)
# le braccia: dalla spalla in giù, fuori da una linea (px nella vista larga 1300)
def braccio(pts): q = np.zeros_like(m); cv2.fillPoly(q, [np.array(pts, np.int32)], 1); return m & q
sx = braccio([(128, 252), (168, 262), (165, 330), (150, 392), (105, 430), (62, 480), (58, 560), (62, 600), (0, 600), (0, 440), (70, 380)]); dx = braccio([(284, 252), (246, 262), (246, 330), (262, 392), (312, 430), (352, 480), (356, 560), (352, 600), (430, 600), (430, 440), (340, 380)])
corpo = m.copy(); corpo[sx > 0] = 0; corpo[dx > 0] = 0; corpo = cv2.morphologyEx(corpo, cv2.MORPH_OPEN, np.ones((5, 5), np.uint8))
yy = np.where(m.any(1))[0]; y0, y1 = yy[0], yy[-1]; H = y1 - y0; cx = 206.0
def poli(q, eps):
    c, g = cv2.findContours(q, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE); out, buchi = [], []
    for i, k in enumerate(c):
        a = cv2.contourArea(k)
        if a < 60: continue
        p = cv2.approxPolyDP(k, eps, True)[:, 0]; v = [[round((x - cx) / H, 4), round((y1 - y) / H, 4)] for x, y in p.tolist()]; (out if g[0][i][3] < 0 else buchi).append((a, v))
    return max(out)[1], [b for _, b in buchi]
co, bu = poli(corpo, 1.2); bs, _ = poli(sx, 1.2); bd, _ = poli(dx, 1.2)
P = lambda x, y: [round((x - cx) / H, 4), round((y1 - y) / H, 4)]
d = dict(corpo=co, buchi=bu, braccio_sx=bs, braccio_dx=bd, spalla_sx=P(146, 272), spalla_dx=P(266, 272), mano_sx=P(38, 545), mano_dx=P(382, 545))
json.dump(d, open(R + '/godot/assets/bambini_oggetti/sagoma_lei.json', 'w')); print({k: len(v) for k, v in d.items()})
if len(sys.argv) > 1:
    g = np.dstack([sx * 255, corpo * 200, dx * 255]); cv2.imwrite(sys.argv[1], g)
